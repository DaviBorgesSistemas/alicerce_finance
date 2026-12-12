# 4. Banco de dados

**PostgreSQL 16**, rodando em container Docker ([ADR 0002](../adr/0002-postgresql.md), [ADR 0007](../adr/0007-docker.md)).
DDL completo e executável: [`../banco/schema.sql`](../banco/schema.sql). Categorias padrão: [`../banco/seed-categorias.sql`](../banco/seed-categorias.sql).

## 4.1 Convenções
| Regra | Detalhe |
|---|---|
| Nomes | Tabelas e colunas em inglês, `snake_case`, tabelas no plural. A interface fica em português. |
| Chave primária | `uuid` (a API gera UUID v7, ordenável no tempo; o banco tem `gen_random_uuid()` como padrão) |
| Dinheiro | `bigint` em **centavos**, sufixo `_cents` ([ADR 0003](../adr/0003-dinheiro-em-centavos.md)). R$ 1.234,56 = `123456`. |
| Sinal | Em `transactions.amount_cents`: **negativo = saída**, **positivo = entrada**. Nas demais tabelas os valores são sempre ≥ 0. |
| Datas de negócio | `date`. Meses de referência são `date` no dia 1 (`2026-12-01`), validados por `CHECK`. |
| Instantes | `timestamptz` (`created_at`, `updated_at`), atualizados por trigger |
| Percentuais | Inteiros em pontos-base: `real_rate_bp = 400` significa 4,00% |
| Exclusão | Lógica (`deleted_at`, `archived_at`) em lançamentos, contas, cartões e categorias. Física apenas na exclusão da conta do usuário (LGPD). |
| Enum | Tipos `ENUM` do Postgres para valores fechados (`group_kind`, `project_priority`…) |

## 4.2 Multifamília (multi-tenant)
Decisão: **banco único, schema único, coluna `household_id` em todas as tabelas de dados** ([ADR 0008](../adr/0008-multifamilia.md)). São três barreiras contra vazamento entre famílias:

1. **Aplicação:** o `household_id` vem da sessão (nunca do corpo da requisição) e todo repositório filtra por ele.
2. **Chaves estrangeiras compostas:** `(household_id, category_id) → categories(household_id, id)`. É impossível, até por bug, ligar um lançamento da família A a uma categoria da família B.
3. **Row Level Security (RLS):** a API conecta com o papel `alicerce_app` e define `app.household_id` a cada transação. Se uma consulta esquecer o filtro, o Postgres devolve só as linhas daquela família. Sem a variável definida, não devolve nada.

```ts
// Exemplo (Prisma): toda requisição autenticada roda dentro disto
await prisma.$transaction(async (tx) => {
  await tx.$executeRaw`SELECT set_config('app.household_id', ${householdId}, true)`;
  return handler(tx);
});
```

> Alternativas avaliadas: um *schema* ou um banco por família isola mais, mas complica migrações, backups e relatórios. Só valeria com centenas de famílias ou exigência contratual.

## 4.3 Modelo de dados
```mermaid
erDiagram
    users ||--o{ household_members : "participa"
    households ||--o{ household_members : "tem"
    users ||--o{ sessions : "abre"
    households ||--o{ people : "titulares e dependentes"
    households ||--o{ category_groups : "classificações"
    category_groups ||--o{ categories : "agrupa"
    categories ||--o{ subcategories : "detalha"
    households ||--o{ accounts : ""
    households ||--o{ cards : ""
    people |o--o{ accounts : "titular"
    people |o--o{ cards : "titular"
    accounts |o--o{ cards : "paga fatura"
    households ||--o{ transactions : ""
    accounts |o--o{ transactions : "meio (conta)"
    cards |o--o{ transactions : "meio (cartão)"
    categories |o--o{ transactions : "classifica"
    subcategories |o--o{ transactions : ""
    transactions }o--o{ tags : "transaction_tags"
    import_batches |o--o{ transactions : "originou"
    recurring_rules |o--o{ transactions : "gerou"
    categories ||--o{ categorization_rules : "alvo"
    categories ||--o{ budget_entries : "média e meta"
    households ||--o{ projects : ""
    households ||--o| retirement_plans : ""
    accounts ||--o{ investments : "custodia"
    investments ||--o{ investment_balances : "histórico"
    households ||--o{ assets : "bens"
    households ||--o{ debts : "dívidas"
    people ||--o| protection_needs : "necessidade"
    people |o--o{ insurance_policies : "segurado"
    households ||--o{ audit_log : ""
```

