# Docker CI/CD Integration

This guide covers using Docker in CI/CD pipelines (GitHub Actions, GitLab CI, CircleCI, etc).

## GitHub Actions Example

Create `.github/workflows/docker-test.yml`:

```yaml
name: Docker Tests

on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    
    services:
      postgres:
        image: postgres:15-alpine
        env:
          POSTGRES_USER: postgres
          POSTGRES_PASSWORD: postgres
        options: >-
          --health-cmd pg_isready
          --health-interval 10s
          --health-timeout 5s
          --health-retries 5
        ports:
          - 5432:5432

      redis:
        image: redis:7-alpine
        options: >-
          --health-cmd "redis-cli ping"
          --health-interval 10s
          --health-timeout 5s
          --health-retries 5
        ports:
          - 6379:6379

    steps:
      - uses: actions/checkout@v3

      - name: Build Docker image
        run: docker build -f Dockerfile.dev -t rosescake:dev .

      - name: Run tests in container
        run: |
          docker run --rm \
            -e DATABASE_URL=postgres://postgres:postgres@postgres:5432/rosescake_test \
            -e REDIS_URL=redis://redis:6379/0 \
            --network host \
            rosescake:dev \
            bin/rails test

      - name: Run linter
        run: |
          docker run --rm \
            rosescake:dev \
            bin/rubocop --config .rubocop.yml app/ config/ test/
```

## Docker Image Caching

To speed up CI builds, use GitHub Container Registry:

```yaml
- name: Build and push image
  uses: docker/build-push-action@v4
  with:
    context: .
    file: ./Dockerfile.dev
    push: true
    tags: ghcr.io/${{ github.repository }}:latest
    cache-from: type=gha
    cache-to: type=gha,mode=max
```

## Running Tests in Container

### Option 1: Single command
```bash
docker run --rm \
  -e DATABASE_URL=postgres://... \
  rosescake:dev \
  bin/rails test
```

### Option 2: With docker-compose
```bash
docker-compose -f docker-compose.test.yml up --abort-on-container-exit --exit-code-from app
```

Create `docker-compose.test.yml`:
```yaml
version: '3.8'
services:
  postgres:
    image: postgres:15-alpine
    environment:
      POSTGRES_DB: rosescake_test
      POSTGRES_USER: postgres
      POSTGRES_PASSWORD: postgres

  app:
    build:
      context: .
      dockerfile: Dockerfile.dev
    command: bin/rails test
    environment:
      DATABASE_URL: postgres://postgres:postgres@postgres:5432/rosescake_test
      RAILS_ENV: test
    depends_on:
      - postgres
```

### Option 3: Using Makefile
```bash
make -f Makefile.docker docker-test
```

## Pre-deployment Checks

In CI pipeline, run before deployment:

```bash
# Lint
bin/rubocop -A app/ config/ test/

# Security audit
bin/brakeman

# Gem audit
bin/bundler-audit

# Tests
bin/rails test

# Check migrations
bin/rails db:migrate:status
```

## Containerized End-to-End Tests

Use docker-compose to run full stack:

```bash
docker-compose up -d
docker-compose exec -T app bin/rails db:prepare
docker-compose exec -T app bin/rails test:system
docker-compose down
```

## Multi-stage Builds for Production

The main `Dockerfile` (not `.dev`) uses multi-stage builds:

```bash
docker build -t rosescake:latest .
docker run -d \
  -e RAILS_MASTER_KEY=<value> \
  -p 80:80 \
  rosescake:latest
```

This is used for:
- Container registries (Docker Hub, GitHub, ECR, GCR)
- Kamal deployment
- Production deployment pipelines

## Pushing to Container Registry

### Docker Hub
```bash
docker build -t myusername/rosescake:v1.0 .
docker push myusername/rosescake:v1.0
```

### GitHub Container Registry (GHCR)
```bash
docker build -t ghcr.io/myorg/rosescake:v1.0 .
docker push ghcr.io/myorg/rosescake:v1.0
```

### AWS ECR
```bash
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.us-east-1.amazonaws.com
docker build -t <account-id>.dkr.ecr.us-east-1.amazonaws.com/rosescake:latest .
docker push <account-id>.dkr.ecr.us-east-1.amazonaws.com/rosescake:latest
```

## Sample GitLab CI

`.gitlab-ci.yml`:

```yaml
stages:
  - build
  - test
  - deploy

variables:
  IMAGE_NAME: $CI_REGISTRY_IMAGE
  IMAGE_TAG: $CI_COMMIT_SHORT_SHA

build:
  stage: build
  image: docker:latest
  services:
    - docker:dind
  before_script:
    - docker login -u $CI_REGISTRY_USER -p $CI_REGISTRY_PASSWORD $CI_REGISTRY
  script:
    - docker build -f Dockerfile.dev -t $IMAGE_NAME:$IMAGE_TAG .
    - docker push $IMAGE_NAME:$IMAGE_TAG

test:
  stage: test
  image: $CI_REGISTRY_IMAGE:$IMAGE_TAG
  services:
    - postgres:15-alpine
    - redis:7-alpine
  variables:
    POSTGRES_DB: rosescake_test
    POSTGRES_USER: postgres
    POSTGRES_PASSWORD: postgres
    DATABASE_URL: postgres://postgres:postgres@postgres:5432/rosescake_test
    REDIS_URL: redis://redis:6379/0
    RAILS_ENV: test
  script:
    - bin/rails db:create
    - bin/rails test
    - bin/rubocop app/ config/ test/

deploy:
  stage: deploy
  image: docker:latest
  only:
    - main
  script:
    - echo "Deploying with Kamal or Docker registry..."
```

## Health Checks in Containers

The docker-compose.yml includes health checks:

```yaml
healthcheck:
  test: ["CMD", "curl", "-f", "http://localhost:3000/up"]
  interval: 30s
  timeout: 10s
  retries: 3
  start_period: 40s
```

This allows orchestrators (Kubernetes, Docker Swarm) to detect unhealthy containers.

## Monitoring Docker Usage

```bash
# View container resource usage
docker stats rosescake_app

# Check logs
docker logs rosescake_app
docker logs -f rosescake_app
docker logs --tail 100 rosescake_app

# Inspect container
docker inspect rosescake_app
```

## Security Best Practices

✓ Use specific base image versions (not `latest`)
✓ Run as non-root user (if applicable)
✓ Use `.dockerignore` to exclude sensitive files
✓ Scan images for vulnerabilities:
  ```bash
  docker scan rosescake:dev
  # or
  trivy image rosescake:dev
  ```
✓ Use secrets management for sensitive vars
✓ Keep dependencies up-to-date

## Debugging in CI

If tests fail in CI but pass locally:

```bash
# Rebuild without cache
docker build --no-cache -f Dockerfile.dev -t rosescake:dev .

# Run interactively
docker run -it rosescake:dev /bin/bash

# Inside container
bin/rails console
bin/rails test -v
```

---

**Ready to integrate Docker into your CI/CD pipeline!** 🚀
