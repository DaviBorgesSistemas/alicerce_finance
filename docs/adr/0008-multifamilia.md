# ADR 0008: Multifamília (multi-tenant) desde o início

- **Status:** Aceito
- **Data:** 2026-12-12
- **Decidido por:** Davi

## Contexto
O sistema começa para uma família, mas deve poder escalar para várias e, talvez, ser vendido. Adicionar o isolamento entre clientes depois exigiria migrar todos os dados e revisar todas as consultas.

## Decisão
- Toda tabela de dados tem `household_id`.
- **Banco único, schema único**, com três barreiras: filtro na aplicação (família vinda da sessão), **FKs compostas** `(household_id, id)` e **Row Level Security** no Postgres.
- Usuários podem pertencer a mais de uma família (ex.: um planejador convidado), com papéis `owner`, `admin`, `member` e `viewer`.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Single-tenant (sem `household_id`) | Barato agora, caro depois: inviabiliza vender sem reescrever |
| Schema por família | Isola mais, mas multiplica migrações e complica relatórios e backup |
| Banco por família | Isolamento máximo, custo operacional alto; só faria sentido por exigência contratual |

## Consequências
- Positivas: pronto para novas famílias sem migração; isolamento testado no banco (ver [banco de dados §4.2](../arquitetura/04-banco-de-dados.md)).
- Negativas: cada transação precisa definir `app.household_id`, e os índices começam por `household_id`.
- Testes automatizados de isolamento entre famílias são obrigatórios no CI.
