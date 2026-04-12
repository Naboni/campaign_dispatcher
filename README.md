# Campaign Dispatcher

A Rails application that simulates dispatching review requests to a list of recipients and tracks delivery status in real time using Hotwire — no page refreshes required.

## Stack

- Ruby 3.2 / Rails 7.2
- PostgreSQL
- Sidekiq + Redis (background job processing)
- Hotwire (Turbo Streams over ActionCable + Stimulus)
- Tailwind CSS
- RSpec (46 specs)

## Getting Started

### 1. Install Prerequisites

<details open>
<summary><strong>macOS</strong></summary>

```bash
# Ruby (via rbenv)
brew install rbenv ruby-build
rbenv install 3.2.0
rbenv global 3.2.0

# PostgreSQL
brew install postgresql@16
brew services start postgresql@16

# Redis
brew install redis
brew services start redis
```

</details>

<details>
<summary><strong>Linux (Ubuntu/Debian)</strong></summary>

```bash
# Ruby (via rbenv)
sudo apt update
sudo apt install -y git curl libssl-dev libreadline-dev zlib1g-dev build-essential
git clone https://github.com/rbenv/rbenv.git ~/.rbenv
echo 'eval "$(~/.rbenv/bin/rbenv init -)"' >> ~/.bashrc
source ~/.bashrc
git clone https://github.com/rbenv/ruby-build.git "$(rbenv root)"/plugins/ruby-build
rbenv install 3.2.0
rbenv global 3.2.0

# PostgreSQL
sudo apt install -y postgresql postgresql-contrib libpq-dev
sudo systemctl start postgresql

# Redis
sudo apt install -y redis-server
sudo systemctl start redis-server
```

</details>

<details>
<summary><strong>Windows (Git Bash)</strong></summary>

