-- =====================================================================
-- Alicerce · esquema de referência para SQLite (3.37+, tabelas STRICT)
--
-- O código real das tabelas é gerado pelo drift no pacote alicerce_data;
-- este arquivo é a especificação. Ver docs/arquitetura/04-banco-de-dados.md.
--
-- Convenções (ADR 0003, 0006, 0007):
--   id            TEXT  UUID v7 gerado no app
--   household_id  TEXT  família dona da linha
--   *_cents       INTEGER  dinheiro em centavos (lançamentos: negativo = saída)
--   *_bp          INTEGER  pontos-base (400 = 4,00%)
--   datas         TEXT 'AAAA-MM-DD'   meses TEXT 'AAAA-MM'
--   instantes     TEXT ISO-8601 em UTC ('2026-12-13T14:05:00.000Z')
--   booleanos     INTEGER 0/1
--   deleted_at    exclusão lógica (a linha continua para a sincronização propagar)
--   updated_at    relógio lógico: max(agora, maior updated_at visto + 1 ms) (ADR 0009)
-- =====================================================================
PRAGMA foreign_keys = ON;

-- ---------------------------------------------------------------------
-- Configurações locais do aparelho (não sincronizadas)
-- ---------------------------------------------------------------------
CREATE TABLE settings (
  "key"      TEXT PRIMARY KEY,                -- entre aspas: KEY é palavra reservada
  value      TEXT NOT NULL,          -- JSON
  updated_at TEXT NOT NULL
) STRICT;

-- ---------------------------------------------------------------------
-- Família e pessoas
-- ---------------------------------------------------------------------
CREATE TABLE households (
  id                        TEXT PRIMARY KEY,
  name                      TEXT NOT NULL,                  -- "Ana, Davi e Elisa"
  emergency_months          INTEGER NOT NULL DEFAULT 6 CHECK (emergency_months BETWEEN 1 AND 36),
  monthly_invest_goal_cents INTEGER NOT NULL DEFAULT 0 CHECK (monthly_invest_goal_cents >= 0),
  created_at                TEXT NOT NULL,
  updated_at                TEXT NOT NULL,
  deleted_at                TEXT
) STRICT;

