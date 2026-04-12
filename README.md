# Campaign Dispatcher

A Rails 7.2 app that simulates sending review requests to customers and tracks their status in real-time using Hotwire.

## Stack

- Ruby 3.2 / Rails 7.2
- PostgreSQL
- Sidekiq + Redis (background jobs)
- Hotwire (Turbo Streams + Stimulus)
- Tailwind CSS
- RSpec

## Prerequisites

- **Ruby 3.2** — verify with `ruby -v`
- **PostgreSQL** — running locally on port 5432
- **Redis** — running locally on port 6379

### Windows users

Make sure `C:\Ruby32-x64\bin` is added to your system PATH so that `ruby` is available in all terminals.

## Setup

```bash
bundle install
rails db:create db:migrate
```

### Environment variables

Copy the example below into a `.env` file in the project root (automatically loaded by `dotenv-rails` in development/test):

```
DATABASE_PASSWORD=your_postgres_password
REDIS_URL=redis://localhost:6379/0
```

## Running the app

You need **two terminal windows** running side by side:

| Terminal 1 (Server) | Terminal 2 (Tailwind watcher) |
|---------------------|-------------------------------|
| `ruby bin/rails server -p 3000` | `ruby bin/rails tailwindcss:watch` |

Then visit [http://localhost:3000](http://localhost:3000).

Optionally, start Sidekiq in a **third terminal** for background job processing:

```bash
bundle exec sidekiq
```

### What each process does

- **Rails server** — serves the web application
- **Tailwind watcher** — recompiles CSS automatically when view files change
- **Sidekiq** — processes background jobs (campaign dispatching)

### When do I need to restart the server?

| Change type | Restart needed? |
|-------------|-----------------|
| Views (`.html.erb`) | No — just refresh the browser |
| CSS (Tailwind classes) | No — if the watcher is running |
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
