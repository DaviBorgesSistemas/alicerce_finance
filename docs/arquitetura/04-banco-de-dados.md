# 4. Banco de dados

**SQLite** num arquivo local, acessado pelo **drift** e criptografado com **SQLCipher** ([ADR 0002](../adr/0002-sqlite-local-com-drift.md), [ADR 0005](../adr/0005-banco-criptografado-e-senha.md)).

- Especificação das tabelas: [`../banco/schema.sql`](../banco/schema.sql), validada no SQLite 3.49 (27 tabelas).
- Categorias padrão: [`../banco/categorias-padrao.json`](../banco/categorias-padrao.json) (10 classificações, 56 categorias, as mesmas do protótipo).
- **Do documento para o código:** `packages/alicerce_data/tool/reference_files.dart` gera `lib/src/db/schema.drift` (lido pelo drift) e a constante das categorias a partir desses dois arquivos. Um teste falha se as cópias ficarem desatualizadas, e outro compara a estrutura do banco criado pelo drift com a do `schema.sql`. Fluxo para mudar o esquema: editar o `schema.sql`, rodar `dart run tool/reference_files.dart`, depois `dart run build_runner build`, e escrever a migração.
- **Gravações** nas tabelas sincronizáveis passam só pelo `SyncedWriter` (`lib/src/sync/synced_writer.dart`), que preenche `created_at`/`updated_at` pelo relógio lógico e registra a linha na `sync_outbox`, na mesma transação.
- **Repositórios** (`lib/src/repositories/`): implementam as interfaces do core (`AccountRepository`, `CreditCardRepository`, `PersonRepository`...). O filtro por família e por `deleted_at IS NULL`, a exclusão lógica e o "desfazer" ficam num ponto só, `HouseholdRows`.
- **Nomes das classes de linha do drift:** quando o core tem uma entidade com o mesmo nome, a linha da tabela ganha o sufixo `Row` (`accounts` → `AccountRow`, `cards` → `CardRow`, `people` → `PersonRow`, `category_groups` → `CategoryGroupRow`, `categories` → `CategoryRow`, `transactions` → `TransactionRow`, `tags` → `TagRow`, `transaction_tags` → `TransactionTagRow`), definido em `tool/reference_files.dart`. O app nunca vê essas classes, só as entidades do core.

## 4.1 Local do arquivo
`%APPDATA%\Alicerce\alicerce.db` (pasta de dados do usuário do Windows). O app nunca grava dentro da pasta de instalação.

## 4.2 Convenções
| Regra | Detalhe |
|---|---|
| Nomes | Tabelas e colunas em inglês, `snake_case`, tabelas no plural. A interface fica em português. |
| Tabelas | `STRICT` (o SQLite recusa tipos errados) |
| Chave primária | `id TEXT` com **UUID v7** gerado no app ([ADR 0006](../adr/0006-esquema-pronto-para-sincronizacao.md)) |
| Família | `household_id` em toda tabela de dados ([ADR 0007](../adr/0007-multifamilia-no-modelo.md)) |
| Dinheiro | `INTEGER` em **centavos**, sufixo `_cents` ([ADR 0003](../adr/0003-dinheiro-em-centavos.md)). R$ 1.234,56 = `123456`. |
| Sinal | Em `transactions.amount_cents`: **negativo = saída**, **positivo = entrada**. Nas demais tabelas, valores ≥ 0. |
| Datas | `TEXT 'AAAA-MM-DD'`; meses `TEXT 'AAAA-MM'`. Validadas por `CHECK`; comparação de texto já ordena corretamente. |
| Instantes | `TEXT` ISO-8601 em UTC (`created_at`, `updated_at`, `deleted_at`), preenchidos pelo repositório. `updated_at` segue o relógio lógico da sincronização: nunca anda para trás ([ADR 0009](../adr/0009-sincronizacao-por-pasta-compartilhada.md)) |
| Percentuais | Pontos-base: `real_rate_bp = 400` é 4,00% |
| Valores fechados | `TEXT` com `CHECK (... IN (...))`, mapeados para `enum` no Dart |
| Booleanos | `INTEGER` 0/1 |
| Exclusão | **Lógica** (`deleted_at`) em todas as tabelas sincronizáveis. `archived_at` esconde contas, cartões e categorias sem excluir. |
| Unicidade | Índices únicos parciais `WHERE deleted_at IS NULL`, para permitir recriar algo excluído |

