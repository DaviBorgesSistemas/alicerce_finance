-- =====================================================================
-- Alicerce · esquema de referência · PostgreSQL 16
-- ---------------------------------------------------------------------
-- Convenções
--   * Dinheiro: BIGINT em centavos (sufixo _cents). Lançamentos têm
--     sinal: negativo = saída, positivo = entrada (ADR 0003).
--   * Datas de negócio: DATE. Meses: DATE no dia 1 (ex.: 2026-12-01).
--   * Auditoria: TIMESTAMPTZ.
--   * Multifamília: toda tabela de dados tem household_id (ADR 0008).
--     FKs compostas (household_id, id) impedem ligar registros de
--     famílias diferentes; o RLS (fim do arquivo) é a segunda barreira.
--   * Exclusão lógica: deleted_at / archived_at onde faz sentido.
-- Em produção este arquivo vira migrações do Prisma; aqui ele serve
-- de fonte da verdade para a revisão do modelo.
-- =====================================================================

CREATE EXTENSION IF NOT EXISTS citext;

-- ---------------------------------------------------------------------
-- Tipos enumerados
-- ---------------------------------------------------------------------
CREATE TYPE group_kind        AS ENUM ('income', 'expense', 'neutral', 'invest');
CREATE TYPE member_role       AS ENUM ('owner', 'admin', 'member', 'viewer');
CREATE TYPE person_kind       AS ENUM ('titular', 'dependente');
CREATE TYPE account_type      AS ENUM ('corrente', 'poupanca', 'investimento', 'carteira', 'outra');
CREATE TYPE project_priority  AS ENUM ('essencial', 'desejo', 'sonho');
CREATE TYPE investment_goal   AS ENUM ('livre', 'reserva', 'curto', 'medio', 'longo', 'independencia');
CREATE TYPE asset_type        AS ENUM ('imovel', 'veiculo', 'outro');
CREATE TYPE debt_type         AS ENUM ('financiamento', 'emprestimo');
CREATE TYPE import_source     AS ENUM ('csv', 'ofx', 'open_finance', 'manual');
CREATE TYPE import_status     AS ENUM ('pendente', 'processando', 'concluido', 'erro');
CREATE TYPE rule_match_field  AS ENUM ('merchant', 'description');
CREATE TYPE rule_match_type   AS ENUM ('exact', 'contains', 'starts_with');

-- ---------------------------------------------------------------------
-- Função utilitária: updated_at automático
-- ---------------------------------------------------------------------
CREATE FUNCTION set_updated_at() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END $$;

-- =====================================================================
-- IDENTIDADE (global, fora do escopo de família)
-- =====================================================================
CREATE TABLE users (
  id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email             citext NOT NULL UNIQUE,
  name              text   NOT NULL,
  password_hash     text   NOT NULL,                 -- Argon2id
  email_verified_at timestamptz,
  failed_logins     smallint NOT NULL DEFAULT 0,
  locked_until      timestamptz,
  created_at        timestamptz NOT NULL DEFAULT now(),
  updated_at        timestamptz NOT NULL DEFAULT now(),
  deleted_at        timestamptz
);

CREATE TABLE households (
  id                        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name                      text NOT NULL,             -- "Ana, Davi e Elisa"
  timezone                  text NOT NULL DEFAULT 'America/Sao_Paulo',
  emergency_months          smallint NOT NULL DEFAULT 6 CHECK (emergency_months BETWEEN 1 AND 36),
  monthly_invest_goal_cents bigint   NOT NULL DEFAULT 0 CHECK (monthly_invest_goal_cents >= 0),
  plan                      text NOT NULL DEFAULT 'familia',  -- reservado para planos pagos
  created_at                timestamptz NOT NULL DEFAULT now(),
  updated_at                timestamptz NOT NULL DEFAULT now(),
  deleted_at                timestamptz
);

CREATE TABLE household_members (
  household_id uuid NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  user_id      uuid NOT NULL REFERENCES users(id)      ON DELETE CASCADE,
  role         member_role NOT NULL DEFAULT 'member',
  joined_at    timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (household_id, user_id)
);
CREATE INDEX household_members_user_idx ON household_members (user_id);

