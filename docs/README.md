# Documentação de arquitetura · Alicerce

Sistema de finanças da família: lançamentos, plano de gastos, metas, patrimônio, investimentos, proteção e aposentadoria.
O protótipo navegável está em [`../prototipo/`](../prototipo/). Estes documentos descrevem como transformá-lo em um sistema real.

## Decisões já tomadas (dez/2026)
| Tema | Decisão |
|---|---|
| Linguagem | TypeScript no front e no back |
| Front-end | React + Vite, como **PWA instalável** (sem app nas lojas por enquanto) |
| Back-end | Node.js + Fastify (API REST) |
| Banco de dados | PostgreSQL próprio (sem back-end como serviço) |
| Containers | **Docker** obrigatório no desenvolvimento e em produção |
| Público | Começa com a nossa família, mas já é multifamília para poder escalar e, talvez, ser vendido |
| Login | E-mail e senha |
| Bancos | Importação de arquivos CSV/OFX na versão 1. Open Finance numa fase futura |
| Hospedagem | **A definir.** As opções estão em [Infraestrutura](arquitetura/07-infraestrutura.md) |

## Leitura recomendada
| # | Documento | Conteúdo |
|---|---|---|
| 1 | [Visão geral](arquitetura/01-visao-geral.md) | Objetivo, usuários, escopo, requisitos não funcionais |
| 2 | [Stack tecnológica](arquitetura/02-stack.md) | Linguagem, frameworks, bibliotecas e ferramentas |
| 3 | [Arquitetura da solução](arquitetura/03-arquitetura.md) | Diagramas (contexto, containers, módulos), estrutura do repositório |
| 4 | [Banco de dados](arquitetura/04-banco-de-dados.md) | Modelo de dados, convenções, multifamília, índices |
| 5 | [API](arquitetura/05-api.md) | Endpoints REST, contratos, erros, paginação |
| 6 | [Segurança e privacidade](arquitetura/06-seguranca.md) | Autenticação, autorização, LGPD, backups |
| 7 | [Infraestrutura e Docker](arquitetura/07-infraestrutura.md) | Containers, Compose, ambientes, CI/CD, opções de hospedagem |
| 8 | [Roadmap](arquitetura/08-roadmap.md) | Fases, do protótipo ao produto |

## Produto
- [Inventário de funcionalidades](produto/funcionalidades.md): tudo o que existe no protótipo, no app de referência e na planilha, com as lacunas

## Artefatos
- [`banco/schema.sql`](banco/schema.sql): DDL de referência para PostgreSQL 16, validado num container Docker
- [`banco/seed-categorias.sql`](banco/seed-categorias.sql): classificações e categorias padrão (as mesmas do protótipo)

## Registros de decisão (ADRs)
| ADR | Decisão | Status |
|---|---|---|
| [0001](adr/0001-typescript-full-stack.md) | TypeScript no front e no back | Aceito |
| [0002](adr/0002-postgresql.md) | PostgreSQL como banco de dados | Aceito |
| [0003](adr/0003-dinheiro-em-centavos.md) | Valores monetários em centavos (inteiros) | Proposto |
| [0004](adr/0004-monolito-modular.md) | Monólito modular em vez de microsserviços | Proposto |
| [0005](adr/0005-pwa.md) | PWA em vez de app nativo | Aceito |
| [0006](adr/0006-sessao-com-cookie.md) | Login por e-mail e senha com sessão em cookie httpOnly | Aceito (login) / Proposto (sessão) |
| [0007](adr/0007-docker.md) | Docker em todos os ambientes | Aceito |
| [0008](adr/0008-multifamilia.md) | Multifamília (multi-tenant) desde o início | Aceito |

**Aceito** = decidido por você. **Proposto** = recomendação técnica que aguarda a sua aprovação.
Para registrar uma nova decisão, copie [`adr/template.md`](adr/template.md).
