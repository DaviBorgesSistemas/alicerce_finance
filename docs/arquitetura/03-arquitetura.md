# 3. Arquitetura da solução

## 3.1 Contexto (v1)
```mermaid
flowchart LR
    U[Família] -->|teclado e mouse| APP[Alicerce<br/>app Flutter Windows]
    APP -->|lê e grava| DB[(alicerce.db<br/>SQLite + SQLCipher)]
    EXT[Extratos CSV/OFX<br/>do banco] -->|importar| APP
    APP -->|exportar / importar| BK[Backup JSON<br/>e CSV]
```
Tudo roda no computador da família. Nada sai dele sem uma ação explícita (exportar backup ou CSV).

## 3.2 Pacotes
Workspace Dart com três pacotes ([ADR 0004](../adr/0004-monolito-modular-em-pacotes.md)). As setas indicam dependência; o `alicerce_core` não depende de ninguém.

```mermaid
flowchart TB
    APP[alicerce_app<br/>Flutter: telas, tema, rotas, estado]
    DATA[alicerce_data<br/>drift + SQLCipher, repositórios,<br/>importação CSV/OFX, backup JSON]
    CORE[alicerce_core<br/>Dart puro: entidades, Money,<br/>regras de cálculo, interfaces, casos de uso]
    APP --> CORE
    APP --> DATA
    DATA --> CORE
```

| Pacote | Pode usar | Não pode usar |
|---|---|---|
| `alicerce_core` | Só Dart (`dart:core`, `collection`, `meta`) | Flutter, drift, `dart:io` |
| `alicerce_data` | `alicerce_core`, drift, `dart:io` | Flutter (widgets) |
| `alicerce_app` | Todos | Acesso direto às tabelas: sempre pelos repositórios |

## 3.3 Estrutura do repositório
```
finance/
├─ pubspec.yaml                  # raiz do workspace (workspace: [...])
├─ analysis_options.yaml
├─ packages/
│  ├─ alicerce_core/
│  │  ├─ lib/src/
│  │  │  ├─ shared/              # Money, Month, Uuid, Result, erros de domínio
│  │  │  ├─ familia/             # Household, Person
│  │  │  ├─ categorias/          # CategoryGroup, Category, Subcategory, regras de categorização
│  │  │  ├─ contas/              # Account, Card, cálculo do mês da fatura
│  │  │  ├─ lancamentos/         # Transaction, parcelas, recorrências, transferências
│  │  │  ├─ plano/               # BudgetEntry, médias, metas, reserva de emergência
│  │  │  ├─ futuro/              # Project, simulador de aposentadoria
│  │  │  ├─ patrimonio/          # Asset, Debt, patrimônio líquido
│  │  │  ├─ investimentos/       # Investment, objetivos, alocação
│  │  │  ├─ protecao/            # necessidade de cobertura, apólices
│  │  │  ├─ saude/               # nota de saúde financeira e alertas
│  │  │  └─ relatorios/          # fluxo de caixa, tendências
│  │  └─ test/                   # testes das regras, com exemplos numéricos
│  └─ alicerce_data/
│     ├─ lib/src/
│     │  ├─ db/                  # AppDatabase (drift), tabelas, migrações, abertura com senha
│     │  ├─ repositories/        # implementações das interfaces do core
│     │  ├─ importacao/          # leitores CSV e OFX, deduplicação, perfis por banco
│     │  ├─ backup/              # exportar e importar JSON (formatVersion)
│     │  └─ seed/                # categorias-padrao.json
│     └─ test/
├─ apps/
│  └─ alicerce_app/
│     ├─ lib/
│     │  ├─ main.dart
│     │  ├─ app/                 # tema, rotas, shell (menu lateral, barra superior)
│     │  ├─ ui/                  # componentes: cartão, KPI, modal lateral, seletor de categoria, campo de dinheiro, medidor, rosca
│     │  └─ features/            # uma pasta por tela: inicio, lancamentos, plano, futuro, patrimonio,
│     │                          # investimentos, protecao, contas, agenda, relatorios, categorias, senha, backup
│     ├─ assets/fonts/
│     ├─ windows/                # projeto nativo gerado pelo Flutter
│     └─ test/
├─ docs/                         # esta documentação
└─ prototipo/                    # referência visual (HTML)
```

## 3.4 Fluxo de uma operação
Exemplo: salvar um lançamento.

```mermaid
sequenceDiagram
    participant T as Tela (alicerce_app)
    participant C as Caso de uso (core)
    participant R as Repositório (data)
    participant D as SQLite
    T->>C: salvarLancamento(dados)
    C->>C: valida (valor ≠ 0, um meio de pagamento, mês da fatura)
    C->>R: save(transaction)
    R->>D: INSERT/UPDATE em transação (id UUID v7, updated_at)
    D-->>R: ok
    R-->>T: stream do mês emite a lista nova
```
As telas observam **streams** do drift: quando um dado muda, todas as telas que dependem dele se atualizam sozinhas (como o `S.onChange` do protótipo).

## 3.5 Regras de cálculo
Ficam em `alicerce_core`, cobertas por testes com exemplos numéricos. Antes de implementar, cada uma ganha uma especificação com entradas e resultado esperado, a partir do `prototipo/alicerce/js/store.js`:

| Regra | Onde aparece |
|---|---|
| Nota de saúde financeira (4 pilares e nota geral) | Início |
| Mês da fatura de uma compra no cartão (fechamento, meses curtos) | Lançamentos, Contas |
| Média por categoria nos últimos meses | Plano |
| Reserva de emergência | Plano, Investimentos |
| Simulação de aposentadoria (aporte necessário, curva de patrimônio) | Futuro |
| Aporte mensal por projeto ("falta / mês") | Futuro |
| Necessidade de cobertura de seguro | Proteção |
| Previstos (recorrências ainda não lançadas no mês) | Lançamentos, Agenda |

## 3.6 Evolução: servidor e outros aparelhos
```mermaid
flowchart LR
    W[App Windows] <-->|sincroniza| S[Serverpod]
    M[App celular] <-->|sincroniza| S
    B[App web] <-->|sincroniza| S
    S --> P[(PostgreSQL)]
    S -. usa .-> CORE[alicerce_core]
```
- Cada aparelho mantém seu SQLite local e continua funcionando sem internet.
- Como os IDs nascem no aparelho e toda linha tem `updated_at` e `deleted_at`, a sincronização envia e recebe só o que mudou desde a última vez ([ADR 0006](../adr/0006-esquema-pronto-para-sincronizacao.md)).
- O servidor reaproveita `alicerce_core` para validar e calcular.
- Protocolo, autenticação e hospedagem são decididos no início dessa fase.
