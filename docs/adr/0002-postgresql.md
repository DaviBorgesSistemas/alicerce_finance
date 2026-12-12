# ADR 0002: PostgreSQL como banco de dados

- **Status:** Aceito
- **Data:** 2026-12-12
- **Decidido por:** Davi

## Contexto
Os dados são relacionais (família → contas → lançamentos → categorias → classificações). As telas dependem de somas e agrupamentos por período e categoria, e precisam de consistência transacional (parcelas, importações). O sistema deve isolar famílias e poder escalar e ser vendido.

## Decisão
**PostgreSQL 16 próprio**, em container Docker, acessado pela API via Prisma. Isolamento por família com `household_id`, FKs compostas e **Row Level Security**.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Supabase | Também é Postgres, mas acopla login e API ao fornecedor. Fica como opção de hospedagem do banco. |
| Firebase / Firestore | Fraco em somas e relatórios; difícil garantir consistência financeira |
| MySQL / SQL Server | Sem RLS nativo equivalente (MySQL) ou com licenciamento e custo (SQL Server) |
| MongoDB | Modelo de documentos não combina com dados relacionais e somatórios |

## Consequências
- Positivas: SQL para relatórios, constraints protegem regras de negócio, RLS como segunda barreira multifamília, portável entre provedores.
- Negativas: alguém precisa cuidar de backup e atualizações (mitigado com container de backup ou Postgres gerenciado no futuro).
- Esquema de referência validado em [`../banco/schema.sql`](../banco/schema.sql).
