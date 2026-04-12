threads_count = ENV.fetch("RAILS_MAX_THREADS", 3)
threads threads_count, threads_count

port ENV.fetch("PORT", 3000)

# Disabled on Windows due to exec-based restart incompatibility.
plugin :tmp_restart unless Gem.win_platform?

pidfile ENV["PIDFILE"] if ENV["PIDFILE"]
