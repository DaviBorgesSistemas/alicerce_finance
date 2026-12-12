# 2. Stack tecnológica

> Já decidido por você: **TypeScript (React + Node)**, **PostgreSQL próprio**, **Docker**, **PWA**, **login por e-mail e senha**.
> As bibliotecas específicas abaixo (Fastify, Prisma, TanStack Query…) são recomendações técnicas e podem ser revistas.

## Resumo
| Camada | Escolha | Por quê |
|---|---|---|
| Linguagem | **TypeScript** (front e back) | Uma linguagem só; tipos compartilhados entre API e telas; o protótipo já está em JS ([ADR 0001](../adr/0001-typescript-full-stack.md)) |
| Runtime | **Node.js 22 LTS** | Suporte longo, ecossistema maduro |
| Front-end | **React 19 + Vite** | Componentização das telas do protótipo, build rápido, ecossistema grande |
| Roteamento | React Router | Rotas iguais às do protótipo (`/lancamentos`, `/plano`…) |
| Dados no front | TanStack Query | Cache, recarregamento e estados de carregamento e erro prontos |
| Formulários | React Hook Form + Zod | Validação com o mesmo schema usado na API |
| Estilo | CSS Modules + variáveis CSS | Reaproveita os tokens de [`prototipo/css/styles.css`](../../prototipo/css/styles.css) sem framework pesado |
| Gráficos | SVG próprio (portado do protótipo) | Já existe e fica leve; adotar uma biblioteca só se surgir necessidade |
| PWA | vite-plugin-pwa | App instalável no celular ([ADR 0005](../adr/0005-pwa.md)) |
| Back-end | **Fastify** | Rápido, simples, bom suporte a TypeScript e validação por schema |
| Validação e contratos | **Zod** + `fastify-type-provider-zod` | Um schema gera validação, tipos e documentação OpenAPI |
| ORM e migrações | **Prisma** | Migrações versionadas, client tipado; SQL puro quando precisar (relatórios) |
| Banco de dados | **PostgreSQL 16** | Relacional, transacional, ótimo para agregações financeiras ([ADR 0002](../adr/0002-postgresql.md)) |
| Autenticação | E-mail e senha (hash Argon2id) + sessão em cookie httpOnly | Decisão sua: e-mail e senha. A sessão em cookie é segura para SPA no mesmo domínio ([ADR 0006](../adr/0006-sessao-com-cookie.md)) |
| E-mail transacional | SMTP genérico (Nodemailer) | Redefinição de senha e convites. Funciona com qualquer provedor (Resend, Brevo, Amazon SES); em dev, o Mailpit captura os e-mails |
| Jobs em segundo plano | pg-boss (fila em cima do Postgres) | Importações, recorrências e backups sem precisar de Redis |
| Parsing de extratos | `papaparse` (CSV), `ofx-js` ou parser próprio (OFX) | Formatos dos bancos brasileiros |
| Logs | Pino (já vem com o Fastify) | JSON estruturado |
| Testes | Vitest (unidade), Testcontainers (integração com Postgres real), Playwright (ponta a ponta) | |
| Qualidade | ESLint, Prettier, `tsc --noEmit` no CI | |
| Monorepo | **pnpm workspaces** | Front, back e pacotes compartilhados no mesmo repositório |
| Containers | **Docker** + Docker Compose | Decisão sua: o mesmo ambiente em dev e produção, e a hospedagem pode ser escolhida depois ([ADR 0007](../adr/0007-docker.md)) |
| Proxy reverso | Caddy (em container) | HTTPS automático (Let's Encrypt), serve o PWA e encaminha `/api` |
| CI/CD | GitHub Actions | Lint, testes, build das imagens Docker e publicação no registry |
| Registry de imagens | GitHub Container Registry (ghcr.io) | Gratuito para repositórios privados no limite pessoal; qualquer servidor com Docker baixa as imagens de lá |

## Pacotes compartilhados
O ponto central da escolha por TypeScript é **não duplicar regra de negócio**:

| Pacote | Conteúdo | Usado por |
|---|---|---|
| `packages/domain` | Funções puras: dinheiro (centavos), datas de fatura, simulação de aposentadoria, cálculo da reserva, nota de saúde financeira, regras de categorização | API (fonte da verdade) e web (simulações instantâneas, como os sliders do Futuro) |
| `packages/contracts` | Schemas Zod de requisição e resposta | API (validação) e web (tipos e formulários) |
| `packages/ui` (opcional) | Componentes visuais reutilizáveis | web |

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| **Supabase / Firebase** (back-end como serviço) | Você escolheu PostgreSQL próprio. O Firestore também é fraco em somas e relatórios financeiros. |
| **Next.js** (full-stack) | Ótimo para SEO e páginas públicas, que não temos. Uma SPA mais uma API separada deixa a fronteira mais clara e facilita um app nativo futuro. |
| **NestJS** | Mais estrutura e mais cerimônia. O Fastify com módulos por pasta é suficiente para o tamanho do projeto. |
| **Python (Django/FastAPI)** ou **C# (.NET)** | Excelentes, mas obrigariam duas linguagens (o front continuaria em TS) e impediriam compartilhar regras de domínio. |
| **Ionic/Angular** | Você escolheu React. Se um dia houver app nas lojas, o Capacitor empacota o mesmo PWA em React. |
| **MongoDB** | Dados financeiros são relacionais (lançamento → categoria → classificação; conta → família). Somas e consistência são mais simples em SQL. |
| **Drizzle** em vez de Prisma | Mais leve e próximo do SQL. Troca aceitável se o Prisma incomodar. |

## Versões mínimas
Node 22 LTS · pnpm 9 · PostgreSQL 16 · TypeScript 5.6+ · React 19 · Fastify 5 · Prisma 6 · Docker Engine 24+ com Compose v2
