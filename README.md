# Campaign Dispatcher

A Rails 7.2 app that simulates sending review requests to customers and tracks their status in real-time using Hotwire.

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
ruby bin/rails db:create db:migrate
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
