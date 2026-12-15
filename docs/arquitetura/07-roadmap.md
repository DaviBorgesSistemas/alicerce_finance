# 7. Roadmap

Fases incrementais: cada uma termina com algo **utilizável pela família**. Não há prazos fixos; a ordem importa mais que as datas.

**Andamento:** `- [x]` = feito, `- [ ]` = a fazer. Fase 0 concluída em 13/12/2026; itens da Fase 1 feitos em 14/12/2026; **Fase 2** em andamento.

**Ordem decidida em 14/12/2026:** primeiro o aplicativo **completo e 100% offline** (desktop, depois celular e web, cada um com o banco no próprio aparelho). Só depois vêm a **sincronização e tudo o que é online** (pasta compartilhada, servidor, Open Finance, produto). Até a Fase 5, nenhum item usa rede.

```mermaid
flowchart LR
    F0[Fase 0<br/>Fundação] --> F1[Fase 1<br/>Lançamentos]
    F1 --> F2[Fase 2<br/>Plano e saúde]
    F2 --> F3[Fase 3<br/>Patrimônio e futuro]
    F3 --> F4[Fase 4<br/>Completar o app]
    F4 --> F5[Fase 5<br/>Celular e web]
    F5 --> F6[Fase 6<br/>Sincronização]
    F6 --> F7[Fase 7<br/>Servidor]
    F7 --> F8[Fase 8<br/>Automação online]
    F8 --> F9[Fase 9<br/>Produto]
```

Fases 0 a 5: **offline**. Fases 6 a 9: **online**.

## Decisões pendentes
Subcategorias, renda por pessoa, forma de pagamento, classificações próprias e fatura do cartão foram decididas em 13/12/2026 ([ADR 0010](../adr/0010-modelo-de-lancamentos.md)); contas nos campos de meta (PLA-15) e o versionamento do plano, em 14/12/2026 ([ADR 0012](../adr/0012-plano-versionado-e-metas.md)). Continuam em aberto (detalhes no [inventário de funcionalidades](../produto/funcionalidades.md)):

| Tema | Pergunta | Itens do inventário | Decidir antes de |
|---|---|---|---|
| Itens "Proposto" | Aprovar ou trocar as escolhas da [stack](02-stack.md), da [segurança](05-seguranca.md) e da [distribuição](06-build-e-distribuicao.md) | — | O item da Fase 1 que usa cada um (importação CSV/OFX, backup, instalador) |

## Fase 0: Fundação
- [x] Workspace Dart com `alicerce_core`, `alicerce_data` e `alicerce_app`; análise estática e formatação (regras padrão; as regras de import entre pacotes ficam para depois)
- [x] **Teste técnico do SQLCipher no Windows** com drift: criar, abrir com senha, recusar senha errada, trocar senha (maior risco técnico; fazer primeiro). Resultado: SQLCipher 4.18.0 (SQLite 3.53.4) pelo pacote `sqlite3` com `source: sqlcipher`; o `sqlcipher.dll` vai junto no build do Windows. Código em `alicerce_data/lib/src/db/encrypted_database.dart`, 11 testes
- [x] Banco a partir de [`schema.sql`](../banco/schema.sql); seed de [`categorias-padrao.json`](../banco/categorias-padrao.json)
- [x] `Money`, `Month` e UUID v7 no core, com testes
- [x] Relógio lógico no `updated_at` e registro na `sync_outbox` em toda gravação dos repositórios ([ADR 0009](../adr/0009-sincronizacao-por-pasta-compartilhada.md)); barato agora, caro de migrar depois
- [x] Tema (cores, fontes Manrope e Sora, espaçamentos) a partir do protótipo; shell com menu lateral e barra superior
- [x] Telas de criar senha, abrir e trocar senha; primeira execução (família, titulares, dependentes); espera crescente após 5 senhas erradas; bloqueio após 15 min sem uso
- [x] Componentes base: cartão, KPI, painel lateral de formulário, seletor de categoria, campo de dinheiro (e valor em reais no desenho do protótipo)
- [x] CI com análise e testes; build `--release` gerando o executável (`.github/workflows/ci.yml`)