CREATE TABLE people (
  id           TEXT PRIMARY KEY,
  household_id TEXT NOT NULL REFERENCES households(id),
  name         TEXT NOT NULL,
  kind         TEXT NOT NULL DEFAULT 'titular' CHECK (kind IN ('titular', 'dependente')),
  birth_date   TEXT CHECK (birth_date IS NULL OR birth_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
  sort_order   INTEGER NOT NULL DEFAULT 0,
  created_at   TEXT NOT NULL,
  updated_at   TEXT NOT NULL,
  deleted_at   TEXT
) STRICT;
CREATE INDEX people_household_idx ON people (household_id);

-- ---------------------------------------------------------------------
-- Classificações, categorias e subcategorias
-- ---------------------------------------------------------------------
CREATE TABLE category_groups (                    -- "classificações"
  id           TEXT PRIMARY KEY,
  household_id TEXT NOT NULL REFERENCES households(id),
  code         TEXT,                              -- código estável das padrão: 'obrig', 'neutra'...
  name         TEXT NOT NULL,
  kind         TEXT NOT NULL CHECK (kind IN ('income', 'expense', 'neutral', 'invest')),
  color        TEXT NOT NULL DEFAULT '#8b918e',
  sort_order   INTEGER NOT NULL DEFAULT 0,
  created_at   TEXT NOT NULL,
  updated_at   TEXT NOT NULL,
  deleted_at   TEXT
) STRICT;
CREATE UNIQUE INDEX category_groups_code_uq ON category_groups (household_id, code) WHERE code IS NOT NULL;

CREATE TABLE categories (
  id           TEXT PRIMARY KEY,
  household_id TEXT NOT NULL REFERENCES households(id),
  group_id     TEXT NOT NULL REFERENCES category_groups(id),
  code         TEXT,
  name         TEXT NOT NULL,
  description  TEXT NOT NULL DEFAULT '',
  icon         TEXT NOT NULL DEFAULT 'box',
  sort_order   INTEGER NOT NULL DEFAULT 0,
  archived_at  TEXT,
  created_at   TEXT NOT NULL,
  updated_at   TEXT NOT NULL,
  deleted_at   TEXT
) STRICT;
CREATE INDEX categories_group_idx ON categories (group_id);
CREATE UNIQUE INDEX categories_code_uq ON categories (household_id, code) WHERE code IS NOT NULL;

CREATE TABLE subcategories (
  id           TEXT PRIMARY KEY,
  household_id TEXT NOT NULL REFERENCES households(id),
  category_id  TEXT NOT NULL REFERENCES categories(id),
  name         TEXT NOT NULL,
  sort_order   INTEGER NOT NULL DEFAULT 0,
  archived_at  TEXT,
  created_at   TEXT NOT NULL,
  updated_at   TEXT NOT NULL,
  deleted_at   TEXT
) STRICT;
CREATE INDEX subcategories_category_idx ON subcategories (category_id);

-- ---------------------------------------------------------------------
-- Contas e cartões
-- ---------------------------------------------------------------------
CREATE TABLE accounts (
  id                 TEXT PRIMARY KEY,
  household_id       TEXT NOT NULL REFERENCES households(id),
  owner_person_id    TEXT REFERENCES people(id),
  institution        TEXT NOT NULL,                 -- "Nubank"
  name               TEXT,                          -- apelido opcional
  type               TEXT NOT NULL DEFAULT 'corrente'
                     CHECK (type IN ('corrente', 'poupanca', 'investimento', 'carteira', 'outra')),
  color              TEXT NOT NULL DEFAULT '#0e6b5c',
  initials           TEXT CHECK (initials IS NULL OR length(initials) <= 3),
  balance_cents      INTEGER NOT NULL DEFAULT 0,    -- saldo informado/conciliado
  balance_updated_at TEXT,
  archived_at        TEXT,
  created_at         TEXT NOT NULL,
  updated_at         TEXT NOT NULL,
  deleted_at         TEXT
) STRICT;
CREATE INDEX accounts_household_idx ON accounts (household_id);

CREATE TABLE cards (
  id                 TEXT PRIMARY KEY,
  household_id       TEXT NOT NULL REFERENCES households(id),
  owner_person_id    TEXT REFERENCES people(id),
  payment_account_id TEXT REFERENCES accounts(id),  -- conta que paga a fatura
  name               TEXT NOT NULL,                 -- "Nubank Platinum"
  last4              TEXT NOT NULL CHECK (last4 GLOB '[0-9][0-9][0-9][0-9]'),
  limit_cents        INTEGER NOT NULL DEFAULT 0 CHECK (limit_cents >= 0),
  closing_day        INTEGER NOT NULL CHECK (closing_day BETWEEN 1 AND 31),
  due_day            INTEGER NOT NULL CHECK (due_day BETWEEN 1 AND 31),
  color              TEXT NOT NULL DEFAULT '#3a3a3a',
  archived_at        TEXT,
  created_at         TEXT NOT NULL,
  updated_at         TEXT NOT NULL,
  deleted_at         TEXT,
  -- Versão 6 do esquema (CON-07). No fim da tabela, onde o ALTER TABLE da
  -- migração a coloca, para o banco migrado ficar igual ao criado do zero.
  variant            TEXT CHECK (variant IS NULL OR variant IN ('platinum', 'gold', 'branded', 'company'))
) STRICT;
CREATE INDEX cards_household_idx ON cards (household_id);

-- ---------------------------------------------------------------------
-- Importação, recorrências e lançamentos
-- ---------------------------------------------------------------------
CREATE TABLE import_batches (
  id           TEXT PRIMARY KEY,
  household_id TEXT NOT NULL REFERENCES households(id),
  account_id   TEXT REFERENCES accounts(id),
  card_id      TEXT REFERENCES cards(id),
  source       TEXT NOT NULL CHECK (source IN ('csv', 'ofx', 'planilha', 'backup_prototipo')),
  file_name    TEXT,
  file_sha256  TEXT,                                -- evita reimportar o mesmo arquivo
  total_rows   INTEGER NOT NULL DEFAULT 0,
  inserted     INTEGER NOT NULL DEFAULT 0,
  duplicates   INTEGER NOT NULL DEFAULT 0,
  created_at   TEXT NOT NULL,
  updated_at   TEXT NOT NULL,
  deleted_at   TEXT,
  CHECK ((account_id IS NULL) <> (card_id IS NULL) OR source IN ('planilha', 'backup_prototipo'))
) STRICT;

CREATE TABLE recurring_rules (
  id                   TEXT PRIMARY KEY,
  household_id         TEXT NOT NULL REFERENCES households(id),
  description          TEXT NOT NULL,
  merchant             TEXT NOT NULL DEFAULT '',
  amount_cents         INTEGER NOT NULL CHECK (amount_cents <> 0),
  category_id          TEXT REFERENCES categories(id),
  account_id           TEXT REFERENCES accounts(id),
  card_id              TEXT REFERENCES cards(id),
  day_of_month         INTEGER NOT NULL CHECK (day_of_month BETWEEN 1 AND 31),
  start_month          TEXT NOT NULL CHECK (start_month GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]'),
  end_month            TEXT CHECK (end_month IS NULL OR end_month GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]'),
  last_generated_month TEXT,
  active               INTEGER NOT NULL DEFAULT 1 CHECK (active IN (0, 1)),
  created_at           TEXT NOT NULL,
  updated_at           TEXT NOT NULL,
  deleted_at           TEXT,
  CHECK ((account_id IS NULL) <> (card_id IS NULL))
) STRICT;

CREATE TABLE transactions (
  id                 TEXT PRIMARY KEY,
  household_id       TEXT NOT NULL REFERENCES households(id),
  date               TEXT NOT NULL CHECK (date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
  amount_cents       INTEGER NOT NULL CHECK (amount_cents <> 0),
  category_id        TEXT REFERENCES categories(id),     -- NULL = sem categoria
  subcategory_id     TEXT REFERENCES subcategories(id),
  merchant           TEXT NOT NULL DEFAULT '',
  description        TEXT NOT NULL DEFAULT '',
  notes              TEXT,
  account_id         TEXT REFERENCES accounts(id),
  card_id            TEXT REFERENCES cards(id),
  statement_month    TEXT CHECK (statement_month IS NULL OR statement_month GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]'),
  series_id          TEXT,                               -- parcelas da mesma compra
  installment_number INTEGER,
  installment_total  INTEGER,
  transfer_id        TEXT,                               -- liga os dois lados de uma transferência
  recurring_rule_id  TEXT REFERENCES recurring_rules(id),
  import_batch_id    TEXT REFERENCES import_batches(id),
  external_id        TEXT,                               -- FITID do OFX
  dedup_hash         TEXT,                               -- sha256(data|valor|descrição normalizada)
  created_at         TEXT NOT NULL,
  updated_at         TEXT NOT NULL,
  deleted_at         TEXT,
  -- Versão 2 do esquema (ADR 0010). No fim da tabela, onde o ALTER TABLE da
  -- migração as coloca, para o banco migrado ficar igual ao criado do zero.
  payment_method     TEXT CHECK (payment_method IS NULL OR payment_method IN
                       ('pix', 'debito', 'credito', 'boleto', 'dinheiro', 'transferencia', 'outro')),
  person_id          TEXT REFERENCES people(id),         -- titular (ex.: de quem é a renda)
  CHECK ((account_id IS NULL) <> (card_id IS NULL)),
  CHECK (card_id IS NOT NULL OR statement_month IS NULL),
  CHECK ((installment_number IS NULL) = (installment_total IS NULL)),
  CHECK (installment_number IS NULL OR installment_number BETWEEN 1 AND installment_total)
) STRICT;
CREATE INDEX transactions_household_date_idx
  ON transactions (household_id, date DESC) WHERE deleted_at IS NULL;
CREATE INDEX transactions_household_category_date_idx
  ON transactions (household_id, category_id, date) WHERE deleted_at IS NULL;
CREATE INDEX transactions_card_statement_idx
  ON transactions (card_id, statement_month) WHERE card_id IS NOT NULL AND deleted_at IS NULL;
CREATE INDEX transactions_uncategorized_idx
  ON transactions (household_id, date) WHERE category_id IS NULL AND deleted_at IS NULL;
CREATE UNIQUE INDEX transactions_account_external_uq
  ON transactions (account_id, external_id) WHERE external_id IS NOT NULL AND account_id IS NOT NULL;
CREATE UNIQUE INDEX transactions_card_external_uq
  ON transactions (card_id, external_id) WHERE external_id IS NOT NULL AND card_id IS NOT NULL;
CREATE INDEX transactions_dedup_idx ON transactions (household_id, dedup_hash) WHERE dedup_hash IS NOT NULL;
CREATE INDEX transactions_series_idx ON transactions (series_id) WHERE series_id IS NOT NULL;
CREATE INDEX transactions_sync_idx ON transactions (household_id, updated_at);

CREATE TABLE tags (
  id           TEXT PRIMARY KEY,
  household_id TEXT NOT NULL REFERENCES households(id),
  name         TEXT NOT NULL COLLATE NOCASE,
  created_at   TEXT NOT NULL,
  updated_at   TEXT NOT NULL,
  deleted_at   TEXT
) STRICT;
CREATE UNIQUE INDEX tags_name_uq ON tags (household_id, name) WHERE deleted_at IS NULL;

CREATE TABLE transaction_tags (
  id             TEXT PRIMARY KEY,
  household_id   TEXT NOT NULL REFERENCES households(id),
  transaction_id TEXT NOT NULL REFERENCES transactions(id),
  tag_id         TEXT NOT NULL REFERENCES tags(id),
  created_at     TEXT NOT NULL,
  updated_at     TEXT NOT NULL,
  deleted_at     TEXT
) STRICT;
CREATE UNIQUE INDEX transaction_tags_uq ON transaction_tags (transaction_id, tag_id) WHERE deleted_at IS NULL;
CREATE INDEX transaction_tags_tag_idx ON transaction_tags (tag_id);

CREATE TABLE categorization_rules (
  id           TEXT PRIMARY KEY,
  household_id TEXT NOT NULL REFERENCES households(id),
  match_field  TEXT NOT NULL CHECK (match_field IN ('merchant', 'description')),
  match_type   TEXT NOT NULL DEFAULT 'exact' CHECK (match_type IN ('exact', 'contains', 'starts_with')),
  pattern      TEXT NOT NULL,                       -- normalizado: minúsculas, sem acento
  category_id  TEXT NOT NULL REFERENCES categories(id),
  priority     INTEGER NOT NULL DEFAULT 100,
  hits         INTEGER NOT NULL DEFAULT 0,
  created_at   TEXT NOT NULL,
  updated_at   TEXT NOT NULL,
  deleted_at   TEXT
) STRICT;
CREATE UNIQUE INDEX categorization_rules_uq
  ON categorization_rules (household_id, match_field, match_type, pattern) WHERE deleted_at IS NULL;

-- ---------------------------------------------------------------------
-- Plano (média e meta por categoria, versionado por mês)
-- ---------------------------------------------------------------------
CREATE TABLE budget_entries (
  id              TEXT PRIMARY KEY,
  household_id    TEXT NOT NULL REFERENCES households(id),
  category_id     TEXT NOT NULL REFERENCES categories(id),
  effective_month TEXT NOT NULL CHECK (effective_month GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]'),
  avg_cents       INTEGER NOT NULL DEFAULT 0 CHECK (avg_cents >= 0),
  goal_cents      INTEGER NOT NULL DEFAULT 0 CHECK (goal_cents >= 0),
  created_at      TEXT NOT NULL,
  updated_at      TEXT NOT NULL,
  deleted_at      TEXT
) STRICT;
CREATE UNIQUE INDEX budget_entries_uq
  ON budget_entries (household_id, category_id, effective_month) WHERE deleted_at IS NULL;

-- Versão 4 (ADR 0013, PLA-14): média e meta de cada subcategoria, versionadas por
-- mês como as da categoria. Quando a categoria tem valores por subcategoria, a
-- linha dela em budget_entries é a soma dessas (o app grava as duas juntas).
CREATE TABLE subcategory_budget_entries (
  id              TEXT PRIMARY KEY,
  household_id    TEXT NOT NULL REFERENCES households(id),
  subcategory_id  TEXT NOT NULL REFERENCES subcategories(id),
  effective_month TEXT NOT NULL CHECK (effective_month GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]'),
  avg_cents       INTEGER NOT NULL DEFAULT 0 CHECK (avg_cents >= 0),
  goal_cents      INTEGER NOT NULL DEFAULT 0 CHECK (goal_cents >= 0),
  created_at      TEXT NOT NULL,
  updated_at      TEXT NOT NULL,
  deleted_at      TEXT
) STRICT;
CREATE UNIQUE INDEX subcategory_budget_entries_uq
  ON subcategory_budget_entries (household_id, subcategory_id, effective_month) WHERE deleted_at IS NULL;

-- Versão 5 (INV-07): quanto da meta de investimento mensal (households.
-- monthly_invest_goal_cents) vai para cada objetivo da carteira. Uma linha por
-- objetivo; o app confere que a soma não passa da meta mensal ao gravar.
CREATE TABLE monthly_goal_shares (
  id           TEXT PRIMARY KEY,
  household_id TEXT NOT NULL REFERENCES households(id),
  goal         TEXT NOT NULL CHECK (goal IN ('reserva', 'curto', 'medio', 'longo', 'independencia')),
  amount_cents INTEGER NOT NULL DEFAULT 0 CHECK (amount_cents >= 0),
  created_at   TEXT NOT NULL,
  updated_at   TEXT NOT NULL,
  deleted_at   TEXT
) STRICT;
CREATE UNIQUE INDEX monthly_goal_shares_uq
  ON monthly_goal_shares (household_id, goal) WHERE deleted_at IS NULL;

-- ---------------------------------------------------------------------
-- Futuro: projetos e aposentadoria
-- ---------------------------------------------------------------------
CREATE TABLE projects (
  id              TEXT PRIMARY KEY,
  household_id    TEXT NOT NULL REFERENCES households(id),
  category_id     TEXT REFERENCES categories(id),   -- categoria da classificação "Projetos"
  name            TEXT NOT NULL,
  target_date     TEXT NOT NULL CHECK (target_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
  priority        TEXT NOT NULL DEFAULT 'essencial' CHECK (priority IN ('essencial', 'desejo', 'sonho')),
  target_cents    INTEGER NOT NULL DEFAULT 0 CHECK (target_cents >= 0),
  allocated_cents INTEGER NOT NULL DEFAULT 0 CHECK (allocated_cents >= 0),
  active          INTEGER NOT NULL DEFAULT 1 CHECK (active IN (0, 1)),
  created_at      TEXT NOT NULL,
  updated_at      TEXT NOT NULL,
  deleted_at      TEXT
) STRICT;
CREATE INDEX projects_household_idx ON projects (household_id, target_date);

CREATE TABLE retirement_plans (                   -- um por família
  id                         TEXT PRIMARY KEY,
  household_id               TEXT NOT NULL REFERENCES households(id),
  reference_person_id        TEXT REFERENCES people(id),
  retire_age                 INTEGER NOT NULL DEFAULT 65 CHECK (retire_age BETWEEN 30 AND 100),
  life_expectancy            INTEGER NOT NULL DEFAULT 95 CHECK (life_expectancy BETWEEN 50 AND 120),
  desired_income_cents       INTEGER NOT NULL DEFAULT 0 CHECK (desired_income_cents >= 0),
  other_income_cents         INTEGER NOT NULL DEFAULT 0 CHECK (other_income_cents >= 0),
  monthly_contribution_cents INTEGER NOT NULL DEFAULT 0 CHECK (monthly_contribution_cents >= 0),
  real_rate_bp               INTEGER NOT NULL DEFAULT 400 CHECK (real_rate_bp BETWEEN 0 AND 2000),
  created_at                 TEXT NOT NULL,
  updated_at                 TEXT NOT NULL,
  deleted_at                 TEXT,
  CHECK (life_expectancy > retire_age)
) STRICT;
CREATE UNIQUE INDEX retirement_plans_household_uq ON retirement_plans (household_id) WHERE deleted_at IS NULL;

-- ---------------------------------------------------------------------
-- Patrimônio e investimentos
-- ---------------------------------------------------------------------
CREATE TABLE investments (
  id                 TEXT PRIMARY KEY,
  household_id       TEXT NOT NULL REFERENCES households(id),
  account_id         TEXT NOT NULL REFERENCES accounts(id),  -- instituição custodiante
  product            TEXT NOT NULL,                 -- "Tesouro Selic 2031"
  asset_class        TEXT NOT NULL,                 -- CDB, Título público, Ações...
  category           TEXT NOT NULL,                 -- Renda fixa, Renda variável...
  liquidity          TEXT NOT NULL DEFAULT 'Diária',
  goal               TEXT NOT NULL DEFAULT 'livre'
                     CHECK (goal IN ('livre', 'reserva', 'curto', 'medio', 'longo', 'independencia')),
  balance_cents      INTEGER NOT NULL DEFAULT 0 CHECK (balance_cents >= 0),
  balance_updated_at TEXT NOT NULL,
  archived_at        TEXT,
  created_at         TEXT NOT NULL,
  updated_at         TEXT NOT NULL,
  deleted_at         TEXT
) STRICT;
CREATE INDEX investments_household_idx ON investments (household_id) WHERE archived_at IS NULL AND deleted_at IS NULL;

CREATE TABLE investment_balances (                -- histórico de saldos
  id            TEXT PRIMARY KEY,
  household_id  TEXT NOT NULL REFERENCES households(id),
  investment_id TEXT NOT NULL REFERENCES investments(id),
  date          TEXT NOT NULL CHECK (date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
  balance_cents INTEGER NOT NULL CHECK (balance_cents >= 0),
  created_at    TEXT NOT NULL,
  updated_at    TEXT NOT NULL,
  deleted_at    TEXT
) STRICT;
CREATE UNIQUE INDEX investment_balances_uq ON investment_balances (investment_id, date) WHERE deleted_at IS NULL;

CREATE TABLE assets (                             -- bens
  id              TEXT PRIMARY KEY,
  household_id    TEXT NOT NULL REFERENCES households(id),
  owner_person_id TEXT REFERENCES people(id),
  type            TEXT NOT NULL CHECK (type IN ('imovel', 'veiculo', 'outro')),
  name            TEXT NOT NULL,
  value_cents     INTEGER NOT NULL DEFAULT 0 CHECK (value_cents >= 0),
  created_at      TEXT NOT NULL,
  updated_at      TEXT NOT NULL,
  deleted_at      TEXT
) STRICT;

CREATE TABLE debts (                              -- financiamentos e dívidas
  id                     TEXT PRIMARY KEY,
  household_id           TEXT NOT NULL REFERENCES households(id),
  type                   TEXT NOT NULL CHECK (type IN ('financiamento', 'emprestimo')),
  name                   TEXT NOT NULL,
  institution            TEXT NOT NULL DEFAULT '',
  balance_cents          INTEGER NOT NULL DEFAULT 0 CHECK (balance_cents >= 0),
  installment_cents      INTEGER NOT NULL DEFAULT 0 CHECK (installment_cents >= 0),
  remaining_installments INTEGER CHECK (remaining_installments IS NULL OR remaining_installments >= 0),
  category_id            TEXT REFERENCES categories(id),  -- categoria das parcelas
  created_at             TEXT NOT NULL,
  updated_at             TEXT NOT NULL,
  deleted_at             TEXT,
  -- Versão 3 do esquema. No fim da tabela, onde o ALTER TABLE da migração a
  -- coloca, para o banco migrado ficar igual ao criado do zero.
  due_day                INTEGER CHECK (due_day IS NULL OR due_day BETWEEN 1 AND 31)  -- dia da parcela; entra na agenda
) STRICT;

-- Versão 3 do esquema. Fotografia do patrimônio: uma linha por mês, com o
-- total dos ativos e das dívidas na última gravação do mês (alimenta o gráfico
-- de evolução do patrimônio líquido).
CREATE TABLE net_worth_snapshots (
  id           TEXT PRIMARY KEY,
  household_id TEXT NOT NULL REFERENCES households(id),
  month        TEXT NOT NULL CHECK (month GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]'),
  assets_cents INTEGER NOT NULL CHECK (assets_cents >= 0),
  debts_cents  INTEGER NOT NULL CHECK (debts_cents >= 0),
  created_at   TEXT NOT NULL,
  updated_at   TEXT NOT NULL,
  deleted_at   TEXT
) STRICT;
CREATE UNIQUE INDEX net_worth_snapshots_uq ON net_worth_snapshots (household_id, month) WHERE deleted_at IS NULL;

-- ---------------------------------------------------------------------
-- Proteção
-- ---------------------------------------------------------------------
CREATE TABLE protection_needs (                   -- uma por titular
  id                      TEXT PRIMARY KEY,
  household_id            TEXT NOT NULL REFERENCES households(id),
  person_id               TEXT NOT NULL REFERENCES people(id),
  education_cents         INTEGER NOT NULL DEFAULT 0 CHECK (education_cents >= 0),
  lifestyle_monthly_cents INTEGER NOT NULL DEFAULT 0 CHECK (lifestyle_monthly_cents >= 0),
  lifestyle_years         INTEGER NOT NULL DEFAULT 0 CHECK (lifestyle_years BETWEEN 0 AND 60),
  succession_cents        INTEGER NOT NULL DEFAULT 0 CHECK (succession_cents >= 0),
  created_at              TEXT NOT NULL,
  updated_at              TEXT NOT NULL,
  deleted_at              TEXT
) STRICT;
CREATE UNIQUE INDEX protection_needs_person_uq ON protection_needs (person_id) WHERE deleted_at IS NULL;

CREATE TABLE insurance_policies (
  id             TEXT PRIMARY KEY,
  household_id   TEXT NOT NULL REFERENCES households(id),
  person_id      TEXT REFERENCES people(id),        -- segurado; nulo = a família toda
  insurer        TEXT NOT NULL,
  type           TEXT NOT NULL,                     -- vida, saude, auto, residencial, viagem, outro
  coverage_cents INTEGER NOT NULL DEFAULT 0 CHECK (coverage_cents >= 0),
  premium_cents  INTEGER NOT NULL DEFAULT 0 CHECK (premium_cents >= 0),
  renewal_date   TEXT CHECK (renewal_date IS NULL OR renewal_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
  notes          TEXT,
  created_at     TEXT NOT NULL,
  updated_at     TEXT NOT NULL,
  deleted_at     TEXT
) STRICT;

-- ---------------------------------------------------------------------
-- Histórico de alterações (local, não sincronizado)
-- ---------------------------------------------------------------------
CREATE TABLE audit_log (
  id           INTEGER PRIMARY KEY,
  household_id TEXT NOT NULL REFERENCES households(id),
  entity       TEXT NOT NULL,                       -- 'transaction', 'budget_entry'...
  entity_id    TEXT,
  "action"     TEXT NOT NULL CHECK ("action" IN ('create', 'update', 'delete', 'import', 'restore')),
  changes      TEXT,                                -- JSON {campo: [antes, depois]}
  created_at   TEXT NOT NULL
) STRICT;
CREATE INDEX audit_log_entity_idx ON audit_log (entity, entity_id);

-- ---------------------------------------------------------------------
-- Sincronização entre computadores (local, não sincronizado) · ADR 0009
-- ---------------------------------------------------------------------
-- Fila de saída: o que ESTE computador gravou e ainda não enviou.
-- Guarda só o ponteiro; o envio lê a linha atual (várias edições viram uma).
CREATE TABLE sync_outbox (
  seq        INTEGER PRIMARY KEY,
  entity     TEXT NOT NULL,                         -- nome da tabela: 'transactions'...
  entity_id  TEXT NOT NULL,
  updated_at TEXT NOT NULL                          -- para limpar só se a linha não mudou desde o envio
) STRICT;
CREATE UNIQUE INDEX sync_outbox_entity_uq ON sync_outbox (entity, entity_id);

-- Outros computadores da família e o último lote aplicado de cada um.
-- O id deste computador, a pasta e a chave de sincronização ficam em settings ('sync').
CREATE TABLE sync_peers (
  device_id    TEXT PRIMARY KEY,
  name         TEXT NOT NULL,
  last_seq     INTEGER NOT NULL DEFAULT 0 CHECK (last_seq >= 0),
  last_seen_at TEXT,
  removed_at   TEXT
) STRICT;
