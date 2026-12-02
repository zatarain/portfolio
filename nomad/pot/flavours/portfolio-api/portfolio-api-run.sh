#!/bin/sh
set -e

API_DIR="/var/api"
cd "$API_DIR"

# Load Nomad-rendered environment file if present
if [ -f "$API_DIR/.env" ]; then
	set -a
	. "$API_DIR/.env"
	set +a
fi

# Ensure puma pid directory exists
mkdir -p tmp/pids

if [ "${1:-}" = "--only-build" ]; then
	# Install Ruby dependencies
	bundle config set deployment true
	bundle config --global silence_root_warning true
	bundle config set path "vendor/bundle"
	bundle config set without "test development"
	bundle install
	exit 0
fi

wait_for_database() {
	local attempts=0
	while ! bundle exec ruby -rpg -e 'PG.connect(host: ENV.fetch("POSTGRES_HOST"), port: Integer(ENV.fetch("POSTGRES_PORT", "5432")), dbname: "portfolio", user: ENV.fetch("POSTGRES_USERNAME"), password: ENV.fetch("POSTGRES_PASSWORD"), connect_timeout: 2).close' >/dev/null 2>&1; do
		attempts=$((attempts + 1))
		if [ "$attempts" -ge 30 ]; then
			echo "PostgreSQL did not become available after 120 seconds; final connection error:"
			bundle exec ruby -rpg -e 'PG.connect(host: ENV.fetch("POSTGRES_HOST"), port: Integer(ENV.fetch("POSTGRES_PORT", "5432")), dbname: "portfolio", user: ENV.fetch("POSTGRES_USERNAME"), password: ENV.fetch("POSTGRES_PASSWORD"), connect_timeout: 2).close'
			return 1
		fi
		sleep 2
	done
}

wait_for_database

echo "Running database migrations..."
bundle exec rails db:migrate

if [ "${NEEDS_SEEDS:-}" = "true" ]; then
	echo "Loading initial database data..."
	bundle exec rails db:seed
fi

exec bundle exec puma -b tcp://0.0.0.0:3000
