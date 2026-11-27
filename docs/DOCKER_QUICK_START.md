# 🐳 Rosescake Docker Quick Start

## TL;DR — Get up and running in 3 commands

```bash
docker-compose up -d
docker-compose exec app bin/rails db:prepare
docker-compose exec app bin/rails db:seed
```

Then visit **http://localhost:3000** 🎉

---

## What's Included?

This Docker setup provides:

- ✅ **Ruby 3.4.13** in a slim container
- ✅ **PostgreSQL 15** database with automatic initialization
- ✅ **Redis 7** for background jobs (Solid Queue)
- ✅ **Node.js + npm** for asset compilation
- ✅ **Tailwind CSS v4** watcher (auto-recompile on `.css` changes)
- ✅ **Hot reload** for Rails code (Zeitwerk + Turbo)
- ✅ Volume mounts so local edits reflect in container instantly
- ✅ Pre-configured health checks

---

## Option 1: Using `docker-compose` (Recommended)

### Start Everything

```bash
# Build image + start all services in background
docker-compose up -d

# Initialize database
docker-compose exec app bin/rails db:prepare
docker-compose exec app bin/rails db:seed
```

### Common Commands

| Task | Command |
|------|---------|
| View logs | `docker-compose logs -f app` |
| Rails console | `docker-compose exec app bin/rails console` |
| Database reset | `docker-compose exec app bin/rails db:reset` |
| Run tests | `docker-compose exec app bin/rails test` |
| Lint code | `docker-compose exec app bin/rubocop -A` |
| Bash shell | `docker-compose exec app /bin/bash` |
| Stop services | `docker-compose down` |
| Clean up (data + images) | `docker-compose down -v && docker rmi rosescake:dev` |

### Using Makefile

We provide `Makefile.docker` with shortcuts:

```bash
make -f Makefile.docker help          # Show all commands
make -f Makefile.docker docker-up     # Start containers
make -f Makefile.docker docker-logs   # View logs
make -f Makefile.docker docker-shell  # Open bash
```

Or set up an alias:

```bash
alias dm='make -f Makefile.docker'
dm docker-up
dm docker-logs
```

### Using Interactive Setup Script

```bash
./docker-dev.sh
```

This provides a menu-driven interface for:
- Starting with full setup (build + containers + DB prep)
- Starting without setup
- Stopping containers
- Resetting database
- Viewing logs
- Opening console
- Running tests

---

## Option 2: Manual Docker Commands

### Step 1: Build the image

```bash
docker build -f Dockerfile.dev -t rosescake:dev .
```

### Step 2: Start PostgreSQL

```bash
docker run -d \
  --name rosescake_postgres \
  -e POSTGRES_USER=postgres \
  -e POSTGRES_PASSWORD=postgres \
  -p 5432:5432 \
  postgres:15-alpine
```

### Step 3: Run the app

```bash
docker run -it \
  --rm \
  -p 3000:3000 \
  -v $(pwd):/rails \
  -e DATABASE_URL=postgres://postgres:postgres@localhost:5432/rosescake_development \
  --link rosescake_postgres:postgres \
  rosescake:dev \
  /rails/bin/dev
```

---

## Port Mapping

| Service | Port | Access |
|---------|------|--------|
| Rails web server | 3000 | http://localhost:3000 |
| Tailwind CSS watcher | 3036 | (internal) |
| PostgreSQL | 5432 | localhost:5432 |
| Redis | 6379 | localhost:6379 |

---

## Development Workflow

### Making Code Changes

Everything is mounted via volume `-v $(pwd):/rails`, so:

1. **Edit a Ruby file** → Rails auto-reloads (Zeitwerk)
2. **Edit an ERB template** → Refreshing the browser shows changes (Turbo)
3. **Edit CSS** → Tailwind watcher auto-compiles and injects styles
4. **Edit JavaScript** → If using `importmap` (default), reload page

### Running Tests

```bash
docker-compose exec app bin/rails test
docker-compose exec app bin/rails test test/models/product_test.rb
```