## 4.4 Tabelas por módulo
| Módulo | Tabelas | Observações |
|---|---|---|
| Identidade | `users`, `sessions`, `password_resets`, `invitations` | Globais (fora do RLS). Sessão e tokens guardam só o **hash**. |
| Família | `households`, `household_members`, `people` | Papéis: `owner`, `admin`, `member`, `viewer` (planejador). `people` inclui dependentes sem login. |
| Categorias | `category_groups`, `categories`, `subcategories`, `categorization_rules` | Cada família recebe uma cópia das categorias padrão e pode editá-las. `code` identifica as padrão para relatórios e regras. |
| Contas | `accounts`, `cards` | `balance_cents` é o saldo informado ou conciliado. A fatura é calculada pelos lançamentos. |
| Lançamentos | `transactions`, `tags`, `transaction_tags`, `recurring_rules`, `import_batches` | Exatamente um meio: `account_id` **ou** `card_id` (`CHECK num_nonnulls = 1`). Parcelas compartilham `series_id`. |
| Plano | `budget_entries` | Versionado por mês: alterar a meta em março não muda o histórico de janeiro. |
| Futuro | `projects`, `retirement_plans` | Idade atual = `people.birth_date` da pessoa de referência. |
| Patrimônio e investimentos | `investments`, `investment_balances`, `assets`, `debts` | `investments.goal` alimenta a reserva e os objetivos. |
| Proteção | `protection_needs`, `insurance_policies` | |
| Transversal | `audit_log` | Quem alterou o quê (`changes` em JSONB) |

## 4.5 Consultas críticas e índices
| Tela | Consulta | Índice |
|---|---|---|
| Lançamentos | Lançamentos do mês da família, ordenados por data | `transactions_household_date_idx (household_id, date DESC)` parcial `deleted_at IS NULL` |
| Plano | Soma por categoria em um período | `transactions_household_category_date_idx` |
| Contas | Uso da fatura aberta do cartão | `transactions_card_statement_idx (card_id, statement_month)` |
| Alerta "sem categoria" | Contagem de pendentes | `transactions_uncategorized_idx` parcial |
| Importação | Deduplicação | Únicos parciais `(account_id, external_id)` e `(card_id, external_id)` + `dedup_hash` |

Exemplo, gasto do mês por categoria (tela Plano):
```sql
SELECT c.id, c.name, -sum(t.amount_cents) AS spent_cents
FROM transactions t
JOIN categories c ON c.household_id = t.household_id AND c.id = t.category_id
WHERE t.household_id = $1
  AND t.date >= $2::date AND t.date < ($2::date + interval '1 month')
  AND t.deleted_at IS NULL
GROUP BY c.id, c.name;
```

Exemplo, plano vigente em um mês (última versão com `effective_month <= mês`):
```sql
SELECT DISTINCT ON (category_id) category_id, avg_cents, goal_cents
FROM budget_entries
WHERE household_id = $1 AND effective_month <= $2
ORDER BY category_id, effective_month DESC;
```

## 4.6 Regras de negócio que vivem no banco
- Lançamento com valor zero é proibido (`CHECK amount_cents <> 0`).
- `statement_month` só existe para lançamentos de cartão.
- Parcela `n` de `N` exige `1 ≤ n ≤ N`.
- Dia de fechamento e de vencimento entre 1 e 31. Em meses curtos, o `packages/domain` usa o último dia do mês.
- Expectativa de vida maior que a idade de aposentadoria.

Regras mais complexas (nota de saúde financeira, simulação de aposentadoria, cálculo do mês da fatura) ficam em `packages/domain`, com testes unitários.

## 4.7 Migrações e dados
- **Prisma Migrate** gera as migrações a partir do `schema.prisma`. Em migrações SQL manuais ficam o RLS, os índices parciais e as FKs com `SET NULL (coluna)`, que o Prisma não expressa.
- As migrações rodam num container de uso único (`docker compose run --rm api pnpm prisma migrate deploy`) antes de subir a nova versão da API.
- **Seed:** `create_default_categories(household_id)` é chamado quando uma família é criada.
- **Migração do protótipo:** um script lê o JSON exportado pelo protótipo (menu do usuário → *Exportar backup*) e grava no banco, convertendo reais em centavos.
- **Migração da planilha:** importador opcional das abas `Lançamentos - <mês>`, que mapeia *Classificação* e *Categoria* para os `code` padrão.

## 4.8 Volume e crescimento
Uma família ativa gera cerca de 100 a 300 lançamentos por mês, ou até ~36 mil em 10 anos. Mesmo com mil famílias são dezenas de milhões de linhas, volume tranquilo para um Postgres bem indexado. Particionar `transactions` por data só seria necessário muito além disso.