`settings` (preferências do aparelho: chaves `sync`, `backup`, esta com a pasta da cópia automática e as datas do último backup, e `notifications`, com o aviso do Windows ligado ou desligado e os alertas já avisados), `audit_log` (histórico local), `sync_outbox` e `sync_peers` (controle da sincronização) **não** seguem as regras de sincronização.

## 4.3 Modelo de dados
```mermaid
erDiagram
    households ||--o{ people : "titulares e dependentes"
    households ||--o{ category_groups : "classificações"
    category_groups ||--o{ categories : "agrupa"
    categories ||--o{ subcategories : "detalha"
    people |o--o{ accounts : "titular"
    people |o--o{ cards : "titular"
    accounts |o--o{ cards : "paga a fatura"
    accounts |o--o{ transactions : "meio (conta)"
    cards |o--o{ transactions : "meio (cartão)"
    categories |o--o{ transactions : "classifica"
    subcategories |o--o{ transactions : ""
    transactions ||--o{ transaction_tags : ""
    tags ||--o{ transaction_tags : ""
    import_batches |o--o{ transactions : "originou"
    recurring_rules |o--o{ transactions : "gerou"
    categories ||--o{ categorization_rules : "alvo"
    categories ||--o{ budget_entries : "média e meta"
    subcategories ||--o{ subcategory_budget_entries : "média e meta"
    households ||--o{ projects : ""
    households ||--o| retirement_plans : ""
    accounts ||--o{ investments : "custodia"
    investments ||--o{ investment_balances : "histórico"
    households ||--o{ assets : "bens"
    households ||--o{ debts : "dívidas"
    households ||--o{ net_worth_snapshots : "fotografia mensal"
    people ||--o| protection_needs : "necessidade"
    people |o--o{ insurance_policies : "segurado"
```
Toda tabela também se liga a `households` por `household_id` (omitido no diagrama).