### Debugging

Open Rails console:
```bash
docker-compose exec app bin/rails console
> Product.count
=> 10
> Product.first.name
=> "Brigadeiro Tradicional"
```

Check database directly:
```bash
docker-compose exec postgres psql -U postgres -d rosescake_development
rosescake_development=# SELECT * FROM products LIMIT 1;
```

---

## Configuration Files

### `docker-compose.yml`
- Main compose file defining `postgres`, `redis`, `app` services
- Configures volumes, ports, environment variables
- Health checks for PostgreSQL and Redis

### `Dockerfile.dev`
- Multi-stage build optimized for development
- Installs Ruby, Node.js, all gems
- Precompiles bootsnap for faster boot
- Exposes ports 3000 (Rails) + 3036 (Tailwind)

### `.dockerignore`
- Excludes files from Docker context (speeds up build)
- Ignores `.git`, `node_modules`, logs, compiled assets, etc.

### `.env.example`
- Template for environment variables
- Copy to `.env` to customize locally
- `.env` is gitignored for secrets

### `docker-compose.override.example.yml`
- Optional local overrides (copy to `docker-compose.override.yml`)
- Add custom volumes, ports, environment variables
- Useful for local tweaks without modifying main compose file

---

## Environment Variables

`docker-compose.yml` automatically sets:

```yaml
DATABASE_URL: postgres://postgres:postgres@postgres:5432/rosescake_development
REDIS_URL: redis://redis:6379/0
RAILS_ENV: development
```

To add more:

```yaml
# In docker-compose.yml under app.environment:
environment:
  DATABASE_URL: ...
  MY_VAR: my_value
```

Or use a `.env` file:

```bash
# .env
MY_VAR=my_value
ANOTHER_VAR=another_value

# docker-compose.yml
env_file:
  - .env
```

---

## Troubleshooting

### `docker: command not found`
Install Docker: [get.docker.com](https://get.docker.com)

### Port 3000 already in use
```bash
lsof -i :3000        # Find what's using it
kill -9 <PID>        # Kill it
# or
docker-compose down  # Stop all containers
```

### PostgreSQL won't start
```bash
docker-compose logs postgres   # Check logs
docker-compose down -v         # Remove volume
docker-compose up -d           # Try again
```

### Changes in `Gemfile` not reflected
```bash
docker-compose down
docker-compose build --no-cache app
docker-compose up -d
docker-compose exec app bin/rails db:prepare
```

### Permission issues in volumes
On Linux, if files are owned by root:
```bash
sudo chown -R $(id -u):$(id -g) .
```

On Mac/Windows, Docker handles permissions automatically via osxfs/Hyper-V.

### Can't connect to database from host
```bash
# Inside container, DB is at: postgres:5432
# From host, it's at: localhost:5432
psql -h localhost -U postgres -d rosescake_development
```

### Redis connection refused
```bash
docker-compose logs redis
docker-compose restart redis
```

---

## Performance Tips

### Caching Gems
Gems are cached in a Docker volume (`bundler_cache`) and reused across rebuilds.

If gems seem stale:
```bash
docker-compose down -v  # Remove volumes
docker-compose up -d    # Start fresh
```

### Reduce Docker image size
Remove development gems in production:
```dockerfile
BUNDLE_WITHOUT="development test"
```
(Already done in the production `Dockerfile` — dev image includes everything)

### Speed up container startup
Bootsnap is precompiled in the Dockerfile, reducing first boot time.

### Hot reload for CSS
Tailwind v4 watches `app/` and recompiles on `.css` changes in real-time.

---

## Next Steps

- 📖 Read [DOCKER_DEV.md](./DOCKER_DEV.md) for advanced options
- 🚀 Deploy with [Kamal](https://kamal-deploy.org/) (config in `.kamal/`)
- 📚 Learn more: [Docker Compose Docs](https://docs.docker.com/compose/), [Rails Guides](https://guides.rubyonrails.org/)

---

**Happy coding! 🎉**
