# Docker Compose Tasks

This document explains how to use the specialized Docker Compose tasks in Rosescake.

---

## Main Application

The main app service automatically runs database migrations on startup.

### Start the app (with automatic DB migrations)

```bash
docker compose up -d
```

The `bin/docker-entrypoint` script will:
1. ✓ Wait for PostgreSQL to be ready
2. ✓ Run `rails db:prepare` (create DB + run migrations)
3. ✓ Start the Rails app via `bin/dev`

### View logs

```bash
docker compose logs -f app
```

Expected output:
```
🐳 Docker entrypoint: Starting Rosescake...
⏳ Waiting for database to be ready...
✓ Database is ready!
🔄 Running database migrations...
✓ Migrations complete!

🚀 Starting Rails application...

19:52:00 web.1  | => Rails 8.1.3 application starting in development
19:52:00 web.1  | * Listening on http://127.0.0.1:3000
```

---

## Database Seed Task

Use the `db-seed` profile to seed the database with example data.

### Seed the database

```bash
docker compose --profile seed run --rm db-seed
```

This will:
1. Build the app image (if not already built)
2. Wait for PostgreSQL to be healthy
3. Run `rails db:seed:replant` (idempotent seeding)
4. Exit cleanly without starting the web server

### What gets seeded?

- **3 Categories:** Doces, Salgados, Buffet para Eventos
- **10 Products:** Brigadeiro, Coxinha, Bem-Casado, Macaron, etc.

See `db/seeds.rb` for the complete list.

### Re-seed after data changes

If you need to reset and re-seed:

```bash
# Destroy all data and re-seed
docker compose --profile seed run --rm db-seed

# Or do it manually
docker compose exec app bin/rails db:reset
docker compose exec app bin/rails db:seed
```

---

## Common Workflows

### Fresh Start (Clean slate)

```bash
# Stop everything and remove volumes
docker compose down -v

# Start fresh
docker compose up -d

# The entrypoint will automatically prepare the database

# Seed with example data
docker compose --profile seed run --rm db-seed

# Visit http://localhost:3001
```

### Development Without Re-seeding

If you only want migrations (not seed data):

```bash
docker compose up -d
# Database is prepared, seed task is NOT run
```

The seed task only runs when explicitly called with `--profile seed`.

### Reset Database During Development

```bash
# Full reset
docker compose exec app bin/rails db:reset

# Or just clear and re-seed
docker compose exec app bin/rails db:seed:replant
```

### Rebuild After Gemfile Changes

```bash
# Rebuild the image without cache
docker compose build --no-cache app

# Restart with fresh gems
docker compose up -d
```

---

## Docker Compose Profiles

Profiles allow you to selectively run services. Rosescake uses profiles for optional tasks:

### Available profiles:
- `seed` — Database seeding task

### Usage:

```bash
# Run a service with a specific profile
docker compose --profile seed run --rm db-seed

# Run multiple profiles
docker compose --profile seed --profile debug up -d
```

---

## Environment Variables

Tasks inherit environment from `docker-compose.yml`:

```yaml
DATABASE_URL: postgres://postgres:postgres@postgres:5432/rosescake_development
REDIS_URL: redis://redis:6379/0
RAILS_ENV: development
```

Override at runtime:

```bash
docker compose -e RAILS_ENV=test run --rm db-seed
```

---

## Entrypoint Script Behavior

The `bin/docker-entrypoint` script:

1. **Waits for PostgreSQL** — Uses `rails db:version` to check connectivity
2. **Runs migrations** — Executes `rails db:prepare` (safe to run multiple times)
3. **Starts the app** — Runs the command passed as argument (usually `bin/dev`)

### How it's used:

In `docker-compose.yml`:
```yaml
command: /rails/bin/docker-entrypoint /rails/bin/dev
```

In `Dockerfile.dev`:
```dockerfile
ENTRYPOINT ["/rails/bin/docker-entrypoint"]
CMD ["/rails/bin/dev"]
```

### Exit codes:

- `0` — Success
- `1` — Database connection failed or migrations failed

---

## Troubleshooting

### Database migrations fail on startup

```bash
docker compose logs app
# Check for migration errors

# Try manual migration
docker compose exec app bin/rails db:migrate:status
docker compose exec app bin/rails db:migrate
```

### Seed task hangs

```bash
# Check PostgreSQL health
docker compose ps postgres

# Manually trigger seed
docker compose exec app bin/rails db:seed
```

### Need to run a custom Rails command?

```bash
docker compose exec app bin/rails <command>

# Examples:
docker compose exec app bin/rails console
docker compose exec app bin/rails generate migration AddFieldToProducts
docker compose exec app bin/rails test
```

---

## Integration with bin/dev

The entrypoint runs before `bin/dev`, which itself manages:
- Rails server (Puma on port 3000)
- Tailwind CSS watcher (port 3036)

Process flow:
```
docker-entrypoint (DB prep)
    ↓
bin/dev (Foreman)
    ├─ Puma (Rails server)
    └─ Tailwind watcher
```

---

## Examples

### Example 1: Fresh development environment

```bash
# Clean setup
docker compose down -v
docker compose up -d
docker compose --profile seed run --rm db-seed

# App is ready at http://localhost:3001
```

### Example 2: Reset data during development

```bash
# Keep containers running, just reset DB
docker compose exec app bin/rails db:reset
docker compose exec app bin/rails db:seed
```

### Example 3: Migrate only (no seeding)

```bash
# Start normally
docker compose up -d

# App ready, but with empty database
docker compose exec app bin/rails db:migrate
```

### Example 4: Run tests with fresh DB

```bash
# Start in test environment
RAILS_ENV=test docker compose up -d

# Run tests
docker compose exec app bin/rails test

# Cleanup
docker compose down
```

---

## Performance Tips

- **Entrypoint runs once:** `db:prepare` is idempotent — safe to call on every startup
- **Seeding is optional:** The `--profile seed` approach means seeding doesn't run unless explicitly requested
- **Migrations are fast:** Only changed migrations are applied

---

**Happy developing!** 🚀
