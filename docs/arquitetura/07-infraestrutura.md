# 7. Infraestrutura e Docker

Decisão: **Docker em todos os ambientes** ([ADR 0007](../adr/0007-docker.md)). O mesmo conjunto de imagens roda no computador de desenvolvimento, no CI e em produção. Isso permite **escolher a hospedagem depois** (decisão em aberto) e trocar de provedor sem reescrever nada.

## 7.1 Imagens
| Imagem | Base | Conteúdo | Tamanho alvo |
|---|---|---|---|
| `alicerce-api` | `node:22-alpine` (multi-stage) | API compilada + Prisma client. O mesmo binário serve como **worker**. | < 200 MB |
| `alicerce-web` | `caddy:2-alpine` | Build estático do React (PWA) + `Caddyfile` (HTTPS, cabeçalhos, proxy `/api`) | < 60 MB |
| `postgres` | `postgres:16-alpine` (oficial) | Banco | — |

### `docker/api.Dockerfile` (referência)
```dockerfile
# ---- dependências e build ----
FROM node:22-alpine AS build
RUN corepack enable
WORKDIR /repo
COPY pnpm-lock.yaml pnpm-workspace.yaml package.json ./
COPY apps/api/package.json apps/api/
COPY packages/domain/package.json packages/domain/
COPY packages/contracts/package.json packages/contracts/
RUN pnpm install --frozen-lockfile
COPY . .
RUN pnpm --filter @alicerce/api... build \
 && pnpm --filter @alicerce/api deploy --prod /out

# ---- runtime ----
FROM node:22-alpine
ENV NODE_ENV=production
WORKDIR /app
RUN addgroup -S app && adduser -S app -G app
COPY --from=build --chown=app:app /out .
USER app
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=3s CMD wget -qO- http://localhost:3000/api/health || exit 1
CMD ["node", "dist/server.js"]
```

### `docker/web.Dockerfile` (referência)
```dockerfile
FROM node:22-alpine AS build
RUN corepack enable
WORKDIR /repo
COPY . .
RUN pnpm install --frozen-lockfile && pnpm --filter @alicerce/web build

FROM caddy:2-alpine
COPY docker/Caddyfile /etc/caddy/Caddyfile
COPY --from=build /repo/apps/web/dist /srv
```

### `docker/Caddyfile` (referência)
```caddy
{$DOMAIN:localhost} {
    encode zstd gzip
    handle /api/* {
        reverse_proxy api:3000
    }
    handle {
        root * /srv
        try_files {path} /index.html
        file_server
    }
    header {
        Strict-Transport-Security "max-age=31536000; includeSubDomains"
        X-Content-Type-Options nosniff
        Referrer-Policy strict-origin-when-cross-origin
        Content-Security-Policy "default-src 'self'; img-src 'self' data:; style-src 'self' 'unsafe-inline'; connect-src 'self'; frame-ancestors 'none'"
    }
}
```

## 7.2 Desenvolvimento: `compose.yaml`
```yaml
services:
  db:
    image: postgres:16-alpine
    environment:
      POSTGRES_DB: alicerce
      POSTGRES_USER: alicerce_owner
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD:-dev}
    ports: ["5432:5432"]
    volumes: [pgdata:/var/lib/postgresql/data]
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U alicerce_owner -d alicerce"]
      interval: 5s

  api:
    build: { context: ., dockerfile: docker/api.Dockerfile, target: build }
    command: pnpm --filter @alicerce/api dev     # hot reload
    env_file: .env
    ports: ["3000:3000"]
    volumes: [".:/repo", "/repo/node_modules"]
    depends_on: { db: { condition: service_healthy } }

  web:
    build: { context: ., dockerfile: docker/web.Dockerfile, target: build }
    command: pnpm --filter @alicerce/web dev --host   # Vite com proxy /api → api:3000
    ports: ["5173:5173"]
    volumes: [".:/repo", "/repo/node_modules"]

  mailpit:                # captura os e-mails de redefinição de senha e convites
    image: axllent/mailpit
    ports: ["8025:8025"]

volumes:
  pgdata:
```
Comandos do dia a dia:
```bash
docker compose up -d                                          # sobe tudo
docker compose run --rm api pnpm prisma migrate dev           # cria ou aplica migração
docker compose run --rm api pnpm test                         # testes
docker compose exec db psql -U alicerce_owner alicerce              # console do banco
```
Acessos: app em `http://localhost:5173` · e-mails em `http://localhost:8025`

