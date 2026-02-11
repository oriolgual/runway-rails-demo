# syntax=docker/dockerfile:1
# check=error=true

# Development Dockerfile for local use.
# docker build --ssh default -t runway_rails_demo .
# docker run --rm -p 3000:3000 -e RUNWAY_API_SECRET=... runway_rails_demo

# Make sure RUBY_VERSION matches the Ruby version in .ruby-version
ARG RUBY_VERSION=3.3.5
FROM docker.io/library/ruby:$RUBY_VERSION-slim AS base

# Rails app lives here
WORKDIR /rails

# Install packages needed for development and native gems
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y \
      build-essential \
      git \
      libyaml-dev \
      openssh-client \
      pkg-config \
      libvips \
    sqlite3 \
    watchman && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

ENV RAILS_ENV="development" \
    BUNDLE_PATH="/usr/local/bundle" \
    SOLID_QUEUE_IN_PUMA="true"

# Install application gems
COPY vendor/* ./vendor/
COPY Gemfile Gemfile.lock ./

RUN --mount=type=ssh \
    git config --global url."ssh://git@github.com/".insteadOf "https://github.com/" && \
    ssh-keyscan github.com >> /etc/ssh/ssh_known_hosts && \
    bundle install

# Copy application code
COPY . .

# Prepare the database when the container starts
ENTRYPOINT ["/rails/bin/docker-entrypoint"]

EXPOSE 3000
CMD ["./bin/rails", "server", "-b", "0.0.0.0"]
