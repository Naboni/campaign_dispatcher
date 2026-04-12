# Campaign Dispatcher

A Rails 7.2 app that simulates sending review requests to customers and tracks their status in real-time using Hotwire.

## Stack

- Ruby 3.2 / Rails 7.2
- PostgreSQL
- Sidekiq + Redis (background jobs)
- Hotwire (Turbo Streams + Stimulus)
- Tailwind CSS
- RSpec

## Setup

```bash
bundle install
rails db:create db:migrate
bin/dev  # starts Rails, Sidekiq, and Tailwind watcher
```

Requires PostgreSQL and Redis running locally.