## 7.3 Produção: `compose.prod.yaml`
```yaml
services:
  proxy:
    image: ghcr.io/<usuario>/alicerce-web:${VERSION}
    ports: ["80:80", "443:443"]
    environment: { DOMAIN: "${DOMAIN}" }
    volumes: [caddy_data:/data]
    depends_on: [api]
    restart: unless-stopped

  api:
    image: ghcr.io/<usuario>/alicerce-api:${VERSION}
    env_file: .env.production
    depends_on: { db: { condition: service_healthy } }
    restart: unless-stopped

  worker:
    image: ghcr.io/<usuario>/alicerce-api:${VERSION}
    command: ["node", "dist/worker.js"]
    env_file: .env.production
    depends_on: { db: { condition: service_healthy } }
    restart: unless-stopped

  db:
    image: postgres:16-alpine
    env_file: .env.db
    volumes: [pgdata:/var/lib/postgresql/data]
    healthcheck: { test: ["CMD-SHELL", "pg_isready"], interval: 10s }
    restart: unless-stopped
    # sem "ports": o banco só é acessível pela rede interna do Compose

  backup:
    image: prodrigestivill/postgres-backup-local
    env_file: .env.db
    environment:
      SCHEDULE: "@daily"
      BACKUP_KEEP_DAYS: 7
      BACKUP_KEEP_WEEKS: 4
      BACKUP_KEEP_MONTHS: 6
    volumes: [./backups:/backups]   # sincronizado (criptografado) com storage externo
    depends_on: [db]
    restart: unless-stopped

volumes:
  pgdata:
  caddy_data:
```

### Variáveis de ambiente (`.env.example`)
| Variável | Exemplo | Uso |
|---|---|---|
| `DATABASE_URL` | `postgresql://alicerce_app:***@db:5432/alicerce` | API (papel sem posse das tabelas, sujeito ao RLS) |
| `MIGRATION_DATABASE_URL` | `postgresql://alicerce_owner:***@db:5432/alicerce` | Somente migrações |
| `SESSION_SECRET` | 64 bytes aleatórios | Assinatura auxiliar de cookies |
| `APP_URL` | `https://app.exemplo.com` | Links em e-mails |
| `SMTP_URL` | `smtp://user:pass@smtp.provedor.com:587` | E-mails |
| `DOMAIN` | `app.exemplo.com` | Certificado HTTPS do Caddy |
| `TZ` | `America/Sao_Paulo` | Fuso |

## 7.4 Ambientes
| Ambiente | Onde | Banco | Deploy |
|---|---|---|---|
| Local | `docker compose up` | Container local com dados fictícios | Manual |
| CI | GitHub Actions | Container efêmero (Testcontainers) | A cada push e PR |
| Homologação (opcional) | Mesmo servidor de produção, outro Compose project | Banco separado | Automático na branch `main` |
| Produção | Hospedagem a definir | Container com volume persistente (ou Postgres gerenciado) | Tag `vX.Y.Z` |

## 7.5 CI/CD (GitHub Actions)
```mermaid
flowchart LR
    push[push / PR] --> lint[lint + typecheck]
    lint --> unit[testes unitários<br/>packages/domain]
    unit --> integ[testes de integração<br/>API + Postgres em container]
    integ --> e2e[Playwright<br/>contra o compose]
    e2e --> build[docker build<br/>api + web]
    build --> scan[Trivy: varredura<br/>das imagens]
    scan -->|tag vX.Y.Z| publish[push para ghcr.io]
    publish --> deploy[deploy: migrate + compose up -d]
```
O deploy é o mesmo em qualquer servidor com Docker:
```bash
export VERSION=v1.2.0
docker compose -f compose.prod.yaml pull
docker compose -f compose.prod.yaml run --rm api node dist/migrate.js
docker compose -f compose.prod.yaml up -d
```

## 7.6 Opções de hospedagem (decisão em aberto)
Todas rodam as mesmas imagens Docker:

| Opção | Exemplos | Prós | Contras | Indicada para |
|---|---|---|---|---|
| **VPS com Docker Compose** | Hetzner, DigitalOcean, Contabo, Magalu Cloud | Mais barata; controle total; o `compose.prod.yaml` funciona como está | Você cuida de atualizações do SO, firewall e backup | Fase família (1 servidor pequeno basta) |
| **PaaS de containers** | Railway, Render, Fly.io | Deploy por push, HTTPS e logs prontos, Postgres gerenciado com backup | Custo maior que a VPS; cada provedor tem seu jeito | Quando não quiser administrar servidor |
| **Nuvem grande** | AWS (ECS + RDS), GCP (Cloud Run + Cloud SQL), Azure | Escala, região no Brasil, serviços gerenciados | Complexidade e custo iniciais maiores | Produto com muitos clientes |

Recomendação para quando for decidir: **VPS com Docker Compose** na fase da família e migrar o banco para **Postgres gerenciado** quando houver clientes pagantes. Antes de escolher, confira os preços atuais de cada provedor. Os valores mudam com frequência, por isso não estão fixados aqui.

## 7.7 Observabilidade
| Item | Ferramenta |
|---|---|
| Logs | Pino (JSON) → `docker compose logs`; depois, Grafana Loki ou o log do provedor |
| Saúde | `GET /api/health` (verifica o banco) + `HEALTHCHECK` no Docker + monitor externo (UptimeRobot, Better Stack) |
| Erros | Sentry (plano gratuito) no front e na API, sem dados pessoais |
| Métricas (futuro) | Prometheus + Grafana, se houver muitas famílias |
