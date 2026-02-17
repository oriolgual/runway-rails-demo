# Runway On Rails Demo

A Rails 8 demo app that showcases the `runway-ruby` + `runway-rails` gems by
building a small UI for creating RunwayML generations. It supports:

- Text-to-Video
- Image-to-Video
- Character Performance
- Sound Effects
- Speech-to-Speech
- Text-to-Speech
- Voice Dubbing
- Voice Isolation

The app stores generations locally, runs async jobs with Solid Queue, and
streams status updates over ActionCable.

### Demo

https://github.com/user-attachments/assets/62033c1d-5481-4dc9-b5c7-6e0d315dad59


## Requirements (local dev)

- Ruby (see `.ruby-version`)
- SQLite 3
- A Runway API secret

## Environment variables

- `RUNWAY_API_SECRET` — required to call RunwayML APIs.
- `RUNWAY_TASK_IDS` — optional, comma-separated list of existing task IDs to sync into the database.

## Syncing Existing Tasks

To import existing Runway tasks into the demo database:

```bash
RUNWAY_TASK_IDS="task-id-1,task-id-2,task-id-3" bundle exec rake runway_ml:sync_tasks
```

This will:

- Fetch each task's current status from the Runway API
- Create or update AsyncTask records in the database
- Schedule polling jobs only for unfinished tasks (not SUCCEEDED, FAILED, or CANCELLED)

## Run locally (Ruby)

```bash
bundle install
bin/rails db:prepare
bin/dev
```

Then open http://localhost:3000.

> `bin/dev` runs the web server, Tailwind watcher, and Solid Queue worker.

## Run with Docker (no local Ruby)

The Dockerfile is set up for demo purposes.

```bash
docker build --ssh default -t runway_rails_demo .
docker run --rm -p 3000:3000 \
	-e RUNWAY_API_SECRET=key_XXXX \
	-v ./storage:/rails/storage \
	runway_rails_demo:latest
```

To sync existing tasks when starting the container:

```bash
mkdir -p ~/runway-rails-demo/storage
docker run --rm -p 3000:3000 \
	-e RUNWAY_API_SECRET="key_XXXXX" \
	-e RUNWAY_TASK_IDS="uuid1, uuid2" \
	-v ~/runway-rails-demo/storage:/rails/storage \
	oriolgual/runway-rails-demo:latest
```

Or using the published image:

```bash
mkdir -p ~/runway-rails-demo/storage
docker run --rm -p 3000:3000 \
	-e RUNWAY_API_SECRET=your_runway_api_secret \
	-v ~/runway-rails-demo:/rails/storage \
	oriolgual/runway-rails-demo:latest
```

> **Important:** The `-v` volume mount is required to persist the SQLite databases
> (development.sqlite3, development_queue.sqlite3, development_cable.sqlite3) on
> your local machine. Without it, databases are created inside the container and
> lost when the container exits.

Then open http://localhost:3000.