-- Sessão opaca: o cookie guarda um token aleatório; aqui só o SHA-256 dele.
CREATE TABLE sessions (
  id_hash      bytea PRIMARY KEY,
  user_id      uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  household_id uuid REFERENCES households(id) ON DELETE SET NULL,  -- família ativa
  created_at   timestamptz NOT NULL DEFAULT now(),
  last_seen_at timestamptz NOT NULL DEFAULT now(),
  expires_at   timestamptz NOT NULL,
  ip           inet,
  user_agent   text
);
CREATE INDEX sessions_user_idx ON sessions (user_id);
CREATE INDEX sessions_expires_idx ON sessions (expires_at);

CREATE TABLE password_resets (
  token_hash bytea PRIMARY KEY,
  user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  expires_at timestamptz NOT NULL,
  used_at    timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE invitations (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id uuid NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  email        citext NOT NULL,
  role         member_role NOT NULL DEFAULT 'member',
  token_hash   bytea NOT NULL UNIQUE,
  invited_by   uuid REFERENCES users(id) ON DELETE SET NULL,
  expires_at   timestamptz NOT NULL,
  accepted_at  timestamptz,
  created_at   timestamptz NOT NULL DEFAULT now()
);

-- =====================================================================
-- FAMÍLIA
-- =====================================================================
-- Pessoas: titulares (podem ter login) e dependentes (sem login).
CREATE TABLE people (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id uuid NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  user_id      uuid REFERENCES users(id) ON DELETE SET NULL,
  name         text NOT NULL,
  kind         person_kind NOT NULL DEFAULT 'titular',
  birth_date   date,
  created_at   timestamptz NOT NULL DEFAULT now(),
  updated_at   timestamptz NOT NULL DEFAULT now(),
  UNIQUE (household_id, id)
);

-- =====================================================================
-- CATEGORIAS
-- =====================================================================
CREATE TABLE category_groups (           -- "classificações"
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id uuid NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  code         text NOT NULL,            -- 'obrig', 'naoobrig', 'neutra'...
  name         text NOT NULL,
  kind         group_kind NOT NULL,
  color        text NOT NULL DEFAULT '#8b918e',
  sort_order   smallint NOT NULL DEFAULT 0,
  UNIQUE (household_id, code),
  UNIQUE (household_id, id)
);

CREATE TABLE categories (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id uuid NOT NULL,
  group_id     uuid NOT NULL,
  code         text,                     -- código estável das categorias padrão
  name         text NOT NULL,
  description  text NOT NULL DEFAULT '',
  icon         text NOT NULL DEFAULT 'box',
  sort_order   smallint NOT NULL DEFAULT 0,
  archived_at  timestamptz,
  created_at   timestamptz NOT NULL DEFAULT now(),
  updated_at   timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (household_id, group_id) REFERENCES category_groups (household_id, id) ON DELETE CASCADE,
  UNIQUE (household_id, id),
  UNIQUE (household_id, group_id, name)
);

CREATE TABLE subcategories (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id uuid NOT NULL,
  category_id  uuid NOT NULL,
  name         text NOT NULL,
  archived_at  timestamptz,
  FOREIGN KEY (household_id, category_id) REFERENCES categories (household_id, id) ON DELETE CASCADE,
  UNIQUE (household_id, id),
  UNIQUE (category_id, name)
);

-- =====================================================================
-- CONTAS E CARTÕES
-- =====================================================================
CREATE TABLE accounts (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id       uuid NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  owner_person_id    uuid,
  institution        text NOT NULL,      -- "Nubank"
  name               text,               -- apelido opcional
  type               account_type NOT NULL DEFAULT 'corrente',
  color              text NOT NULL DEFAULT '#0e6b5c',
  initials           varchar(3),
  balance_cents      bigint NOT NULL DEFAULT 0,   -- saldo informado/conciliado
  balance_updated_at timestamptz,
  archived_at        timestamptz,
  created_at         timestamptz NOT NULL DEFAULT now(),
  updated_at         timestamptz NOT NULL DEFAULT now(),
  deleted_at         timestamptz,
  FOREIGN KEY (household_id, owner_person_id) REFERENCES people (household_id, id) ON DELETE SET NULL (owner_person_id),
  UNIQUE (household_id, id)
);

CREATE TABLE cards (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id       uuid NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  owner_person_id    uuid,
  payment_account_id uuid,               -- conta que paga a fatura
  name               text NOT NULL,      -- "Nubank Platinum"
  last4              char(4) NOT NULL CHECK (last4 ~ '^[0-9]{4}$'),
  limit_cents        bigint NOT NULL DEFAULT 0 CHECK (limit_cents >= 0),
  closing_day        smallint NOT NULL CHECK (closing_day BETWEEN 1 AND 31),
  due_day            smallint NOT NULL CHECK (due_day BETWEEN 1 AND 31),
  color              text NOT NULL DEFAULT '#3a3a3a',
  archived_at        timestamptz,
  created_at         timestamptz NOT NULL DEFAULT now(),
  updated_at         timestamptz NOT NULL DEFAULT now(),
  deleted_at         timestamptz,
  FOREIGN KEY (household_id, owner_person_id)    REFERENCES people   (household_id, id) ON DELETE SET NULL (owner_person_id),
  FOREIGN KEY (household_id, payment_account_id) REFERENCES accounts (household_id, id) ON DELETE SET NULL (payment_account_id),
  UNIQUE (household_id, id)
);

-- =====================================================================
-- LANÇAMENTOS
-- =====================================================================
CREATE TABLE import_batches (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id uuid NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  account_id   uuid,
  card_id      uuid,
  source       import_source NOT NULL,
  file_name    text,
  file_sha256  bytea,                    -- evita reimportar o mesmo arquivo
  status       import_status NOT NULL DEFAULT 'pendente',
  total_rows   integer NOT NULL DEFAULT 0,
  inserted     integer NOT NULL DEFAULT 0,
  duplicates   integer NOT NULL DEFAULT 0,
  error        text,
  created_by   uuid REFERENCES users(id) ON DELETE SET NULL,
  created_at   timestamptz NOT NULL DEFAULT now(),
  finished_at  timestamptz,
  FOREIGN KEY (household_id, account_id) REFERENCES accounts (household_id, id),
  FOREIGN KEY (household_id, card_id)    REFERENCES cards    (household_id, id),
  CHECK (num_nonnulls(account_id, card_id) = 1),
  UNIQUE (household_id, id)
);

-- Regras de recorrência (ex.: condomínio todo dia 10)
CREATE TABLE recurring_rules (
  id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id         uuid NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  description          text NOT NULL,
  merchant             text NOT NULL DEFAULT '',
  amount_cents         bigint NOT NULL CHECK (amount_cents <> 0),
  category_id          uuid,
  account_id           uuid,
  card_id              uuid,
  day_of_month         smallint NOT NULL CHECK (day_of_month BETWEEN 1 AND 31),
  start_month          date NOT NULL CHECK (extract(day FROM start_month) = 1),
  end_month            date CHECK (end_month IS NULL OR extract(day FROM end_month) = 1),
  last_generated_month date,
  active               boolean NOT NULL DEFAULT true,
  created_at           timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (household_id, category_id) REFERENCES categories (household_id, id) ON DELETE SET NULL (category_id),
  FOREIGN KEY (household_id, account_id)  REFERENCES accounts   (household_id, id),
  FOREIGN KEY (household_id, card_id)     REFERENCES cards      (household_id, id),
  CHECK (num_nonnulls(account_id, card_id) = 1),
  UNIQUE (household_id, id)
);

CREATE TABLE transactions (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id       uuid NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  date               date NOT NULL,
  amount_cents       bigint NOT NULL CHECK (amount_cents <> 0),
  category_id        uuid,               -- NULL = sem categoria
  subcategory_id     uuid,
  merchant           text NOT NULL DEFAULT '',
  description        text NOT NULL DEFAULT '',
  notes              text,
  -- Meio de pagamento: exatamente um dos dois
  account_id         uuid,
  card_id            uuid,
  statement_month    date,               -- mês da fatura (só cartão)
  -- Parcelas: lançamentos da mesma compra compartilham series_id
  series_id          uuid,
  installment_number smallint,
  installment_total  smallint,
  recurring_rule_id  uuid,
  -- Importação e deduplicação
  import_batch_id    uuid,
  external_id        text,               -- FITID do OFX ou id do agregador
  dedup_hash         bytea,              -- sha256(data|valor|descrição normalizada)
  created_by         uuid REFERENCES users(id) ON DELETE SET NULL,
  created_at         timestamptz NOT NULL DEFAULT now(),
  updated_at         timestamptz NOT NULL DEFAULT now(),
  deleted_at         timestamptz,
  FOREIGN KEY (household_id, category_id)       REFERENCES categories      (household_id, id) ON DELETE SET NULL (category_id),
  FOREIGN KEY (household_id, subcategory_id)    REFERENCES subcategories   (household_id, id) ON DELETE SET NULL (subcategory_id),
  FOREIGN KEY (household_id, account_id)        REFERENCES accounts        (household_id, id),
  FOREIGN KEY (household_id, card_id)           REFERENCES cards           (household_id, id),
  FOREIGN KEY (household_id, recurring_rule_id) REFERENCES recurring_rules (household_id, id) ON DELETE SET NULL (recurring_rule_id),
  FOREIGN KEY (household_id, import_batch_id)   REFERENCES import_batches  (household_id, id) ON DELETE SET NULL (import_batch_id),
  CHECK (num_nonnulls(account_id, card_id) = 1),
  CHECK (card_id IS NOT NULL OR statement_month IS NULL),
  CHECK (statement_month IS NULL OR extract(day FROM statement_month) = 1),
  CHECK ((installment_number IS NULL) = (installment_total IS NULL)),
  CHECK (installment_number IS NULL OR installment_number BETWEEN 1 AND installment_total)
);

-- Extrato do mês (tela de Lançamentos)
CREATE INDEX transactions_household_date_idx
  ON transactions (household_id, date DESC) WHERE deleted_at IS NULL;
-- Plano: gasto por categoria no período
CREATE INDEX transactions_household_category_date_idx
  ON transactions (household_id, category_id, date) WHERE deleted_at IS NULL;
-- Fatura do cartão
CREATE INDEX transactions_card_statement_idx
  ON transactions (card_id, statement_month) WHERE card_id IS NOT NULL AND deleted_at IS NULL;
-- Pendentes de categorização
CREATE INDEX transactions_uncategorized_idx
  ON transactions (household_id, date) WHERE category_id IS NULL AND deleted_at IS NULL;
-- Deduplicação na importação
CREATE UNIQUE INDEX transactions_account_external_uq
  ON transactions (account_id, external_id) WHERE external_id IS NOT NULL AND account_id IS NOT NULL;
CREATE UNIQUE INDEX transactions_card_external_uq
  ON transactions (card_id, external_id) WHERE external_id IS NOT NULL AND card_id IS NOT NULL;
CREATE INDEX transactions_dedup_idx ON transactions (household_id, dedup_hash) WHERE dedup_hash IS NOT NULL;
CREATE INDEX transactions_series_idx ON transactions (series_id) WHERE series_id IS NOT NULL;

CREATE TABLE tags (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id uuid NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  name         citext NOT NULL,
  UNIQUE (household_id, name),
  UNIQUE (household_id, id)
);

CREATE TABLE transaction_tags (
  transaction_id uuid NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
  tag_id         uuid NOT NULL REFERENCES tags(id)         ON DELETE CASCADE,
  PRIMARY KEY (transaction_id, tag_id)
);
CREATE INDEX transaction_tags_tag_idx ON transaction_tags (tag_id);

-- Regras aprendidas: "iFood" → Restaurantes
CREATE TABLE categorization_rules (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id uuid NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  match_field  rule_match_field NOT NULL,
  match_type   rule_match_type  NOT NULL DEFAULT 'exact',
  pattern      text NOT NULL,            -- já normalizado (minúsculas, sem acento)
  category_id  uuid NOT NULL,
  priority     smallint NOT NULL DEFAULT 100,
  hits         integer NOT NULL DEFAULT 0,
  created_at   timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (household_id, category_id) REFERENCES categories (household_id, id) ON DELETE CASCADE,
  UNIQUE (household_id, match_field, match_type, pattern)
);

-- =====================================================================
-- PLANO (média e meta por categoria, válidas a partir de um mês)
-- O valor vigente em um mês M é a linha com o maior effective_month <= M.
-- =====================================================================
CREATE TABLE budget_entries (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id    uuid NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  category_id     uuid NOT NULL,
  effective_month date NOT NULL CHECK (extract(day FROM effective_month) = 1),
  avg_cents       bigint NOT NULL DEFAULT 0 CHECK (avg_cents >= 0),
  goal_cents      bigint NOT NULL DEFAULT 0 CHECK (goal_cents >= 0),
  updated_at      timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (household_id, category_id) REFERENCES categories (household_id, id) ON DELETE CASCADE,
  UNIQUE (household_id, category_id, effective_month)
);

-- =====================================================================
-- FUTURO
-- =====================================================================
CREATE TABLE projects (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id    uuid NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  category_id     uuid,                  -- categoria da classificação "Projetos"
  name            text NOT NULL,
  target_date     date NOT NULL,
  priority        project_priority NOT NULL DEFAULT 'essencial',
  target_cents    bigint NOT NULL DEFAULT 0 CHECK (target_cents >= 0),
  allocated_cents bigint NOT NULL DEFAULT 0 CHECK (allocated_cents >= 0),
  active          boolean NOT NULL DEFAULT true,
  created_at      timestamptz NOT NULL DEFAULT now(),
  updated_at      timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (household_id, category_id) REFERENCES categories (household_id, id) ON DELETE SET NULL (category_id)
);
CREATE INDEX projects_household_idx ON projects (household_id, target_date);

-- Um plano de aposentadoria por família (idade atual vem de people.birth_date)
CREATE TABLE retirement_plans (
  household_id               uuid PRIMARY KEY REFERENCES households(id) ON DELETE CASCADE,
  reference_person_id        uuid,
  retire_age                 smallint NOT NULL DEFAULT 65 CHECK (retire_age BETWEEN 30 AND 100),
  life_expectancy            smallint NOT NULL DEFAULT 95 CHECK (life_expectancy BETWEEN 50 AND 120),
  desired_income_cents       bigint NOT NULL DEFAULT 0 CHECK (desired_income_cents >= 0),
  other_income_cents         bigint NOT NULL DEFAULT 0 CHECK (other_income_cents >= 0),
  monthly_contribution_cents bigint NOT NULL DEFAULT 0 CHECK (monthly_contribution_cents >= 0),
  real_rate_bp               integer NOT NULL DEFAULT 400 CHECK (real_rate_bp BETWEEN 0 AND 2000), -- 400 = 4,00% a.a.
  updated_at                 timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (household_id, reference_person_id) REFERENCES people (household_id, id) ON DELETE SET NULL (reference_person_id),
  CHECK (life_expectancy > retire_age)
);

-- =====================================================================
-- INVESTIMENTOS E PATRIMÔNIO
-- =====================================================================
CREATE TABLE investments (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id       uuid NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  account_id         uuid NOT NULL,      -- instituição custodiante
  product            text NOT NULL,      -- "Tesouro Selic 2031"
  asset_class        text NOT NULL,      -- CDB, Título público, Ações...
  category           text NOT NULL,      -- Renda fixa, Renda variável...
  liquidity          text NOT NULL DEFAULT 'Diária',
  goal               investment_goal NOT NULL DEFAULT 'livre',
  balance_cents      bigint NOT NULL DEFAULT 0 CHECK (balance_cents >= 0),
  balance_updated_at timestamptz NOT NULL DEFAULT now(),
  archived_at        timestamptz,
  created_at         timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (household_id, account_id) REFERENCES accounts (household_id, id),
  UNIQUE (household_id, id)
);
CREATE INDEX investments_household_idx ON investments (household_id) WHERE archived_at IS NULL;

-- Histórico de saldos (gráfico de evolução)
CREATE TABLE investment_balances (
  investment_id uuid NOT NULL REFERENCES investments(id) ON DELETE CASCADE,
  date          date NOT NULL,
  balance_cents bigint NOT NULL CHECK (balance_cents >= 0),
  PRIMARY KEY (investment_id, date)
);

CREATE TABLE assets (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id    uuid NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  owner_person_id uuid,
  type            asset_type NOT NULL,
  name            text NOT NULL,
  value_cents     bigint NOT NULL DEFAULT 0 CHECK (value_cents >= 0),
  updated_at      timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (household_id, owner_person_id) REFERENCES people (household_id, id) ON DELETE SET NULL (owner_person_id)
);

CREATE TABLE debts (
  id                     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id           uuid NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  type                   debt_type NOT NULL,
  name                   text NOT NULL,
  institution            text NOT NULL DEFAULT '',
  balance_cents          bigint NOT NULL DEFAULT 0 CHECK (balance_cents >= 0),
  installment_cents      bigint NOT NULL DEFAULT 0 CHECK (installment_cents >= 0),
  remaining_installments smallint CHECK (remaining_installments >= 0),
  category_id            uuid,           -- categoria usada nas parcelas (ex.: Financiamento veículo)
  updated_at             timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (household_id, category_id) REFERENCES categories (household_id, id) ON DELETE SET NULL (category_id)
);

-- =====================================================================
-- PROTEÇÃO
-- =====================================================================
CREATE TABLE protection_needs (
  person_id               uuid PRIMARY KEY,
  household_id            uuid NOT NULL,
  education_cents         bigint   NOT NULL DEFAULT 0 CHECK (education_cents >= 0),
  lifestyle_monthly_cents bigint   NOT NULL DEFAULT 0 CHECK (lifestyle_monthly_cents >= 0),
  lifestyle_years         smallint NOT NULL DEFAULT 0 CHECK (lifestyle_years BETWEEN 0 AND 60),
  succession_cents        bigint   NOT NULL DEFAULT 0 CHECK (succession_cents >= 0),
  updated_at              timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (household_id, person_id) REFERENCES people (household_id, id) ON DELETE CASCADE
);

CREATE TABLE insurance_policies (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  household_id  uuid NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  person_id     uuid,
  insurer       text NOT NULL,
  type          text NOT NULL,           -- Vida, Saúde, Auto, Residencial...
  coverage_cents bigint NOT NULL DEFAULT 0 CHECK (coverage_cents >= 0),
  premium_cents  bigint NOT NULL DEFAULT 0 CHECK (premium_cents >= 0),
  renewal_date  date,
  notes         text,
  created_at    timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (household_id, person_id) REFERENCES people (household_id, id) ON DELETE SET NULL (person_id)
);

-- =====================================================================
-- AUDITORIA
-- =====================================================================
CREATE TABLE audit_log (
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  household_id uuid NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  user_id      uuid REFERENCES users(id) ON DELETE SET NULL,
  entity       text NOT NULL,            -- 'transaction', 'budget_entry'...
  entity_id    uuid,
  action       text NOT NULL,            -- 'create' | 'update' | 'delete' | 'import'
  changes      jsonb,                    -- {campo: [antes, depois]}
  created_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX audit_log_household_idx ON audit_log (household_id, created_at DESC);

-- ---------------------------------------------------------------------
-- Triggers de updated_at
-- ---------------------------------------------------------------------
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['users','households','people','categories','accounts','cards',
                           'transactions','budget_entries','projects','retirement_plans',
                           'assets','debts','protection_needs']
  LOOP
    EXECUTE format('CREATE TRIGGER %I_updated_at BEFORE UPDATE ON %I FOR EACH ROW EXECUTE FUNCTION set_updated_at()', t, t);
  END LOOP;
END $$;

-- =====================================================================
-- ISOLAMENTO POR FAMÍLIA (Row Level Security) · segunda barreira
-- ---------------------------------------------------------------------
-- A API conecta com o papel alicerce_app (que NÃO é dono das tabelas) e,
-- no início de cada transação, executa:
--     SELECT set_config('app.household_id', '<uuid>', true);
-- Mesmo que uma consulta esqueça o filtro WHERE household_id = ...,
-- o Postgres só devolve as linhas da família da sessão.
-- Migrações rodam com o papel dono (alicerce_owner), que ignora o RLS.
-- =====================================================================
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'alicerce_app') THEN
    CREATE ROLE alicerce_app NOLOGIN;
  END IF;
END $$;

GRANT USAGE ON SCHEMA public TO alicerce_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO alicerce_app;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO alicerce_app;

CREATE FUNCTION current_household() RETURNS uuid LANGUAGE sql STABLE AS $$
  SELECT nullif(current_setting('app.household_id', true), '')::uuid
$$;

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['people','category_groups','categories','subcategories','accounts','cards',
                           'import_batches','recurring_rules','transactions','tags','categorization_rules',
                           'budget_entries','projects','retirement_plans','investments','assets','debts',
                           'protection_needs','insurance_policies','audit_log','invitations']
  LOOP
    EXECUTE format('ALTER TABLE %I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY %I_household_isolation ON %I TO alicerce_app
                    USING (household_id = current_household())
                    WITH CHECK (household_id = current_household())', t, t);
  END LOOP;
END $$;

-- Tabelas filhas sem household_id: isoladas via tabela pai
ALTER TABLE transaction_tags ENABLE ROW LEVEL SECURITY;
CREATE POLICY transaction_tags_isolation ON transaction_tags TO alicerce_app
  USING (EXISTS (SELECT 1 FROM transactions t WHERE t.id = transaction_id AND t.household_id = current_household()));

ALTER TABLE investment_balances ENABLE ROW LEVEL SECURITY;
CREATE POLICY investment_balances_isolation ON investment_balances TO alicerce_app
  USING (EXISTS (SELECT 1 FROM investments i WHERE i.id = investment_id AND i.household_id = current_household()));

-- users, households, household_members, sessions e password_resets não
-- têm RLS: são acessadas pelo módulo de identidade antes de existir uma
-- família ativa, sempre filtradas pelo user_id da sessão.
