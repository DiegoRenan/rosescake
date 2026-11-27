# Desenvolvimento com Docker

## Usando docker-compose (Recomendado)

A forma mais simples de desenvolver com Docker é usar `docker-compose`:

```bash
# Inicia PostgreSQL, Redis e a aplicação Rails
docker-compose up -d

# Aguarde o banco estar pronto e execute as migrations
docker-compose exec app bin/rails db:prepare
docker-compose exec app bin/rails db:seed

# Acesse a aplicação
# http://localhost:3000

# Parar os containers
docker-compose down
```

## Usando apenas Dockerfile.dev

Se preferir mais controle, você pode usar o `Dockerfile.dev` diretamente:

### 1. Build da imagem
```bash
docker build -f Dockerfile.dev -t rosescake:dev .
```

### 2. Inicie um container PostgreSQL
```bash
docker run -d \
  --name rosescake_postgres \
  -e POSTGRES_USER=postgres \
  -e POSTGRES_PASSWORD=postgres \
  -e POSTGRES_DB=rosescake_development \
  -p 5432:5432 \
  postgres:15-alpine
```

### 3. Execute a aplicação
```bash
docker run -it \
  --rm \
  -p 3000:3000 \
  -p 3036:3036 \
  -v $(pwd):/rails \
  -e DATABASE_URL=postgres://postgres:postgres@localhost:5432/rosescake_development \
  --link rosescake_postgres:postgres \
  rosescake:dev
```

Ou sem link (mais moderno):
```bash
docker network create rosescake_net
docker network connect rosescake_net rosescake_postgres

docker run -it \
  --rm \
  --network rosescake_net \
  -p 3000:3000 \
  -p 3036:3036 \
  -v $(pwd):/rails \
  -e DATABASE_URL=postgres://postgres:postgres@postgres:5432/rosescake_development \
  rosescake:dev
```

### 4. Em outro terminal, prepare o banco
```bash
docker-compose exec app bin/rails db:prepare
docker-compose exec app bin/rails db:seed
```

## O que o Dockerfile.dev faz?

- ✅ Instala Ruby 3.4.13 com build essentials
- ✅ Instala PostgreSQL client, libvips, Node.js, npm
- ✅ Instala todas as gems (Gemfile)
- ✅ Precompila bootsnap para inicialização rápida
- ✅ Expõe portas 3000 (Rails) e 3036 (Tailwind watcher)
- ✅ Monta código local via volume para desenvolvimento em tempo real
- ✅ Usa `bin/dev` (Foreman) para rodar Rails + Tailwind CSS watcher

## Desenvolvimento com volume mount

Com `-v $(pwd):/rails`, qualquer alteração local é refletida no container:
- Editar arquivo `.rb` → Reload automático via Zeitwerk
- Editar `.erb` → Reload automático via Turbo
- Editar `.css` → Recompila Tailwind automaticamente

## Limpeza

```bash
# Parar containers
docker-compose down

# Remover volumes (limpa dados PostgreSQL)
docker-compose down -v

# Remover imagem
docker rmi rosescake:dev
```

## Troubleshooting

### Porta 3000 já em uso
```bash
docker-compose down
# ou
lsof -i :3000
kill -9 <PID>
```

### Erro de conexão PostgreSQL
```bash
# Aguarde o PostgreSQL iniciar
docker-compose ps
# Verifique logs
docker-compose logs postgres
# Reinicie
docker-compose restart postgres
```

### Gems não atualizam
```bash
# Reconstrua a imagem
docker-compose build --no-cache app
docker-compose up
```

### Permissões de arquivo no host
Se tiver problemas de permissão em volumes:
```bash
# Ajuste ownership (Linux/Mac)
sudo chown -R $(id -u):$(id -g) .

# No container, o usuário padrão é root, sem restrições
```

## Variáveis de Ambiente

O `docker-compose.yml` já configura:
- `DATABASE_URL` → PostgreSQL no container
- `REDIS_URL` → Redis no container
- `RAILS_ENV` → development

Para adicionar mais variáveis:
```yaml
# docker-compose.yml
environment:
  DATABASE_URL: postgres://...
  REDIS_URL: redis://...
  RAILS_ENV: development
  MY_VAR: value
```

Ou criar um `.env` e referenciar no compose:
```yaml
env_file:
  - .env
```

## Próximos passos

- [Docker Compose Docs](https://docs.docker.com/compose/)
- [Docker Docs](https://docs.docker.com/)
- [Rails Dockerfile Best Practices](https://guides.rubyonrails.org/getting_started_with_devcontainer.html)