**Ruby:** Download the [RubyInstaller](https://rubyinstaller.org/downloads/) for Ruby 3.2 (x64 with Devkit). After install, add `C:\Ruby32-x64\bin` to your system PATH, then sign out and back in. In Git Bash, verify with:

```bash
export PATH="/c/Ruby32-x64/bin:$PATH"
ruby -v
```

**PostgreSQL:** Download from [postgresql.org/download/windows](https://www.postgresql.org/download/windows/) and install with the default options.

**Redis:** Windows does not include Redis natively. Download a portable Redis 7 build from [redis-windows releases](https://github.com/redis-windows/redis-windows/releases), extract to `C:\Redis`, and start:

```bash
/c/Redis/Redis-7.4.2-Windows-x64-msys2/redis-server.exe
```

> Do not use `winget install Redis.Redis` — it installs Redis 3.x which is too old. Sidekiq requires Redis 6+.

</details>

Verify all three are available:

```bash
ruby -v        # 3.2.x
psql --version # 16.x
redis-cli ping # PONG
```

### 2. Clone and Setup

```bash
git clone https://github.com/YOUR_USERNAME/campaign_dispatcher.git
cd campaign_dispatcher
bundle install
bin/rails db:create db:migrate db:seed
```

Create a `.env` file in the project root (loaded automatically by `dotenv-rails`):

```
DATABASE_PASSWORD=your_postgres_password
REDIS_URL=redis://localhost:6379/0
```

### 3. Run the App

Open **three terminals** and run one command in each:

<details open>
<summary><strong>macOS / Linux</strong></summary>

| Terminal | Command | Purpose |
|----------|---------|---------|
| 1 | `bin/rails server` | Web server (Puma) |
| 2 | `bin/rails tailwindcss:watch` | Recompiles CSS on file changes |
| 3 | `bundle exec sidekiq` | Processes background jobs |

</details>

<details>
<summary><strong>Windows (Git Bash / PowerShell)</strong></summary>

| Terminal | Command | Purpose |
|----------|---------|---------|
| 1 | `ruby bin/rails server` | Web server (Puma) |
| 2 | `ruby bin/rails tailwindcss:watch` | Recompiles CSS on file changes |
| 3 | `bundle exec sidekiq` | Processes background jobs |

> On Windows, prefix Rails commands with `ruby` so the shell can resolve the binstub.

</details>

Then visit [http://localhost:3000](http://localhost:3000).

### 4. Run Tests

<details open>
<summary><strong>macOS / Linux</strong></summary>

```bash
bundle exec rspec
```

</details>

<details>
<summary><strong>Windows (Git Bash / PowerShell)</strong></summary>

```bash
bundle exec rspec
```

</details>

```
12 model specs      — validations, associations, enums, defaults
17 request specs    — CRUD, dispatch, flash messages, edge cases
11 job specs        — status updates, broadcasts, guard clauses, failure simulation
 6 system specs     — end-to-end UI flow with Capybara
——————————————————
46 total, 0 failures
```

## How It Works

```
User clicks "Dispatch"
        |
        v
Controller sets campaign → "processing"
and enqueues a Sidekiq job
        |
        v
Redis holds the job in a queue
        |
        v
Sidekiq picks it up, loops through recipients:
  → sleep 1–3s (simulates sending)
  → marks recipient sent or failed
  → broadcasts Turbo Stream: Redis → ActionCable → WebSocket → browser
        |
        v
Browser receives the stream:
  → swaps the recipient row (updated status)
  → updates the progress bar
        |
        v
All recipients processed → campaign marked "completed"
  → status badge updates live
```

**Turbo Streams + ActionCable** handle all real-time updates. When you open a campaign's show page, your browser opens a WebSocket connection and subscribes to that campaign's stream. Every time the background job finishes processing a recipient, it broadcasts three targeted Turbo Stream replacements — the recipient row, the progress bar, and (on completion) the campaign status badge. The browser applies each replacement instantly with no JavaScript on your part.

**Stimulus** is deliberately minimal — a single controller that auto-dismisses flash messages after 5 seconds. Everything else is server-rendered HTML swapped by Turbo.

### Project Structure

```
app/
  controllers/
    campaigns_controller.rb    — create, show, deliver (thin controller)
  helpers/
    campaigns_helper.rb        — status badge helpers
  javascript/
    controllers/
      flash_controller.js      — auto-dismiss flash messages (Stimulus)
  jobs/
    dispatch_campaign_job.rb   — process recipients, broadcast updates
  models/
    campaign.rb                — has_many recipients, enum status
    recipient.rb               — belongs_to campaign, enum status
  views/
    campaigns/
      index.html.erb           — campaign list
      new.html.erb             — form with bulk recipient textarea
      show.html.erb            — live progress view (Turbo Streams)
      _progress.html.erb       — progress bar partial (replaced via broadcast)
      _recipient.html.erb      — single recipient row (replaced via broadcast)
      _status.html.erb         — campaign status badge (replaced via broadcast)

spec/
  models/                      — Campaign and Recipient specs
  requests/                    — full controller coverage
  jobs/                        — DispatchCampaignJob specs
  system/                      — end-to-end UI flow
  factories/                   — FactoryBot factories with traits
```

## Architectural Decisions

**Turbo-first, Stimulus-light.** Real-time updates are handled entirely by Turbo Streams broadcast from the background job via ActionCable. Stimulus is only used for flash auto-dismiss — deliberate restraint to avoid over-engineering the JavaScript layer.

**Single job, granular broadcasts.** `DispatchCampaignJob` processes all recipients in one job rather than spawning per-recipient jobs. After each recipient is processed, it broadcasts a Turbo Stream replacement for the recipient row and the progress bar, then a final broadcast for the campaign status badge on completion. This keeps the job simple while delivering a smooth real-time experience.

**Turbo Stream `id` contract.** Each broadcast partial carries its own DOM `id` (e.g. `id="campaign_progress"` on the progress partial's root element). This ensures Turbo's `replace` action can find the target on every cycle — if the `id` lived only on a wrapper in the parent view, the first replacement would strip it and all subsequent broadcasts would silently fail.

**Integer enums with database defaults.** Status columns use integer-backed Rails enums with `null: false` and `default: 0` constraints at the database level. This ensures data integrity even if records are created outside of Rails.

**Textarea-based bulk input.** Recipients are entered as comma-separated lines in a textarea rather than dynamic nested form fields. This is simpler to implement, easier to use for bulk entry, and parsed server-side — no JavaScript required.

**Guard clauses on dispatch.** The controller checks `pending?` before enqueuing, and the job checks `processing?` before executing. This double-gate prevents duplicate dispatches and makes the system idempotent.

**Association reload before broadcast.** The job calls `campaign.recipients.reload` before each progress broadcast to defeat ActiveRecord's association cache. Without this, the progress partial would read stale in-memory counts and the bar would never advance past the first recipient.

## Future Improvements

If I had 40 hours instead of 6, these are the three things I would build:

**1. Per-recipient jobs with automatic retry.**
The current design processes all recipients in a single `DispatchCampaignJob`. This is fine for a proof-of-concept, but in production a single failure or timeout can stall the entire campaign. I would fan out to individual `DeliverRecipientJob` instances — one per recipient — coordinated by a parent orchestrator. Each job retries independently with exponential backoff (`retry_on`, 3 attempts, 30s/2min/10min). When all child jobs finish (tracked via a counter cache or Redis atomic decrement), the orchestrator marks the campaign complete. This gives you parallelism, fault isolation, and fine-grained retry — the three things that matter most when you are sending to 10,000 recipients and your provider has intermittent 503s.

**2. Pause, resume, and cancel mid-dispatch.**
Real campaigns need operational controls. If you notice a typo in the email template or your provider starts rate-limiting you, you need to stop the campaign immediately — not wait for all 10,000 jobs to finish. I would extend the campaign state machine to `pending → processing → paused → completed | cancelled` and store the state in Redis (checked by each child job before it executes). Clicking "Pause" sets the flag; queued jobs see it and skip themselves, preserving their `queued` status so "Resume" can re-enqueue only the unprocessed recipients. "Cancel" does the same but transitions to a terminal state. The UI would show pause/resume/cancel buttons that swap in via Turbo Streams, so you always see what is actionable. This turns the tool from a fire-and-forget dispatcher into something an ops team can actually trust with a production campaign.

**3. Live analytics dashboard with delivery rate curves.**
Right now, after a campaign completes, its data goes cold — you see a final count and nothing else. I would add a campaign analytics view that shows a time-series chart of deliveries over the campaign's lifetime (sent vs failed per second, plotted as a line chart using a lightweight library like Chart.js fed by a JSON endpoint). Below it, a summary card with delivery rate, failure rate, average send time, and p95 send time. Across all campaigns, a top-level dashboard would aggregate totals (campaigns run, recipients reached, overall failure rate, trend arrows vs last 7 days). This gives the team a reason to come back to the tool after dispatch — to learn from past campaigns, spot provider degradation, and make data-informed decisions about when and how to send.