## 4.4 Tabelas por módulo
| Módulo | Tabelas | Observações |
|---|---|---|
| Família | `households`, `people` | `people` inclui dependentes. Idade atual vem de `birth_date`. |
| Categorias | `category_groups`, `categories`, `subcategories`, `categorization_rules` | Cada família recebe uma cópia das padrão e pode editá-las, criar classificações e categorias próprias (sem `code`) e arquivar categorias ([ADR 0013](../adr/0013-categorias-editaveis-e-metas-por-subcategoria.md)). `code` identifica as padrão para regras e importação. |
| Contas | `accounts`, `cards` | `cards.variant` é a etiqueta opcional do cartão. `balance_cents` é o saldo informado ou conciliado. A fatura é calculada pelos lançamentos. O pagamento importado do extrato do cartão tem só o lado do cartão, com o `transfer_id` igual ao próprio id. |
| Lançamentos | `transactions`, `tags`, `transaction_tags`, `recurring_rules`, `import_batches` | Exatamente um meio: `account_id` **ou** `card_id`. Parcelas compartilham `series_id`. Os dois lados de uma transferência compartilham `transfer_id`. `recurring_rules` está reservada para um cadastro explícito de recorrências; por ora os previstos são **detectados** pelos meses anteriores, sem gravar nada (decidido em 14/12/2026), e a tabela não é usada. O pagamento de fatura também: saída na conta e crédito no cartão (com `statement_month`), os dois na categoria neutra `fatura`; o total da fatura é a soma, por `(card_id, statement_month)`, das compras sem `transfer_id`, e o pago é a soma dos créditos com `transfer_id`. |
| Plano | `budget_entries`, `subcategory_budget_entries` | Versionados por mês: mudar a meta em março não altera janeiro. A edição grava sempre a versão do mês atual ([ADR 0012](../adr/0012-plano-versionado-e-metas.md)). Quando a categoria tem valores por subcategoria, a linha dela em `budget_entries` é a **soma** das subcategorias, gravada na mesma transação ([ADR 0013](../adr/0013-categorias-editaveis-e-metas-por-subcategoria.md)); por isso as consultas do plano só leem `budget_entries`. |
| Futuro | `projects`, `retirement_plans` | |
| Patrimônio e investimentos | `investments`, `investment_balances`, `assets`, `debts`, `net_worth_snapshots`, `monthly_goal_shares` | `investments.goal` alimenta a reserva e os objetivos. `debts.due_day` é o dia da parcela (entra na Agenda). `net_worth_snapshots` guarda, por mês, o total dos ativos e das dívidas na **última gravação do mês** (o app a atualiza sempre que o patrimônio muda); só ela alimenta o gráfico de evolução do patrimônio líquido, que mostra apenas meses registrados, sem estimativa. O patrimônio de hoje não é gravado: é calculado (investimentos + saldo informado nas contas + bens − dívidas). |
| Proteção | `protection_needs`, `insurance_policies` | |
| Local | `settings`, `audit_log` | Não sincronizadas |
| Sincronização | `sync_outbox`, `sync_peers` | Locais. Fila do que este computador gravou e ainda não enviou; último lote lido de cada outro computador ([Arquitetura 3.7](03-arquitetura.md#37-sincronização-entre-computadores-sem-servidor)) |

## 4.5 Consultas críticas e índices
| Tela | Consulta | Índice |
|---|---|---|
| Lançamentos | Lançamentos do mês, ordenados por data | `transactions_household_date_idx` (parcial, sem excluídos) |
| Plano | Soma por categoria num período | `transactions_household_category_date_idx` |
| Relatórios | Entradas e saídas por mês e categoria, sem transferências (`GROUP BY` mês, categoria); totais por tag; anos com lançamentos (`SELECT DISTINCT` do ano, aba Anual) | `transactions_household_date_idx`; nas tags, também o único `(transaction_id, tag_id)` de `transaction_tags` |
| Contas | Total e pago de cada fatura (`GROUP BY card_id, statement_month`), uso do limite | `transactions_card_statement_idx` |
| Alerta "sem categoria" | Contagem de pendentes | `transactions_uncategorized_idx` |
| Importação | Deduplicação | Únicos `(account_id, external_id)` e `(card_id, external_id)` + `dedup_hash` |
| Sincronização | O que mudou desde X (foto completa, servidor) | `transactions_sync_idx (household_id, updated_at)` |
| Sincronização | Próximo lote a enviar | `sync_outbox` (ordem de `seq`), único `(entity, entity_id)` |

Gasto do mês por categoria (tela Plano):
```sql
SELECT c.id, c.name, -SUM(t.amount_cents) AS spent_cents
FROM transactions t
JOIN categories c ON c.id = t.category_id
WHERE t.household_id = :household
  AND t.date >= :inicio AND t.date < :fim        -- '2026-12-01' e '2027-01-01'
  AND t.deleted_at IS NULL
GROUP BY c.id, c.name;
```

O app usa a forma sem `JOIN` (só `category_id`), com o período de um mês ou do ano inteiro (`DriftBudgetRepository.watchSpending`).

Entradas e saídas por mês e categoria (tela Relatórios, `DriftReportRepository.watchCategoryTotals`). As duas somas vêm separadas, lançamento a lançamento, para o fluxo de caixa contar como as telas do mês (sem categoria, pelo sinal) e a tendência descontar os estornos; transferências e pagamentos de fatura (`transfer_id`) ficam de fora:
```sql
SELECT substr(date, 1, 7) AS month, category_id,
  SUM(MAX(amount_cents, 0))  AS income_cents,
  -SUM(MIN(amount_cents, 0)) AS expense_cents
FROM transactions
WHERE household_id = :household AND deleted_at IS NULL
  AND transfer_id IS NULL AND date BETWEEN :inicio AND :fim   -- '2026-06-01' e '2026-12-31'
GROUP BY month, category_id;
```

Plano vigente num mês (última versão com `effective_month <= mês`). A tabela é pequena (uma linha por categoria e por mês em que o plano mudou), então o app lê todas as versões e escolhe a que vale em cada mês no core (`BudgetHistory`); assim o período anual soma a versão de cada mês sem doze consultas. Uma edição grava sempre a versão do mês atual ([ADR 0012](../adr/0012-plano-versionado-e-metas.md)). A consulta equivalente em SQL:
```sql
SELECT b.category_id, b.avg_cents, b.goal_cents
FROM budget_entries b
WHERE b.household_id = :household AND b.deleted_at IS NULL
  AND b.effective_month = (
    SELECT MAX(effective_month) FROM budget_entries x
    WHERE x.category_id = b.category_id AND x.deleted_at IS NULL AND x.effective_month <= :mes
  );
```

## 4.6 Regras garantidas pelo banco
- Lançamento com valor zero é proibido.
- Exatamente um meio de pagamento (conta ou cartão).
- `statement_month` só existe em lançamento de cartão.
- Parcela `n` de `N` exige `1 ≤ n ≤ N`.
- Dias de fechamento e vencimento entre 1 e 31 (em meses curtos, o core usa o último dia).
- Expectativa de vida maior que a idade de aposentadoria.
- Datas e meses no formato correto.

Regras mais complexas ficam em `alicerce_core`, com testes.

## 4.7 Migrações
- O drift numera as versões do esquema (`schemaVersion`) e roda as migrações ao abrir o banco.
- Cada migração tem teste (`packages/alicerce_data/test/db/migration_test.dart`): cria o banco da versão anterior a partir da sua "fotografia" e confere que, migrado, ele fica com a mesma estrutura de um banco novo e mantém as linhas. As fotografias são o `schema.sql` de cada versão publicada, guardado em `test/db/schema_snapshots/schema_v<N>.sql`; o `schema dump` do `drift_dev` 2.34.0 não funciona com o drift 2.34.4.
- Versão atual: **6**. A 2 trouxe as colunas `transactions.payment_method` e `transactions.person_id` ([ADR 0010](../adr/0010-modelo-de-lancamentos.md)); a 3, a coluna `debts.due_day` e a tabela `net_worth_snapshots` (Fase 3, tela Patrimônio); a 4, a tabela `subcategory_budget_entries` (metas por subcategoria) e a troca das cores padrão antigas das classificações pelas validadas para daltonismo, só nas que ainda estavam com a cor antiga ([ADR 0013](../adr/0013-categorias-editaveis-e-metas-por-subcategoria.md)); a 5, a tabela `monthly_goal_shares` (quanto da meta de investimento mensal vai para cada objetivo); a 6, a coluna `cards.variant` (Platinum, Gold, Bandeirado, Company). Colunas novas entram no fim da tabela, para o banco migrado ficar igual ao criado do zero.
- Antes de migrar, o app faz uma cópia do arquivo (`alicerce.db.bak-v<N>`, onde `N` é a versão de origem), em `openEncryptedDatabase`.

## 4.8 Primeira execução e importações
1. O usuário cria a senha. O app cria o banco, a família, os titulares e as categorias de `categorias-padrao.json`.
   Alternativa: **Entrar numa família existente** pela pasta de sincronização; nesse caso nada é semeado e os dados vêm da foto mais recente ([Arquitetura 3.7](03-arquitetura.md#entrar-com-um-computador-novo)).
2. Importações disponíveis:
   - **Backup JSON** do próprio Alicerce (restauração): `{ app, formatVersion, schemaVersion, exportedAt, tables }`, com uma lista de linhas por tabela sincronizável (colunas e valores iguais aos do banco, centavos e ISO-8601). Restaurar **substitui** tudo, inclusive a família (o backup pode ser de outro computador), numa transação; a `sync_outbox` é refeita com todas as linhas;
   - **Backup JSON do protótipo** (menu do usuário → Exportar backup), convertendo reais em centavos e substituindo os dados como a restauração acima (`PrototypeBackup`). Entram família, pessoas, classificações, categorias, contas, cartões e lançamentos (com tags); o lote fica em `import_batches` com `source = 'backup_prototipo'`. Plano, projetos, aposentadoria, investimentos, bens, dívidas e proteção ficam de fora até o app ter essas telas;
   - **Planilha `Financeiro 2026.xlsx`**: abas `Geral` (rendas) e `Lançamentos - <mês>`, lidas como um extrato (`source = 'planilha'`) para a conta ou o cartão que o usuário escolher. O valor da planilha é sem sinal: renda e reembolso são entradas, o resto é saída. *Classificação* e *Categoria* são mapeadas para os `code` padrão por apelidos (`matchCategoryByName`); o que não bate fica sem categoria. Aba com datas de outro mês não é importada;
   - **Extratos CSV/OFX** por conta ou cartão.

## 4.9 Volume
Uma família ativa gera cerca de 100 a 300 lançamentos por mês, ou até ~36 mil em 10 anos. É um volume pequeno para o SQLite com os índices acima.

**Medição com 36 mil lançamentos** (`cd packages/alicerce_data; dart run tool/performance_benchmark.dart`, banco em memória; refaça depois de mexer numa consulta de tela): lançamentos do mês, Início, Plano, Relatórios (12 meses e 10 anos), anos com lançamentos, faturas e uso das categorias ficam abaixo de 50 ms; a busca global (Ctrl+K), que compara o texto no Dart por causa dos acentos, leva de 250 a 350 ms; exportar os lançamentos em CSV, cerca de 0,8 s. A busca chegou a quase 3 s antes de calcular a marca de "pagamento de fatura" só para os resultados: a subconsulta dessa marca varre a tabela por `transfer_id` (não há índice) e só é barata para um mês de linhas.