**Pronto quando:** o app abre com senha, cria a família com as categorias padrão e mostra o menu com as telas vazias.

## Fase 1: Lançamentos (o essencial do dia a dia)
- [x] Contas e cartões (fechamento, vencimento, conta que paga a fatura). Tela Contas e cartões com cadastro, edição, "Atualizar saldo" e exclusão com "Desfazer"; regra do mês da fatura no core (`BillingDays`, `StatementCycle`). Uso do limite e fatura aberta em valores chegaram com o item "Fatura do cartão"
- [x] Lançamentos: cadastro, filtros, ordenação, seleção em massa, tags, parcelas, transferências, duplicar. Tela Lançamentos por mês com KPIs (entradas, saídas, saldo nas contas), painel de cadastro e edição, transferência entre contas (duas linhas ligadas por `transfer_id`), parcelas no cartão (valor total dividido, resto na primeira), categoria e tag em massa, exclusão com "Desfazer". Esquema v2 (`payment_method`, `person_id`) com migração testada e cópia `alicerce.db.bak-v1`. "Aplicar aos semelhantes" fica para o próximo item
- [x] Seletor de categorias: painel lateral com busca e chips por classificação, usado no cadastro, na categoria inline da linha e na categorização em massa (feito junto com o item Lançamentos)
- [x] "Aplicar aos semelhantes" → regras de categorização. Ao categorizar um lançamento pela linha da tabela, o app acha os sem categoria parecidos (mesmo estabelecimento ou, sem ele, mesma descrição, exceto PIX/transferência; qualquer mês) e pergunta se aplica a todos. Ao aceitar, grava também uma regra exata em `categorization_rules` (`SimilarityKey` no core), que a importação CSV/OFX vai usar. Sem mudança no esquema. Telas de regras e "contém"/"começa com" ficam para depois
- [x] Importação CSV e OFX com deduplicação e perfis por banco. Botão "Importar extrato" na tela Lançamentos (também no mês vazio) abre um painel: escolher a conta ou o cartão e o arquivo, conferir a prévia (como foi lido, período, novos × já importados, entradas e saídas, primeiros lançamentos, linhas ignoradas com o número da linha, "Inverter sinais") e importar; depois abre o mês importado, com atalho "Categorizar". Leitores OFX (1.x e 2.x) e CSV com perfis Nubank, C6, Santander e genérico (conta e cartão), limite de 10 MB. Duplicados por `external_id` ou `dedup_hash` (sha256 de data, valor e descrição, com a posição da repetição), por conta ou cartão, inclusive contra excluídos. Gravação em lote com `import_batches`, mês da fatura no cartão e categorização pelas regras. **Atenção:** os perfis de banco foram escritos sem extratos reais; confira com um arquivo de cada banco (o do Santander é o mais incerto) e ajuste em `csv_profiles.dart`
- [x] Fatura do cartão e pagamento de fatura (neutra). Na tela Contas e cartões, cada cartão mostra o valor da fatura aberta, o uso do limite (barra verde, amarela acima de 50% e vermelha acima de 80%, sempre com o percentual em texto) e, havendo fatura fechada com valor a pagar, a linha "Fatura de janeiro (atrasada, vence …)". "Ver fatura" abre um painel com as compras e os pagamentos do mês da fatura (setas para trocar de fatura), situação (aberta, fechada, atrasada, paga) e "Pagar fatura" (conta do cartão sugerida, valor que falta ou parcial, data). O pagamento são duas linhas neutras ligadas por `transfer_id`: saída na conta e crédito no cartão no mês da fatura, na categoria "Pagamento fatura de cartão"; excluir um lado exclui o outro e reabre a fatura. Pagamento não se edita (exclui e paga de novo). Regras no core (`CardStatement`, `CardUsage`, `StatementPaymentDraft`); somas por fatura no SQL. Sem mudança no esquema. O ajuste manual do mês da fatura de um lançamento fica para depois
- [x] Backup: exportar e importar JSON; exportar CSV. No menu da família (avatar, canto superior direito): "Exportar backup" salva `alicerce-backup-AAAA-MM-DD.json` onde o usuário escolher, "Importar backup" lê o arquivo, mostra o que há nele (família, data, lançamentos, contas e cartões) e, **só depois de confirmar**, substitui todos os dados deste computador, e "Exportar lançamentos (CSV)" gera planilha para Excel em português (`;`, valor `-1234,56`, data `13/12/2026`, textos que parecem fórmula entram como texto). O backup leva todas as tabelas sincronizáveis (inclusive excluídos, uma tabela nova entra sozinha) em JSON versionado (`formatVersion` 1, `schemaVersion`); a restauração é uma transação só (se algo falhar, nada muda), recusa tabela ou coluna desconhecida, confere as referências no fim, põe tudo na `sync_outbox` e acerta o relógio lógico. Formato e validação no core (`BackupDocument`, `TransactionsCsv`); leitura e gravação em `DriftBackupRepository`. **O JSON sai sem criptografia** (decidido em 14/12/2026): a tela avisa para guardar em lugar seguro; a proteção por senha continua **Proposta** ([Segurança 5.2](05-seguranca.md#52-backups)). Lembrete de backup e cópia automática também ficam para depois. A restauração do backup do **protótipo** veio no item seguinte
- [x] Importadores do backup do protótipo e da planilha `Financeiro 2026.xlsx`. **Backup do protótipo:** menu da família → "Importar backup do protótipo". O arquivo do protótipo (estado do `localStorage`, em reais) é convertido para um `BackupDocument` em centavos, com ids UUID v7 (`PrototypeBackup`, no core), e restaurado pelo mesmo caminho do backup do Alicerce: prévia, confirmação e transação única, **substituindo** os dados do computador. Vêm a família, as pessoas, classificações, categorias, contas, cartões (com o mês da fatura calculado pelo fechamento) e lançamentos, com as tags e um lote `backup_prototipo`; lançamentos de valor zero, data inválida ou conta inexistente ficam de fora e são contados. **Não vêm** plano, projetos, aposentadoria, investimentos, bens, dívidas e proteção (o app ainda não tem essas telas); a confirmação lista o que há no arquivo e não entra. **Planilha:** o "Importar extrato" da tela Lançamentos passou a aceitar `.xlsx` (`readSpreadsheetStatement`, leitor de xlsx em Dart puro com `archive` e `xml`, sem `dart:io`). Lê as abas `Geral` (rendas, até a linha "Metas") e `Lançamentos - <mês>`; o valor da planilha não tem sinal, então renda e reembolso entram e o resto sai; estabelecimento, tag, classificação e categoria vêm junto, casados com as categorias da família por apelido, por código ou por nome (`matchCategoryByName`; o que não bate fica sem categoria). A planilha só diz "pix" no meio de pagamento, então o usuário escolhe a conta ou o cartão de destino, como em qualquer extrato. Mesma prévia, mesma deduplicação e lote `planilha`. Aba com datas de outro mês (cópia ainda sem ajuste, como `jan` e `dez` no arquivo de exemplo) não é importada e o aviso diz o porquê; linha com valor e sem data é avisada com a descrição e o valor, para corrigir na planilha. Conferido com `Financeiro 2026.xlsx`: entradas de R$ 15.006,99, iguais ao total da planilha; faltam R$ 238,00 do dízimo "13º Ana" (aba nov, linha 33), que não tem data
- [x] Busca global (Ctrl+K) e atalhos de teclado. O botão "Buscar" da barra superior, Ctrl+K e `/` abrem uma janela com um campo só: sem texto, mostra as **ações** (novo lançamento, nova transferência, importar extrato, exportar backup, atalhos) e as **telas**; com texto, acha também **categorias** (nome ou descrição), **contas e cartões** e **lançamentos de qualquer mês** (estabelecimento, descrição, observações e tags, sem diferenciar acento nem maiúsculas; os 8 mais recentes). Setas escolhem, `Enter` abre, `Esc` fecha; escolher um lançamento vai ao mês dele e abre a edição, uma categoria ou conta filtra Lançamentos, um cartão leva a Contas e cartões. Se a busca nos lançamentos falhar, o resto continua e a janela avisa. Atalhos em qualquer tela, fora de campos de texto: `N` novo lançamento, `T` nova transferência, `G` e depois uma letra para ir a uma tela (`I` Início, `L` Lançamentos, `P` Plano, `F` Futuro, `M` Patrimônio, `V` Investimentos, `C` Contas e cartões, `A` Agenda, `R` Relatórios; janela de 1,2 s), `?` lista os atalhos. Nova consulta `TransactionRepository.search` (a comparação sem acento é feita no Dart, pois o SQLite não ignora acentos). Lógica separada da tela: `buildSearchResults` (resultados), `AppCommands` (o que cada resultado e atalho faz) e `AppShortcuts` (teclas). **Não busca ainda** por valor (digitar "47,99") nem dentro das telas ainda não feitas
- [x] Instalador para o computador da família (offline, sem atualização automática por rede; o arquivo novo é instalado à mão). Inno Setup aceito em 14/12/2026 ([ADR 0011](../adr/0011-instalador-inno-setup.md)). `installer\build-installer.ps1` gera o `installer\dist\Alicerce-Setup.exe` com um comando: build de release com o Flutter do `.fvmrc` (ou o do PATH, com aviso), cópia das DLLs do Visual C++ e compilação do `alicerce.iss` com a versão do `pubspec.yaml`, a única fonte da versão. Instala só para o usuário, sem pedir administrador, com atalho no menu Iniciar e na área de trabalho, e atualiza por cima sem tocar nos dados. O instalador gerado não vai mais para o git. Gerar o instalador no CI fica para depois

**Pronto quando:** a família para de usar a planilha para registrar gastos.

## Fase 2: Plano e saúde financeira
- [x] Médias e metas por categoria (versionadas por mês), edição por classificação. Tela Plano ([ADR 0012](../adr/0012-plano-versionado-e-metas.md)): KPIs do plano de hoje (renda média, gastos médios com investimentos, saldo do plano com texto de sobra ou falta); "Médias por classificação" com média e meta somadas e "Editar", que abre todas as categorias da classificação de uma vez, em valores mensais ou anuais (o anual é convertido e gravado por mês, arredondado ao centavo); metas do mês ou do ano com setas, ordem (maior média, maior meta, maior gasto, nome), "Adicionar meta" e clique no nome para editar. Cada meta mostra a barra do gasto com marcador na meta, "restam", "passou" (em vermelho, com ícone e texto) ou "sem meta", e a média riscada quando a meta é menor (PLA-11). Os campos de média e meta aceitam contas como `20*21` (PLA-15), gravando só o resultado. Toda edição grava a versão do **mês atual**; meses passados são só para consulta, e o ano soma a versão de cada mês. Gasto pela data do lançamento (compra no cartão conta no dia da compra), somado no SQL. Regras no core (`BudgetHistory`, `PlanSummary`, `buildCategoryGoals`, `evaluateAmountExpression`), `DriftBudgetRepository` no data. Sem mudança no esquema. Metas por subcategoria (PLA-14) ficam para a Fase 4
- [x] Recalcular médias pelos últimos meses. Botão "Recalcular médias" no cartão "Médias por classificação" da tela Plano (a dica diz quais meses entram): a média de cada categoria passa a ser o gasto, ou a renda, dos **3 meses fechados** antes do mês atual dividido por 3, arredondado ao centavo, pela data do lançamento (como nas metas). As metas não mudam; a categoria que ainda não estava no plano começa com a meta igual à média (como no protótipo). Ficam de fora a neutra e as categorias sem lançamentos no período (continuam como estão); arquivada só é recalculada se já estiver no plano; estornos maiores que o gasto deixam a média em zero. Grava a versão do mês atual ([ADR 0012](../adr/0012-plano-versionado-e-metas.md)) numa transação, sem confirmação prévia: o aviso diz quantas médias mudaram e traz "Desfazer"; sem lançamentos no período, só avisa. Regra no core (`AverageRecalculation`). Sem mudança no esquema
- [x] Gráfico renda × gastos; economia ao cumprir metas. Cartão "Renda × gastos" no alto da coluna principal da tela Plano: barra da renda ao lado da barra dos gastos empilhada por classificação (gastos e investimentos, sem a neutra), num eixo só com marcas redondas, alternando "Atual" (médias) e "Com metas" (a escolha fica guardada ao sair e voltar). Cada bloco escreve o valor arredondado dentro quando cabe; a dica do mouse diz nome, valor e a parte nos gastos; a legenda segue a ordem dos blocos; um resumo em texto diz renda, gastos e quanto sobra ou falta por mês (também para leitores de tela). Sem plano, explica como começar. **Cores:** a paleta das classificações, vinda do protótipo, foi reprovada no validador de daltonismo (Projetos × Investimentos quase iguais); decidido em 14/12/2026 mantê-la, com o valor, a legenda, os espaços e a dica garantindo a leitura, e revisá-la com a tela Categorias (Fase 4). No alto das metas, "Ao cumprir as metas, vocês economizam R$ X por mês, R$ Y no ano" (soma de média − meta nas categorias de **gasto** com meta menor; investimento fica de fora); sem economia, diz como começar. Regras no core (`PlanSummary` com totais pelas metas e `goalSavings`, `IncomeExpenseBars`); `axisTicks` e `Formatters.moneyRounded` no app. Sem mudança no esquema. O aviso de saldo (PLA-04) continua no KPI "Saldo do plano"
- [x] Reserva de emergência. Na tela Plano, entre o gráfico e as médias: "De acordo com o estilo de vida atual, a reserva de emergência ideal é de R$ X (6 meses de R$ Y em custos essenciais)" (PLA-05). Custo essencial = soma das **médias** do plano de hoje nas classificações padrão Despesas obrigatórias, Financiamentos, Dívidas e Dízimo (regra do protótipo); classificações criadas pela família ficam de fora. Sem médias nessas classificações, diz o que preencher. O lápis abre um painel com o número de meses (de 1 a 36, o limite do banco; o protótipo ia até 24), o custo essencial e a reserva recalculada enquanto digita; grava `households.emergency_months` pelo `SyncedWriter`. Regra no core (`EmergencyReserve`), nova interface `HouseholdRepository` com `DriftHouseholdRepository`, componente `Callout` no `ui/`. Sem mudança no esquema. Quanto já está guardado para a reserva (investimentos com objetivo "reserva", INV-04) vem com a carteira de investimentos (Fase 3)
- [x] Nota de saúde financeira e alertas (Início). A tela Início deixou de ser provisória. **Nota:** velocímetro de 0 a 100 com o nome da faixa e quatro abas de pilares, cada uma com nota, barrinha e ponto vermelho quando há alerta (dito também em texto para leitores de tela); o pilar aberto mostra o anel "N de 100", a faixa e as mensagens com a ação ao lado. **Nomes próprios do Alicerce** (decidido em 14/12/2026): faixas Crítico, Em risco, Atenção, Saudável e Excelente; pilares Controle do mês, Solidez patrimonial, Rumo à independência e Reservas e objetivos (os nomes do app de referência saíram do inventário). **Controle do mês** (SAU-06, regra do protótipo): 70% pelo gasto ÷ renda do plano de hoje (nota cheia até 80%, zero a partir de 140%) e 30% pelo peso de Financiamentos e Dívidas nos gastos (cheia até 10%, zero a partir de 35%); investimento conta como gasto, como nos KPIs do Plano. Mensagens: gastos em X% da renda, gastando X% a mais ("Ajustar plano"), dívidas ocupando X% ("Ajustar plano") e N lançamentos do mês sem categoria ("Categorizar" abre Lançamentos no mês, só com os sem categoria). Sem renda no plano, o pilar fica sem nota e diz o que informar. **Os outros três pilares** dependem da Fase 3: aparecem nas abas dizendo o que vão medir e quando chegam, e **ficam fora da nota geral** (decidido em 14/12/2026; o protótipo contava zero), que é a média só dos pilares com nota, com um aviso embaixo do velocímetro. **Resto da tela:** cartões de entradas e saídas do mês (comparadas com o anterior), saldo nas contas com "Ver contas" e o lugar dos investimentos (Fase 3); "Últimos lançamentos" (os 5 mais recentes de qualquer mês; clicar abre a edição; "Novo lançamento"); "Metas do mês" (as 5 metas de gasto mais perto de estourar, gasto / meta, barra verde, âmbar a partir de 85% e vermelha com ícone quando passa); "Próximos vencimentos" fica com um aviso até a Agenda. Regras no core (`FinancialHealth`, `HealthMessage`, `HealthZone`, `mostAdvancedGoals`); nova consulta `TransactionRepository.watchRecent` (índice por família e data, `LIMIT`), com a consulta dos lançamentos com tags num helper só. No app: componentes `ScoreGauge`, `ScoreRing`, `LinkButton` e `MonthComparison` (tirado dos KPIs de Lançamentos) e `whenAllLoaded` em `app/state`. Sem mudança no esquema. **Pontos para revisar:** as cores dos pilares do protótipo (laranja, azul, âmbar, vermelho) não foram usadas, porque vermelho e âmbar são cores de estado; as abas usam a cor da marca e o anel usa a cor da faixa, sempre com o nome escrito. O cartão de saldo não tem o fundo escuro do protótipo (usa o mesmo `KpiTile` dos outros)
- [x] Recorrências e "Previstos"; Agenda de vencimentos. **Decidido em 14/12/2026:** as recorrências são **detectadas**, como no protótipo, sem cadastro; nada é gravado sem a família pedir (sem geração automática no dia); `recurring_rules` fica reservada para um cadastro explícito no futuro. **Previstos** (`forecastRecurring`, no core): um lançamento que aconteceu nos dois meses anteriores com o mesmo estabelecimento, a mesma descrição (sem diferenciar acento nem maiúsculas) e a mesma conta ou cartão, e ainda não apareceu no mês, é previsto no mesmo dia (último dia em mês curto), com o valor médio das duas ocorrências (meio centavo arredonda para longe do zero). Ficam de fora transferências e pagamentos de fatura, parcelas (as próximas já estão lançadas), classificação neutra e descrições genéricas de PIX/transferência; duas compras iguais no mês viram um previsto só. Só do mês atual em diante. **Lançamentos:** cartão "Previstos para dezembro" embaixo da tabela, com quantos são e o total; "Mostrar" lista cada um (data, conta, valor "média") com "Lançar", que abre o "Novo lançamento" preenchido para conferir, e "Lançar todos", que grava tudo numa transação só (`TransactionRepository.createAll`) com "Desfazer". **Agenda** (nova tela, `G` `A`): indicadores do mês (entradas e saídas lançadas; "Ainda a pagar até o fim do mês" com o número de compromissos e o que há a receber; "Saldo previsto no fim do mês" = saldo informado nas contas + previstos; num mês passado, "Resultado do mês"); calendário de domingo a sábado com as entradas e saídas de cada dia e um quadradinho por compromisso (na cor do cartão; previstos em cinza), "Hoje" e o filtro "Tudo / Só vencimentos"; o dia escolhido com o que foi lançado e o que vai acontecer, e "Lançar" com a data do dia; "Próximos 30 dias" agrupados por dia, com as faturas **atrasadas** no topo e "Ver todos". Eventos: vencimento de fatura com valor a pagar, fechamento de fatura e previsto; clicar num previsto abre o "Novo lançamento" preenchido, numa fatura abre o painel da fatura. Setas do teclado andam pelos dias. Regras no core (`Agenda`, `AgendaEvent`, `CashOutlook`, `ExpectedTransaction`). **Diferenças do protótipo:** compra prevista **no cartão** não conta no "a pagar" nem no saldo previsto (vai para a fatura, que já conta); a fatura atrasada entra nos dois e na lista; o saldo previsto de um mês futuro soma tudo de hoje até o fim dele. **Início:** "Próximos vencimentos" mostra os 5 primeiros dos próximos 15 dias (com as atrasadas), com a data num quadradinho e "hoje / amanhã / em N dias". No app: `MonthNavigator` saiu de Lançamentos para `ui/`. Sem mudança no esquema. **Pontos para revisar:** a detecção é a do protótipo, então uma compra frequente no mesmo lugar (ex.: mercado) vira previsto até a primeira compra do mês; meses depois do próximo quase não têm previstos (falta histórico). Parcelas de financiamento, seguros e prazos de projetos entram na agenda com as telas da Fase 3
- [ ] Relatórios (fluxo de caixa, tendências por categoria)

**Pronto quando:** a família acompanha metas, saúde financeira, vencimentos e relatórios sem abrir a planilha.

## Fase 3: Patrimônio, investimentos, futuro e proteção
- [ ] Carteira de investimentos, objetivos e histórico de saldos
- [ ] Bens, financiamentos e dívidas; patrimônio líquido
- [ ] Projetos (prioridade, tabela, resumo por prazo)
- [ ] Simulador de aposentadoria
- [ ] Proteção: necessidades por titular e apólices

**Pronto quando:** o aplicativo antigo pode ser cancelado (paridade completa com o protótipo).

## Fase 4: Completar o app (tudo o que não precisa de rede)
Itens do [inventário](../produto/funcionalidades.md) e pendências deixadas pelas fases anteriores, para o desktop ficar **completo** antes de ir para outras plataformas.
- [ ] Tela Categorias: criar, editar, arquivar, reordenar, classificações próprias e subcategorias ([ADR 0010](../adr/0010-modelo-de-lancamentos.md)); metas do plano por subcategoria (PLA-14, [ADR 0012](../adr/0012-plano-versionado-e-metas.md)); revisar as cores padrão das classificações, que hoje não passam no validador de daltonismo
- [ ] Tela de regras de categorização, com "contém" e "começa com"
- [ ] Ajuste manual do mês da fatura de um lançamento
- [ ] Perfil da família: nome, titulares, dependentes, idade; renda por pessoa (Renda 1 e Renda 2)
- [ ] Backup: lembrete periódico, cópia automática para uma pasta escolhida e proteção do arquivo por senha ([Segurança 5.2](05-seguranca.md#52-backups))
- [ ] Notificações locais (fatura vencendo, meta estourada, lançamentos sem categoria), sem servidor
- [ ] Relatórios anuais (base para o imposto de renda)
- [ ] Dicas de primeiro uso e restauração dos dados de exemplo
- [ ] Revisão de acessibilidade, teclado e desempenho com um volume de ~36 mil lançamentos

**Pronto quando:** todo item do inventário marcado como "Protótipo" ou "Lacuna" aprovada funciona no desktop, sem internet.

## Fase 5: Celular e web (ainda offline)
Cada aparelho guarda o próprio banco; para levar dados de um para outro, o caminho é o backup JSON até a Fase 6.
- [ ] Layouts de celular e tablet (referência: versão responsiva do protótipo)
- [ ] Build Android e iOS, com o banco criptografado no aparelho
- [ ] Web com SQLite em WebAssembly (drift), arquivos pela API do navegador; decidir como proteger o banco no navegador (a criptografia do SQLCipher não existe na web)
- [ ] Ajustar importação e backup para plataformas sem acesso livre a pastas
- [ ] Publicação nas lojas ou distribuição interna

**Pronto quando:** o app completo roda nas três plataformas (desktop, celular, web), cada uma offline.

## Fase 6: Sincronização entre dispositivos
**Primeira parte online.** Sem servidor, pela pasta compartilhada ([ADR 0009](../adr/0009-sincronizacao-por-pasta-compartilhada.md), [Arquitetura 3.7](03-arquitetura.md#37-sincronização-entre-computadores-sem-servidor)).
- [ ] Interface `SyncTransport` e regra de fusão no core, com testes (conflito, empate, exclusão, chave natural repetida, relógio atrasado)
- [ ] `FolderTransport`: lotes e fotos criptografados, gravação atômica, leitura tolerante a arquivo incompleto
- [ ] Ativar sincronização, senha de sincronização e "Entrar numa família existente" na primeira execução
- [ ] Sincronizar ao abrir, ao fechar, a cada 5 min e pelo botão; indicador de estado na barra superior
- [ ] Fotos periódicas, limpeza de lotes lidos, remover computador e trocar a chave
- [ ] Teste com dois computadores reais no OneDrive (ou Google Drive) e no Syncthing, editando com e sem internet

**Pronto quando:** dois computadores usam os mesmos dados no dia a dia, sem perder lançamentos.

A pasta compartilhada serve a desktop e celular; a **web** não lê pastas, então ela só sincroniza com o servidor (Fase 7).

## Fase 7: Servidor
- [ ] Decidir hospedagem
- [ ] `ServerpodTransport` com o mesmo protocolo da Fase 6; migrar os computadores da pasta para o servidor; a web passa a sincronizar por aqui
- [ ] Serverpod + PostgreSQL em Docker, reaproveitando `alicerce_core`
- [ ] Login por e-mail e senha; convite do segundo titular; papéis
- [ ] Sincronização do SQLite local com o servidor (primeira carga a partir do backup JSON)
- [ ] Backup automático no servidor

## Fase 8: Automação online
- [ ] Open Finance via agregador (ex.: Pluggy, Belvo)
- [ ] Notificações por push (as locais já existem desde a Fase 4)

## Fase 9: Produto (se decidir vender)
- [ ] Cadastro público, período de teste, planos e cobrança
- [ ] Termos de uso, política de privacidade, encarregado de dados (LGPD)
- [ ] Painel administrativo e métricas de uso
- [ ] Página pública

## Riscos e mitigação
| Risco | Mitigação |
|---|---|
| SQLCipher difícil de empacotar no Windows | Teste técnico como primeiro item da Fase 0; se falhar, reavaliar antes de seguir |
| Senha esquecida sem backup | Aviso na criação da senha, lembrete de backup, cópia automática para pasta escolhida |
| Disco com defeito ou computador perdido | Backup JSON fora do computador (pendrive, nuvem pessoal) |
| Formatos de CSV/OFX variam entre bancos | Perfis por banco e testes com arquivos reais anonimizados |
| Mudança de esquema quebrar dados existentes | Migrações do drift testadas e cópia do arquivo antes de migrar |
| Escopo crescer antes de usar | Cada fase entrega valor; a família usa desde a Fase 1 |
| Dados em dois aparelhos divergirem antes da sincronização (Fase 5) | Avisar na tela; backup JSON como ponte; um aparelho principal até a Fase 6 |
| Banco da web sem criptografia equivalente | Decidir na Fase 5, antes de publicar a versão web |
| Sincronização complexa | Esquema já preparado (UUID, `updated_at`, `deleted_at`) desde a v1; protocolo validado na Fase 6 antes do servidor |
| Pasta de nuvem atrasa, duplica ou corrompe arquivos | Cada computador escreve só na própria subpasta; gravação atômica; lotes autenticados (GCM) e reprocessáveis |
| Edição do mesmo lançamento em dois computadores | Última gravação vence por linha; a versão perdedora fica no histórico |
