# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Quick Start

**Setup development environment:**
```bash
bin/setup
```

**Start development server:**
```bash
bin/dev
```
This runs Foreman with Procfile.dev, starting the Rails server on port 3000 (configurable via PORT env var) and Tailwind CSS watcher.

**Run tests (RSpec):**
```bash
bundle exec rspec                           # All specs
bundle exec rspec spec/models/foo_spec.rb   # Single spec file
bundle exec rspec spec/models/foo_spec.rb:42  # Single spec by line number
```

**Code quality checks:**
```bash
bin/ci                  # Full CI pipeline (setup, linting, security, tests)
bin/rubocop             # Ruby style check (Omakase)
bin/bundler-audit       # Check dependencies for known vulnerabilities
bin/brakeman            # Security analysis for Rails vulnerabilities
bin/importmap audit     # Check JavaScript dependencies
```

**Database:**
```bash
bin/rails db:prepare    # Create and migrate dev database
bin/rails db:reset      # Reset database (destructive)
bin/rails db:seed:replant  # Reset and re-run seeds (test env: env RAILS_ENV=test)
```

## Project Structure

**Rails 8.1 + Hotwire stack:**
- **Frontend:** Tailwind CSS (propshaft asset pipeline), Stimulus (JavaScript framework), Turbo (SPA acceleration)
- **Database:** PostgreSQL with Active Record
- **Cache/Queue/Async:** Solid Cache, Solid Queue, Solid Cable (SQLite-backed adapters)
- **Deployment:** Kamal (Docker-based)

**Key directories:**
- `app/models/` — ActiveRecord models
- `app/services/` — Service objects (`< ApplicationService`, `Foo.call(...)`) and the `Costing` engine; when to create one and the conventions are in `docs/SERVICE_OBJECTS.md` (no service gem)
- `app/controllers/` — Request handlers
- `app/views/` — View templates (ERB)
- `app/javascript/` — Stimulus controllers and JavaScript
- `app/assets/stylesheets/` — CSS (Tailwind configured)
- `config/routes.rb` — Route definitions (currently minimal)
- `db/` — Migrations, seeds, and schema files for Solid Cache/Queue/Cable
- `spec/` — Specs (RSpec): `models/`, `requests/`, factories in `spec/factories/`, shared setup in `spec/support/`, system specs via Capybara + Selenium

## Code Style

Uses **Omakase Ruby styling** (rubocop-rails-omakase). Run `bin/rubocop` to check, use `-A` flag to auto-fix.

## Commit Messages & Versioning

- Commits follow Conventional Commits, in English, imperative: `fix(cart): keep the minimum quantity when updating an item`
- release-please derives the SemVer version from them (`fix` → patch, `feat` → minor, `!` → major; what counts as breaking is defined in `docs/VERSIONAMENTO.md`); the CI job `commits` checks every PR commit and the PR title with `bin/commit-msg`
- Never hand-edit `CHANGELOG.md`, `.release-please-manifest.json` or `lib/rosescake/version.rb`
- `GET /up` returns `version` (`Rosescake::VERSION`) and `revision` (`KAMAL_VERSION`)
- Branch flow: PRs target `develop` (squash merge); `develop → main` uses a merge commit titled `chore: promote develop to main`; after a release the workflow merges `main` back into `develop`
- Full flow: `docs/VERSIONAMENTO.md`

## Key Configuration

- **Ruby:** 3.4.13 (see `.ruby-version`)
- **Rails 8.1 defaults:** Modern Rails with 8.1 default configuration
- **Lib autoload:** `config/application.rb` auto-loads `lib/` (except `lib/assets` and `lib/tasks`)
- **Credentials:** Uses `config/master.key` for encrypted credentials (config/credentials.yml.enc)
- **Debug mode:** Remote debugging available when needed (RUBY_DEBUG_OPEN=true in bin/dev)

## Testing Notes

- Tests use **RSpec** (`rspec-rails`), with **FactoryBot** (factories in `spec/factories/`), **Faker**, and **shoulda-matchers** for one-liner model matchers
- `spec/rails_helper.rb` auto-loads `spec/support/**/*.rb`, includes FactoryBot syntax, and infers spec type from file location
- Rails generators are configured to emit RSpec specs and FactoryBot factories (see `config/application.rb`)
- System tests (Capybara + Selenium) are configured but currently commented out in CI
- Database seeding includes a test seed step for data consistency verification

## Deployment

- Docker image defined in `Dockerfile`
- Kamal configuration in `.kamal/` for container orchestration
- See `config/deploy.yml` for Kamal deployment settings
