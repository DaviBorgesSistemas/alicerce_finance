# Mapa do código · o que foi feito e o que é cada coisa

Guia para quem abre o projeto depois de um tempo e quer saber **onde está cada coisa e por quê**. Ele foi escrito em 14/12/2026 (Fases 0 e 1 e o primeiro item da Fase 2 do [roadmap](../arquitetura/07-roadmap.md)). Para decisões e motivos, veja os [ADRs](../README.md#registros-de-decisão-adrs); para o esquema do banco, o [banco de dados](../arquitetura/04-banco-de-dados.md).

## 1. A ideia em um parágrafo
O Alicerce é um app Flutter para Windows que guarda as finanças da família num **arquivo SQLite criptografado** no próprio computador (`%APPDATA%\Alicerce\alicerce.db`), aberto com uma senha. Não há servidor nem internet. O código se divide em **três pacotes**, e cada um só conhece o de baixo:

```
apps/alicerce_app      telas, tema, navegação        (Flutter)
        │  usa só interfaces de repositório
        ▼
packages/alicerce_data banco, repositórios, importadores   (drift + SQLCipher)
        │  implementa as interfaces do core
        ▼
packages/alicerce_core regras de negócio e tipos       (Dart puro, sem I/O)
```

**Por que assim:** as regras (fatura do cartão, parcelas, deduplicação) ficam num lugar testável sem banco nem tela, e poderão ser reaproveitadas no servidor da Fase 7 ([ADR 0004](../adr/0004-monolito-modular-em-pacotes.md)).

## 2. Ideias que atravessam o código
| Ideia | O que significa | Onde se vê |
|---|---|---|
| **Dinheiro em centavos** | Todo valor é `int` em centavos, no tipo `Money`; nunca `double` ([ADR 0003](../adr/0003-dinheiro-em-centavos.md)) | `core/shared/money.dart`, formatação em `app/ui/format/formatters.dart` |
| **Mês de competência** | `Month` representa `AAAA-MM`; a compra no cartão cai no mês da **fatura**, não no da compra | `core/shared/month.dart`, `core/contas/statement_cycle.dart` |
| **IDs UUID v7** | Gerados no app, ordenáveis por tempo, prontos para sincronizar | `core/shared/ids.dart` |
| **Exclusão lógica** | Nada é apagado de verdade: `deleted_at` marca. Por isso existe "Desfazer" | `data/repositories/household_rows.dart` |
| **Toda gravação passa por um ponto só** | Numa transação: grava a linha, atualiza `updated_at` pelo relógio lógico e registra na `sync_outbox` ([ADR 0009](../adr/0009-sincronizacao-por-pasta-compartilhada.md)) | `data/sync/synced_writer.dart`, `core/sync/sync_clock.dart` |
| **Tudo por família** | `household_id` em toda consulta, mesmo com uma família só ([ADR 0007](../adr/0007-multifamilia-no-modelo.md)) | `data/repositories/household_rows.dart` |
| **Interface no core, implementação no data** | O core define `TransactionRepository`; o data entrega `DriftTransactionRepository`. A tela só conhece a interface | `core/*/…_repository.dart` e `data/repositories/drift_*.dart` |
| **Falhas são tipos** | Erros esperados são `sealed class` com mensagem pronta para a tela, nunca uma exceção do SQLite | `core/backup/backup_failure.dart`, `core/importacao/statement_file_failure.dart` |

## 3. `packages/alicerce_core` · as regras (Dart puro)
Proibido aqui: Flutter, drift e `dart:io`.

### `shared/` · tipos de base
| Arquivo | O que é |
|---|---|
| `money.dart` | `Money`: valor em centavos, com soma, comparação e arredondamento explícito |
| `month.dart` | `Month`: ano e mês, com navegação (anterior, próximo) |
| `ids.dart` | Gerador de UUID v7 |
| `instant.dart` | Instantes em ISO-8601 UTC com milissegundos (`created_at`, `updated_at`) |
| `stored_date.dart` | Datas sem hora como `AAAA-MM-DD` |
| `search_text.dart` | Texto sem acento e sem maiúsculas, para a busca |
| `hex_color.dart` | Cor guardada como texto `#RRGGBB` |

### `lancamentos/` · o coração do app
| Arquivo | O que é |
|---|---|
| `transaction.dart` | `Transaction`: o lançamento (valor, data, mês, categoria, conta ou cartão, tags) |
| `transaction_draft.dart` | Os dados de um lançamento **antes** de salvar (formulário); `statementMonth` traz a fatura escolhida à mão |
| `transfer_draft.dart` | Transferência entre contas: vira duas linhas ligadas por `transfer_id` |
| `installment_plan.dart` | Divisão de parcelas: o total é dividido e o **resto vai na primeira** |
| `payment_means.dart` | "Meio de pagamento": **uma conta ou um cartão** (exatamente um dos dois) |
| `payment_method.dart` | Forma de pagamento: pix, boleto, cartão etc. (diferente do meio) |
| `transaction_filter.dart`, `transaction_sort.dart` | Filtros e ordenação da tela |
| `month_summary.dart` | Entradas, saídas e saldo do mês (os KPIs) |
| `transaction_repository.dart` | Interface: tudo o que se pode fazer com lançamentos (listar, salvar, excluir, buscar, categorizar em massa) |

### `contas/` · contas, cartões e faturas
| Arquivo | O que é |
|---|---|
| `account.dart`, `account_draft.dart`, `account_repository.dart` | Conta bancária e seu cadastro |
| `credit_card.dart`, `credit_card_draft.dart`, `credit_card_repository.dart` | Cartão de crédito e seu cadastro |
| `statement_cycle.dart` | `BillingDays`/`StatementCycle`: fechamento e vencimento; decide **em que fatura cai** uma compra (em meses curtos o dia 31 vira o último dia do mês) |
| `card_statement.dart` | `CardStatement`: uma fatura (compras, pagamentos, situação: aberta, fechada, atrasada, paga) |
| `card_usage.dart` | `CardUsage`: uso do limite e a cor do medidor (verde, amarela acima de 50%, vermelha acima de 80%) |
| `statement_payment_draft.dart` | Pagamento de fatura: duas linhas neutras (saída na conta, crédito no cartão) |
| `card_statement_repository.dart` | Interface para ler e pagar faturas |

### `categorias/` e `categorizacao/`
| Arquivo | O que é |
|---|---|
| `category.dart`, `category_repository.dart` | Categorias e suas classificações (essencial, estilo de vida etc.); `Category.isManagedByApp` marca as quatro que o app usa sozinho (transferência, fatura, aplicação, resgate) |
| `subcategory.dart` | Subcategoria de uma categoria (opcional no lançamento) |
| `category_group_draft.dart`, `category_draft.dart`, `subcategory_draft.dart` | O que a tela Categorias preenche, com `problems()` em português |
| `category_catalog_repository.dart`, `category_catalog_failure.dart`, `category_usage.dart` | Cadastro (criar, editar, arquivar, reordenar), as falhas da regra (nome repetido, categoria do app…) e a contagem de lançamentos de cada categoria |
| `similarity_key.dart` | Chave que diz quando dois lançamentos são "parecidos" (mesmo estabelecimento ou descrição, exceto PIX) |
| `categorization_rule_repository.dart`, `categorization_rule.dart` | Regras de categorização: as que a família escreve na tela de regras e as gravadas por "Aplicar aos semelhantes" (sempre "é igual a") |
| `match_type.dart` | `MatchType`: "é igual a", "começa com" e "contém" (a ordem é a precedência) |
| `categorization_rule_set.dart` | `CategorizationRuleSet`: acha a categoria de um lançamento do extrato; vale a regra mais específica |
| `categorization_rule_draft.dart`, `categorization_rule_failure.dart` | O que a tela de regras preenche, com `problems()` em português, e a falha "regra repetida" |

### `plano/` · médias, metas e gasto por categoria
| Arquivo | O que é |
|---|---|
| `budget_values.dart`, `budget_entry.dart` | Média e meta mensais de uma categoria; uma versão delas a partir de um mês; o rascunho para gravar |
| `budget_history.dart` | `BudgetHistory`: todas as versões; diz o que vale em cada mês e soma o ano ([ADR 0012](../adr/0012-plano-versionado-e-metas.md)) |
| `plan_summary.dart` | KPIs do plano (renda e gastos médios, saldo), os totais pelas metas, a economia ao cumprir as metas e a soma por classificação |
| `income_expense_bars.dart` | Dados do gráfico renda × gastos: renda e blocos de gasto por classificação, pelas médias ou pelas metas |
| `category_goal.dart` | As linhas de metas do período: gasto, quanto resta ou passou, média riscada, ordenação; `mostAdvancedGoals`, as metas mais perto de estourar (tela Início) |
| `plan_period.dart` | Mensal ou anual: meses do período e conversão de valores |
| `emergency_reserve.dart` | `EmergencyReserve`: reserva ideal = meses × custo essencial (médias de obrigatórias, financiamentos, dívidas e dízimo) e o limite de 1 a 36 meses (PLA-05) |
| `average_recalculation.dart` | `AverageRecalculation`: médias novas pelo gasto dos 3 meses fechados, sem mexer nas metas (PLA-03) |
| `amount_expression.dart` | Calcula a conta digitada (`20*21`) em centavos |
| `subcategory_budget.dart`, `subcategory_budget_repository.dart` | Média e meta por subcategoria (PLA-14); gravar mantém a categoria igual à soma ([ADR 0013](../adr/0013-categorias-editaveis-e-metas-por-subcategoria.md)) |
| `categories_budgeted_by_subcategory.dart` | Quais categorias valem a soma das subcategorias no mês (ficam só para leitura na edição em lote e fora do recálculo) |
| `budget_repository.dart` | Interface: versões, gasto por categoria (somado no banco) e gravação |

### `importacao/` · interfaces e regras de leitura de extratos
Aqui ficam só os **contratos**; quem lê os arquivos está no `alicerce_data`.
| Arquivo | O que é |
|---|---|
| `statement_entry.dart` | `StatementEntry`: uma linha lida do extrato |
| `statement_reading.dart` | O resultado da leitura: lançamentos, linhas ignoradas (com o número da linha) |
| `statement_reader.dart` | Interface de um leitor de extrato |
| `statement_file_failure.dart` | Falhas de leitura (arquivo grande, formato desconhecido…) |
| `statement_import_repository.dart` | Interface da prévia e da gravação em lote |
| `category_name_matcher.dart` | Casa o nome de uma categoria da planilha com a da família (apelido, código ou nome) |

### `backup/`
| Arquivo | O que é |
|---|---|
| `backup_document.dart` | Formato do backup JSON, versionado (`formatVersion`), com validação |
| `backup_repository.dart` | Interface de exportar e restaurar |
| `backup_failure.dart` | Falhas de backup com mensagem para o usuário |
| `transactions_csv.dart` | Exportação de lançamentos em CSV para o Excel em português |
| `prototype_backup.dart` | Converte o backup do **protótipo** (reais, `localStorage`) para o formato do Alicerce |

### `saude/` · nota de saúde financeira
| Arquivo | O que é |
|---|---|
| `financial_health.dart` | `FinancialHealth`: os quatro pilares (`HealthPillar`), a nota de cada um (`ScoredPillar`, `PillarNeedsPlanIncome`, `PillarNotYetAvailable`) e a nota geral, média só dos pilares com nota. Hoje só Controle do mês é calculado (SAU-06) |
| `health_message.dart` | As mensagens de cada pilar, só com os dados (gasto ÷ renda, peso das dívidas, sem categoria); a tela escreve a frase |
| `health_zone.dart` | As cinco faixas da nota (0–24, 25–44, 45–64, 65–84, 85–100) |

### Os demais
- `familia/`: `Person` (titular ou dependente), `PersonDraft` (cadastro e edição de uma pessoa), `PersonRemovalBlocked` (por que não dá para remover), cadastro da família e as interfaces `PersonRepository` e `HouseholdRepository` (nome da família, meses da reserva de emergência e meta de investimento).
- `relatorios/person_income_report.dart`: a renda média de cada titular nos meses fechados (`PersonMonthIncome` vem do banco), usada no Perfil e em Relatórios.
- `relatorios/annual_report.dart`, `annual_wealth_report.dart`, `annual_report_csv.dart`: o relatório anual (aba Anual de Relatórios): mês a mês, totais por classificação e categoria, renda por titular, patrimônio e investimentos em 31/12, e o CSV.
- `seguranca/`: `password_policy.dart` (força da senha) e `unlock_throttle.dart` (espera crescente após senhas erradas).
- `sync/`: `sync_clock.dart`, o relógio lógico. O resto da sincronização é da Fase 6.

## 4. `packages/alicerce_data` · banco e infraestrutura
### `db/`
| Arquivo | O que é |
|---|---|
| `schema.drift` | Tabelas, **gerado** a partir de `docs/banco/schema.sql` (`tool/reference_files.dart`). Não edite à mão |
| `app_database.dart` | `AppDatabase` (drift) e as **migrações**. Esquema na versão **4** (v2: forma de pagamento e titular nos lançamentos; v3: patrimônio; v4: metas por subcategoria e cores das classificações) |
| `encrypted_database.dart` | Abre o SQLite com **SQLCipher** e senha; senha errada vira uma falha nomeada |
| `database_location.dart` | Onde fica o arquivo: `%APPDATA%\Alicerce\alicerce.db`, nunca na pasta de instalação |

`app_database.g.dart` é código gerado pelo drift e não vai para o git (`dart run build_runner build`).

### `repositories/` · as implementações
Um `Drift…Repository` para cada interface do core: lançamentos, contas, cartões, faturas, categorias (leitura e cadastro), regras de categorização, plano (`budget_entries` e `subcategory_budget_entries`), pessoas, família (`households`), divisão da meta de investimento mensal (`monthly_goal_shares`), backup e importação. Os arquivos de apoio:
| Arquivo | O que é |
|---|---|
| `household_rows.dart` | O que todo repositório repete: filtrar por família e por não excluídos, excluir e desfazer |
| `transaction_columns.dart` | Converte a linha do banco em `Transaction` |
| `transaction_references.dart` | Confere que a conta, o cartão e a categoria do lançamento existem |
| `tag_links.dart` | Tags dos lançamentos (`tags` e `transaction_tags`) |

### `sync/synced_writer.dart` · o ponto único de gravação
Toda gravação de tabela sincronizável passa por aqui: transação, `updated_at` pelo relógio lógico e registro na `sync_outbox`. **Nenhum repositório grava por fora.**

### `importacao/` · os leitores de arquivo
| Arquivo | O que é |
|---|---|
| `file_statement_reader.dart` | Escolhe o leitor pela extensão (CSV, OFX, xlsx) e limita o arquivo a 10 MB |
| `ofx_reader.dart` | OFX 1.x e 2.x |
| `csv_reader.dart`, `csv_profiles.dart` | CSV e os **perfis por banco** (Nubank, C6, Santander, genérico). Atenção: escritos sem extratos reais |
| `spreadsheet_reader.dart`, `xlsx_workbook.dart` | `Financeiro 2026.xlsx`, em Dart puro (sem `dart:io`) |
| `statement_values.dart` | Lê valores como os bancos escrevem (`1.234,56`, `(25,00)`) |
| `statement_fingerprint.dart` | A "digital" de cada lançamento (`dedup_hash`) para não importar duas vezes |

### `seed/` e `familia/`
- `seed/`: cria as 10 classificações e 56 categorias padrão a partir de `docs/banco/categorias-padrao.json`.
- `familia/family_setup.dart`: a primeira execução cria família, titulares, dependentes e categorias numa transação só.

### `tool/`
`reference_files.dart` regenera os arquivos de referência (rode depois de mudar `schema.sql` ou `categorias-padrao.json`).

## 5. `apps/alicerce_app` · as telas
```
lib/
├─ main.dart        ponto de entrada
├─ app/             tema, rotas, sessão, menu, atalhos, janela
├─ ui/              componentes reutilizáveis (sem regra de negócio)
└─ features/        uma pasta por tela
```

### `app/`
| Pasta ou arquivo | O que é |
|---|---|
| `session/session.dart` | Em que ponto o app está: **primeira execução → criar senha → bloqueado → cadastrar família → aberto**. Define qual tela aparece |
| `session/repositories.dart` | Os repositórios da família aberta; as telas leem e gravam só por eles |
| `session/idle_lock.dart` | Bloqueia o app após 15 minutos sem uso |
| `router/app_router.dart` | Rotas (go_router); as telas ainda não feitas aparecem como "chega na Fase N" |
| `navigation/destinations.dart` | Os itens do menu lateral |
| `shell/` | Menu lateral, barra superior, marca e atalhos de teclado (`app_shortcuts.dart`) |
| `state/when_all_loaded.dart` | `whenAllLoaded`: junta várias fontes assíncronas (erro, carregando ou pronto) |
| `commands/` | `AppCommands`: o que cada ação e atalho faz (novo lançamento, importar, exportar…) |
| `theme/` | Cores, fontes (Manrope e Sora), tamanhos: os **tokens do protótipo** |
| `window/app_window.dart` | Tamanho e posição da janela, guardados em `%APPDATA%\Alicerce\janela.json` |

### `ui/` · componentes reutilizáveis
`app_card`, `kpi_tile`, `side_panel` (painel lateral dos formulários), `money_field` (campo que trabalha em centavos e, no plano, aceita contas como `20*21`), `money_text`, `date_field`, `category_picker`, `limit_meter` (medidor do limite), `goal_progress_bar` (barra do gasto com marcador da meta), `chart_axis` (marcas redondas do eixo dos gráficos), `empty_state`, `skeleton_lines` (carregando), `notice_banner`, `score_gauge` (velocímetro da nota), `score_ring` (anel "N de 100"), `month_comparison` ("R$ X a mais que novembro"), `link_button` ("Ver contas ›"), `callout` (faixa de destaque com ícone, como a da reserva de emergência), `undo_snack_bar` ("Desfazer"), `format/formatters.dart` (`R$ 1.234,56`, datas e meses em português) e outros.

### `features/` · as telas
| Pasta | Tela ou função | Estado |
|---|---|---|
| `senha/` | Criar senha, abrir, trocar senha | pronta |
| `familia/` | Primeira execução: família, titulares, dependentes; **Perfil da família** (painel do menu da família: nome, pessoas, renda média por titular) | pronta |
| `lancamentos/` | **Lançamentos**: tabela por mês, filtros, painel de cadastro, transferência, parcelas, ações em massa, "aplicar aos semelhantes" | pronta |
| `lancamentos/importacao/` | "Importar extrato": escolher arquivo, prévia, resultado | pronta |
| `contas/` | **Contas e cartões**: cadastro, saldo, fatura, pagar fatura | pronta |
| `plano/` | **Plano**: KPIs, médias por classificação (edição em lote, mensal ou anual), metas do mês ou do ano, recalcular médias pelos últimos 3 meses, gráfico renda × gastos, economia ao cumprir as metas e reserva de emergência ideal | pronta |
| `backup/` | Menu da família: exportar e importar backup, exportar CSV, importar do protótipo | pronta |
| `busca/` | Busca global (Ctrl+K), atalhos e ajuda de atalhos | pronta |
| `categorias/` | **Categorias**: cartão por classificação, painéis de classificação e categoria (com ícone e subcategorias), ordem, arquivar | pronta |
| `regras/` | **Regras de categorização** (`/categorias/regras`, subtela de Categorias): lista com filtro, painel de regra, excluir com "Desfazer" | pronta |
| `inicio/` | **Início**: nota de saúde financeira com os pilares e alertas, cartões do mês, últimos lançamentos, metas do mês (e o lugar dos vencimentos, que vêm com a Agenda) | pronta |
| `em_breve/` | A página "Futuro chega na Fase 3" das telas que ainda não existem | provisória |

**Padrão de cada tela:** `<tela>_page.dart` (a página), `<tela>_providers.dart` ou `_controller.dart` (o estado, com Riverpod) e `widgets/` (as partes). O widget é "burro": recebe dados prontos e chama callbacks; cálculo e acesso a dados ficam fora dele.

## 6. O que cada tela do menu faz hoje
| Item | Situação | Fase |
|---|---|---|
| **Início** | **Pronta** (pilares da Fase 3 e próximos vencimentos ainda sem dados) | 2 |
| **Lançamentos** | **Pronta** | 1 |
| **Plano** | **Pronta** (médias, metas, recálculo, gráfico, economia e reserva de emergência) | 2 |
| Futuro, Patrimônio, Investimentos, Proteção | Provisórias | 3 |
| **Contas e cartões** | **Pronta** | 1 |
| Agenda, Relatórios | Provisórias | 2 |
| **Categorias** | **Pronta** (cadastro completo, subcategorias e metas por subcategoria no Plano) | 4 |

## 7. Como o código é testado
Cerca de 500 casos em 64 arquivos:
- `packages/alicerce_core/test`: regras puras, com exemplos numéricos (fatura, parcelas, importação).
- `packages/alicerce_data/test`: repositórios num banco **em memória**, mais a migração do esquema.
- `apps/alicerce_app/test`: widgets e estados das telas, com repositórios falsos em memória.

Comandos (na raiz):
```powershell
rps format
rps analyze
rps test        # um pacote só: test-core, test-data, test-app
```
São atalhos do [rps](https://pub.dev/packages/rps), definidos no `rps.yaml`; os que têm lógica própria são scripts em Python em `scripts/`.
Os atalhos usam o Flutter 3.44.4 do projeto (`.fvmrc`), não o do PATH.

## 8. Onde mexer para…
| Quero… | Mexa em |
|---|---|
| Mudar uma regra de cálculo (fatura, parcela, meta) | `core/contas/`, `core/lancamentos/` ou `core/plano/`, com teste em `core/test` |
| Mudar uma tabela do banco | `docs/banco/schema.sql`, depois `tool/reference_files.dart`, a migração em `app_database.dart` e `currentSchemaVersion` |
| Ajustar um banco que importa errado | `data/importacao/csv_profiles.dart` |
| Mudar cor, fonte ou espaçamento | `app/theme/` (nunca numa tela só) |
| Criar um componente visual | `ui/`, com teste de widget |
| Criar uma tela | `features/<tela>/`, trocando a página "em breve" em `app_router.dart` |
| Entender uma decisão | `docs/adr/` |
