# Architecture Overview

## What we built

A web app where you create a **campaign** (like "Q2 Customer Feedback"), add a list of **recipients** (people to email), hit **Dispatch**, and watch their statuses update live on screen -- no page refresh needed.

## The pieces and why

**Database (PostgreSQL)** -- Stores two tables:
- `campaigns` -- has a title and a status (pending / processing / completed)
- `recipients` -- belongs to a campaign, has name, email, and a status (queued / sent / failed)

**Rails app** -- Standard MVC. Thin controller creates campaigns and kicks off jobs. Models handle validations and associations. Views render the UI.

**Sidekiq + Redis** -- When you click "Dispatch", the controller doesn't process recipients itself (that would freeze the browser for seconds). Instead it drops a job onto a Redis queue and immediately redirects you to the show page. Sidekiq picks up that job in the background.

**The background job** -- `DispatchCampaignJob` loops through each recipient, sleeps 1-3 seconds (simulating an API call to an email/SMS provider), then marks them as sent or failed.

**Turbo Streams + ActionCable** -- This is the real-time magic. When you open the campaign show page, your browser opens a WebSocket connection (via ActionCable) and subscribes to updates for that campaign. Every time the background job updates a recipient, it broadcasts a Turbo Stream message through Redis -> ActionCable -> WebSocket -> your browser. The browser swaps out the old recipient row with the new one (showing the updated status badge), and replaces the progress bar -- all without a page refresh.

**Stimulus** -- Minimal. Flash messages auto-dismiss after 5 seconds. The dispatch button shows "Dispatching..." while submitting. That's it -- Turbo does the heavy lifting.

**Tailwind CSS** -- All styling. No custom CSS. Professional SaaS look using utility classes.

## The flow

```
You click "Dispatch"
        |
        v
Controller sets campaign to "processing"
and enqueues a Sidekiq job
        |
        v
Redis holds the job in a queue
        |
        v
Sidekiq picks it up, loops recipients:
  - sleep 1-3s (simulate sending)
  - mark recipient sent/failed
  - broadcast Turbo Stream via Redis -> ActionCable
        |
        v
Your browser receives the stream over WebSocket
  - swaps the recipient row (new status badge)
  - updates the progress bar
        |
        v
When all done, campaign marked "completed"
  - status badge updates live on screen
```

## Project structure

```
app/
  controllers/
    campaigns_controller.rb    -- thin controller: create, show, deliver
  helpers/
    campaigns_helper.rb        -- status badge helpers
  javascript/
    controllers/
      flash_controller.js      -- auto-dismiss flash messages (Stimulus)
  jobs/
    dispatch_campaign_job.rb   -- background job: process recipients, broadcast updates
  models/
    campaign.rb                -- has_many recipients, enum status
    recipient.rb               -- belongs_to campaign, enum status
  views/
    campaigns/
      index.html.erb           -- campaign card grid
      new.html.erb             -- form with bulk recipient textarea
      show.html.erb            -- live progress view with Turbo Streams
      _progress.html.erb       -- progress bar partial (replaced via broadcast)
      _recipient.html.erb      -- single recipient row (replaced via broadcast)
      _status.html.erb         -- campaign status badge (replaced via broadcast)
    layouts/
      application.html.erb     -- SaaS layout with indigo navbar

spec/
  models/                      -- 13 specs: validations, associations, enums
  requests/                    -- 17 specs: full controller coverage
  jobs/                        -- 11 specs: job behavior, broadcasts, edge cases
  system/                      -- 6 specs: end-to-end UI flow
  factories/                   -- FactoryBot factories with traits
```

## Test suite

```
13 model specs      -- validations, associations, enums, defaults
17 request specs    -- CRUD, dispatch, flash messages, edge cases
11 job specs        -- status updates, broadcasts, guard clauses, failure rate
 6 system specs     -- full UI flow with Capybara
──────────────────
47 total, 0 failures
```
