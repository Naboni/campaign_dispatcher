# Campaign Dispatcher

A Rails 7.2 proof-of-concept that simulates sending review requests to customers and tracks their status in real-time using Hotwire.

## Stack

- Ruby 3.2 / Rails 7.2
- PostgreSQL
- Sidekiq + Redis 7 (background jobs)
- Hotwire (Turbo Streams + Stimulus)
- Tailwind CSS v4
- RSpec

## Prerequisites

- **Ruby 3.2** — verify with `ruby -v`
- **PostgreSQL** — running locally on port 5432
- **Redis 6+** — running locally on port 6379 (Sidekiq requires Redis 6 or higher)

### Windows-specific setup

**Ruby on PATH:** Add `C:\Ruby32-x64\bin` to your system PATH so `ruby` is available in all terminals. After changing PATH, sign out and back in for it to take effect in all shells. For Git Bash sessions opened before the change, run:

```bash
export PATH="/c/Ruby32-x64/bin:$PATH"
```

**Redis on Windows:** Windows does not include Redis natively. Download a portable Redis 7 build:

1. Download the ZIP from [redis-windows releases](https://github.com/redis-windows/redis-windows/releases) (e.g. `Redis-7.4.2-Windows-x64-msys2.zip`)
2. Extract to `C:\Redis\`
3. Start the server:

```powershell
& "C:\Redis\Redis-7.4.2-Windows-x64-msys2\redis-server.exe"
```

> **Note:** Windows may ship with Redis 3.x via `winget install Redis.Redis`. This version is too old — Sidekiq requires Redis 6+. Make sure you are running Redis 7.x.

## Setup

```bash
bundle install
ruby bin/rails db:create db:migrate db:seed
```

### Environment variables

Create a `.env` file in the project root (loaded automatically by `dotenv-rails` in development/test):

```
DATABASE_PASSWORD=your_postgres_password
REDIS_URL=redis://localhost:6379/0
```

## Running the app

You need **three terminals** running simultaneously:

| Terminal | Command | Purpose |
|----------|---------|---------|
| 1 | `ruby bin/rails server -p 3000` | Web server |
| 2 | `ruby bin/rails tailwindcss:watch` | Auto-recompiles CSS on view changes |
| 3 | `bundle exec sidekiq` | Processes background jobs |

Then visit [http://localhost:3000](http://localhost:3000).

### When do I need to restart?

| Change type | Restart needed? |
|-------------|-----------------|
| Views (`.html.erb`) | No — refresh the browser |
| Tailwind classes in views | No — watcher rebuilds automatically |
| Ruby code (models, controllers) | No — Rails auto-reloads in development |
| Config files (routes, initializers, Gemfile) | **Yes** — restart the Rails server |

## Running tests

```bash
bundle exec rspec
```

Requires PostgreSQL running. The test database is created automatically.

## Running linters

```bash
bin/rubocop
bin/brakeman --no-pager
```

## Architectural Decisions

**Turbo-first, Stimulus-light.** Real-time updates are handled entirely by Turbo Streams broadcast from the background job via ActionCable. Stimulus is only used for a flash auto-dismiss controller — deliberate restraint to avoid over-engineering the JavaScript layer.

**Single job, granular broadcasts.** `DispatchCampaignJob` processes all recipients in one job rather than spawning per-recipient jobs. After each recipient is processed, it broadcasts three Turbo Stream updates: the recipient row, the progress bar, and (on completion) the campaign status badge. This keeps the job simple while delivering a smooth real-time experience.

**Integer enums with database defaults.** Status columns use integer-backed Rails enums with `null: false` and `default: 0` constraints at the database level. This ensures data integrity even if records are created outside of Rails.

**Textarea-based bulk input.** Recipients are entered as comma-separated lines in a textarea rather than dynamic nested form fields. This is simpler to implement, easier to use for bulk entry, and parsed server-side — no JavaScript required.

**Guard clauses on dispatch.** The controller checks `pending?` before enqueuing, and the job checks `processing?` before executing. This prevents double-dispatch and makes the system idempotent.

## Future Improvements

With more time, I would add:

- **Per-recipient jobs** — Fan out to individual `SendRecipientJob` instances for better parallelism, retry granularity, and resilience (one failure doesn't block others).
- **Retry logic with exponential backoff** — Failed recipients could be automatically retried with configurable attempt limits.
- **Pagination** — Campaign index and recipient lists should paginate for large datasets (Pagy or Kaminari).
- **Email/phone toggle** — Support both email and phone number recipients with a provider adapter pattern.
- **Authentication** — Add Devise or a simple session-based auth so campaigns are scoped to users.
- **Campaign editing** — Allow editing recipients before dispatch, removing or adding entries.
- **Webhook integration** — Replace simulated sends with real provider callbacks (SendGrid, Twilio) for delivery status.
- **Rate limiting** — Throttle dispatches to respect provider API limits.
- **CSV import** — Allow uploading a CSV file of recipients instead of manual text entry.
- **Dashboard analytics** — Aggregate stats across campaigns: total sent, failure rates, trends over time.
