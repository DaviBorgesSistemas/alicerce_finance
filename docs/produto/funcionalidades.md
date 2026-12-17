# Inventário de funcionalidades

Lista de tudo o que existe hoje nas três fontes do projeto, para servir de base ao escopo do app.

| Sigla | Fonte | Onde está |
|---|---|---|
| **P** | Protótipo navegável do Alicerce | [`prototipo/`](../../prototipo/) |
| **R** | App de planejamento usado hoje pela família (capturas de tela) | [`referencia/dashplan/`](../../referencia/dashplan/) |
| **X** | Planilha `Financeiro 2026.xlsx` | [`referencia/`](../../referencia/) |
| **D** | Dashboards de inspiração visual (dois mockups) | [`referencia/*.jpg`](../../referencia/) |

**Situação** de cada item:
- **Protótipo**: já implementado no protótipo.
- **Lacuna**: aparece em R ou X, mas não no protótipo.
- **A confirmar**: aparece em R, mas a tela não mostra o que o recurso faz.
- **Ideia**: só aparece nos dashboards de inspiração (D). É opcional.

Os IDs (`LAN-01`, `PLA-03`…) servem para citar o item no roadmap e nas tarefas.

---

## 1. Estrutura geral e navegação (GER)

| ID | Funcionalidade | Detalhes | Fontes | Situação |
|---|---|---|---|---|
| GER-01 | Menu lateral | Início, Lançamentos, Plano, Futuro, Patrimônio, Investimentos, Proteção, Contas e cartões. Em "Geral": Categorias | P, R | Protótipo |
| GER-02 | Saudação no Início | "Bom dia / Boa tarde / Boa noite, {nome da família}!", conforme a hora | P, R | Protótipo |
| GER-03 | Sino de alertas | Mostra a contagem de alertas e, no clique, a lista: lançamentos sem categoria no mês, metas estouradas, cartão acima de 80% do limite, faturas, parcelas e renovações dos próximos 7 dias e saldos desatualizados; cada um abre a tela do problema. Os mesmos alertas vão para o Centro de Notificações do Windows | P, R | Feito no Alicerce (Fase 4, [ADR 0015](../adr/0015-notificacoes-locais.md)) |
| GER-04 | Menu do usuário | Avatar com a inicial, nome da família e nº de membros. Opções: perfil da família, exportar backup, importar backup, restaurar dados de exemplo | P, R | Protótipo |
| GER-05 | Segundo ícone no cabeçalho | Ícone ao lado do sino no app de referência (parece novidades ou tutoriais) | R | Não faremos (decidido em 16/12/2026: nunca se soube o que o ícone faz no app de referência) |
| GER-06 | Dicas de primeiro uso | Balões explicativos, ex.: "Acompanhe a distribuição dos lançamentos por categorias aqui" | R | Feito no Alicerce (Fase 4, [ADR 0016](../adr/0016-dados-de-exemplo-e-dicas-de-primeiro-uso.md)) |
| GER-07 | Componentes base | Modal (fecha com Esc ou clique fora), diálogo de confirmação, toast de sucesso/erro, estado vazio com ação, máscara de moeda (R$ 1.234,56) | P | Protótipo |
| GER-08 | Layout responsivo | Três faixas de largura: desktop (1280 ou mais) com menu lateral completo; tablet (768 a 1279) com o menu em trilho de ícones; celular (abaixo de 768) com barra inferior (Início, Lançamentos, novo lançamento, Plano, Mais), gaveta com todas as telas, lançamentos em cartões e formulários que sobem de baixo | P | Feito no Alicerce (Fase 5) |
| GER-09 | Título da janela por tela | "{Tela} · Alicerce" | P | Protótipo |

## 2. Perfil e família (FAM)

| ID | Funcionalidade | Detalhes | Fontes | Situação |
|---|---|---|---|---|
| FAM-01 | Perfil da família | Nome usado na saudação, nome do usuário, idade | P | Pronto (Fase 4): painel "Perfil da família" no menu da família; nome da família e idade pela data de nascimento de cada pessoa. O "nome do usuário" do protótipo não existe (o app não tem login: os titulares são as pessoas) |
| FAM-02 | Titulares | Lista de adultos (ex.: Ana, Davi). Usados em contas, cartões, bens, apólices e proteção | P, R | Pronto (Fase 4): adicionar, editar e remover (recusado se for o único titular ou se algo ainda apontar para ele) |
| FAM-03 | Dependentes | Lista de pessoas sem login (ex.: Elisa) | P | Pronto (Fase 4) |
| FAM-04 | Idade sincronizada | A idade do perfil atualiza a idade atual do simulador de aposentadoria | P | Pronto (Fase 4): a data de nascimento do Perfil é a mesma do simulador (`people.birth_date`) |
| FAM-05 | Renda por pessoa | A planilha separa "Renda 1" e "Renda 2" (cada cônjuge) e lista as fontes de cada um: salário, vale-alimentação, auxílio-creche, 13º | X | Pronto (Fase 4), sem cadastro de fontes: a renda é separada pelo titular do lançamento ([ADR 0010](../adr/0010-modelo-de-lancamentos.md)); renda média de cada titular no Perfil e "Renda por pessoa" em Relatórios. Fontes de renda cadastradas (salário, vale, 13º) ficam de fora |

## 3. Início: saúde financeira (SAU)

| ID | Funcionalidade | Detalhes | Fontes | Situação |
|---|---|---|---|---|
| SAU-01 | Nota geral 0–100 | Velocímetro semicircular com 5 faixas. Nota = média dos 4 pilares | P, R | Feito na Fase 2: média só dos pilares que já têm nota (decidido em 14/12/2026); até a Fase 3, só Controle do mês, com aviso na tela |
| SAU-02 | Faixas da nota | 0–24 *Crítico* · 25–44 *Em risco* · 45–64 *Atenção* · 65–84 *Saudável* · 85–100 *Excelente* (nomes próprios do Alicerce; os do app de referência não são usados) | P, R | Feito na Fase 2 |
| SAU-03 | Abas dos 4 pilares | Controle do mês, Solidez patrimonial, Rumo à independência, Reservas e objetivos (nomes próprios do Alicerce). Um ponto vermelho marca o pilar com alerta | P, R | Feito na Fase 2: os três últimos dizem o que vão medir e que chegam na Fase 3 |
| SAU-04 | Nota por pilar | Anel "N de 100" com o rótulo da faixa | P, R | Feito na Fase 2 |
| SAU-05 | Mensagens com ação | Cada pilar lista mensagens (bom / atenção / ruim) com um link de ação ("Ajustar plano", "Categorizar", "Ver futuro"…) | P, R | Feito na Fase 2 ("Ajustar plano" e "Categorizar"; as demais vêm com as telas da Fase 3) |
| SAU-06 | Pilar Controle do mês | 70% pelo gasto ÷ renda do plano (100 até 80%, 0 a partir de 140%) e 30% pelo peso de dívidas e financiamentos nas despesas (100 até 10%, 0 a partir de 35%). Também avisa sobre lançamentos sem categoria no mês | P, R | Feito na Fase 2: sem renda no plano, fica sem nota e diz o que informar |
| SAU-07 | Pilar Solidez patrimonial | 50% pela razão dívidas ÷ ativos (0 a 50%) e 50% pela fatia dos ativos que gera renda (investimentos ÷ ativos) | P, R | Feito na Fase 3: sem nenhum ativo cadastrado, o pilar fica sem nota e pede o cadastro |
| SAU-08 | Pilar Rumo à independência | Patrimônio projetado na aposentadoria ÷ patrimônio necessário. Mostra o aporte mensal que falta | P, R | Feito na Fase 3: sem data de nascimento ou sem renda desejada, o pilar fica sem nota e pede o dado |
| SAU-09 | Pilar Reservas e objetivos | 60% pela reserva de emergência alocada ÷ meta e 40% pelo valor alocado ÷ necessário dos projetos de curto prazo (até 24 meses) | P, R | Feito na Fase 3: sem meta de reserva ou sem projetos de curto prazo, a parte vale 100% |
| SAU-10 | Mensagem de projetos × poupança | "Vocês pouparão mais do que os projetos consumirão nos próximos 6 anos" | R | Feito na Fase 4: mensagem no pilar Reservas e objetivos, sem mudar a nota. Poupança = sobra mensal do plano de hoje (renda − gastos, pelas médias) × 72 meses, contra o que **ainda falta guardar** (necessário − alocado) nos projetos ativos que vencem em até 6 anos; sem projetos no prazo, a mensagem não aparece |
| SAU-11 | Ação "Falar com planejador" | Botão nas mensagens de alerta para contatar um consultor | R | Não faremos (decidido em 16/12/2026: sem o perfil "Planejador" não há para quem encaminhar) |
| SAU-12 | Cartões rápidos | Entradas e saídas do mês, saldo nas contas, total investido | P | Feito na Fase 2, menos o total investido (Fase 3) |

## 4. Lançamentos (LAN)

| ID | Funcionalidade | Detalhes | Fontes | Situação |
|---|---|---|---|---|
| LAN-01 | Indicadores do mês | Entradas, saídas e saldo disponível nas contas. A classificação neutra não entra na conta | P, R, X | Protótipo |
| LAN-02 | Meta de investimento no topo | Barra "Investido no mês: X de Y" ou o convite "Criar meta" | P, R | Protótipo |
| LAN-03 | Navegação por mês | Setas ‹ › com "Outubro de 2026". A seleção é limpa ao trocar de mês | P, R, X (uma aba por mês) | Protótipo |
| LAN-04 | Tabela | Colunas: seleção, categoria (ícone), data, estabelecimento, descrição, meio de pagamento, tag, valor (verde/vermelho com sinal) e ações | P, R, X | Protótipo |
| LAN-05 | Ordenação | Por categoria, data, estabelecimento ou valor (clique alterna crescente/decrescente) | P, R | Protótipo |
| LAN-06 | Filtros | Busca (estabelecimento, descrição, tag, categoria), classificação, meio de pagamento, tipo (entradas/saídas) e "sem categoria". Botão Limpar | P, R | Protótipo |
| LAN-07 | Aviso de sem categoria | "N lançamentos sem categoria em outubro" com o atalho Filtrar / Ver todos | P, R | Protótipo |
| LAN-08 | Seleção em massa | Selecionar todos ou um a um. Ações: categorizar, adicionar tag, excluir | P, R | Protótipo |
| LAN-09 | Categoria inline | Clicar no ícone da linha abre o seletor de categoria | P, R | Protótipo |
| LAN-10 | Aplicar aos semelhantes | Ao categorizar, oferece aplicar a mesma categoria aos outros sem categoria com o mesmo estabelecimento (ou a mesma descrição, exceto PIX/transferência) | P | Protótipo |
| LAN-11 | Tag | Uma tag livre por lançamento (ex.: Férias, 13º). Botão "+" na linha | P, R, X | Protótipo |
| LAN-12 | Novo / editar lançamento | Saída/entrada, valor, data, categoria, estabelecimento, descrição, meio de pagamento, tag. Escolher a categoria ajusta o tipo (renda → entrada; despesa ou investimento → saída) | P | Protótipo |
| LAN-13 | Repetir / parcelar | Ao criar: repetir 2, 3, 4, 5, 6, 10 ou 12 vezes por mês. Cria um lançamento por mês com "(1/n)" na descrição e ajusta o dia ao fim do mês | P | Protótipo |
| LAN-14 | Excluir | Pela linha, pelo formulário ou em massa, sempre com confirmação | P | Protótipo |
| LAN-15 | Rodapé da tabela | Quantidade de lançamentos e total exibido | P | Protótipo |
| LAN-16 | Distribuição das saídas | Rosca por categoria ou por classificação, com valor e %. Ignora entradas e neutras. Categorias da mesma classificação variam o tom da cor | P, R | Protótipo |
| LAN-17 | Importar extrato CSV | Detecta o separador (`,` ou `;`), datas `dd/mm/aaaa` ou `aaaa-mm-dd` e valor; pede a conta ou o cartão (sem nenhum cadastrado, um formulário cria a conta depois de ler o arquivo, já com o banco do extrato quando dá para saber); mostra uma prévia (quantidade e período) | P | Protótipo |
| LAN-18 | Categorização automática na importação | Usa a categoria de um lançamento anterior com a mesma descrição | P | Protótipo |
| LAN-28 | Fatura escolhida à mão | No lançamento de cartão, o campo Fatura permite pôr a compra em outro mês quando o banco a lançou lá; vale também para a 1ª parcela | Alicerce | Feito na Fase 4 |
| LAN-27 | Regras de categorização | Tela (Categorias › Regras de categorização) para criar, editar e excluir regras "contém", "começa com" e "é igual a"; a importação as aplica, valendo a mais específica | Alicerce | Feito na Fase 4 |
| LAN-19 | Engrenagem na barra de Lançamentos | Ícone de configurações ao lado de distribuição e filtro | R | Não faremos (decidido em 16/12/2026: nunca se soube o que a engrenagem faz no app de referência) |
| LAN-20 | Subcategoria no lançamento | Cada lançamento tem classificação → categoria → subcategoria (listas encadeadas na planilha) | X | Pronto (Fase 4): campo opcional no formulário, só quando a categoria tem subcategorias |
| LAN-21 | Forma de pagamento | A planilha registra a forma (ex.: "pix"), além da conta ou cartão | X | Feito: campo opcional `payment_method` no lançamento, com lista fechada ([ADR 0010](../adr/0010-modelo-de-lancamentos.md)) |
| LAN-22 | Resumo por classificação no mês | Soma das saídas por classificação e "seguindo metas" (meta − gasto) | X | Feito na Fase 4: cartão "Resumo por classificação" no fim de Lançamentos, com meta, gasto e quanto resta (meta − gasto) de cada classificação do mês; as categorias abrem ao clicar |

## 5. Categorias e classificações (CAT)

| ID | Funcionalidade | Detalhes | Fontes | Situação |
|---|---|---|---|---|
| CAT-01 | Classificações padrão | Renda · Despesas obrigatórias · Despesas não obrigatórias · Dízimo e ofertas · Empresa e autônomo · Financiamentos · Dívidas · Projetos · Investimentos · Classificação neutra. Cada uma tem cor e tipo (entrada, saída, investimento ou neutra) | P, R, X | Protótipo |
| CAT-02 | Categorias padrão | ~60 categorias com ícone e descrição, iguais às do app de referência (lista em [`banco/categorias-padrao.json`](../banco/categorias-padrao.json)) | P, R, X | Protótipo |
| CAT-03 | Regra da neutra | Fatura de cartão, transferência entre contas da família, resgate, reembolso e despesa reembolsável não contam como entrada nem saída | P, R, X | Protótipo |
| CAT-04 | Tela Categorias | Cartão por classificação, categorias com ícone, descrição e nº de lançamentos | P | Pronto (Fase 4) |
| CAT-05 | Criar / editar categoria | Nome, classificação, descrição, ícone (40 opções) e subcategorias; reordenar com Subir e Descer | P | Pronto (Fase 4) |
| CAT-06 | Excluir categoria | No protótipo, os lançamentos ficam sem categoria e a meta do plano é removida; no Alicerce a categoria **se arquiva** (some do seletor, histórico intacto) e não se exclui ([ADR 0013](../adr/0013-categorias-editaveis-e-metas-por-subcategoria.md)) | P | Pronto (Fase 4), arquivando |
| CAT-07 | Seletor de categoria | Busca por nome ou descrição, chips por classificação, lista com ícone e descrição, opção "Sem classificação" | P, R | Protótipo |
| CAT-08 | Subcategorias como cadastro | Lista própria de subcategorias por categoria (ex.: Casa → Água, Energia, Gás, Internet, TV, Telefone Ana, Telefone Davi, Condomínio, Utensílios) | X | Pronto (Fase 4) |
| CAT-09 | Criar / editar classificações | A planilha permite classificações próprias, como "Renda 1" e "Renda 2". Nome, cor e tipo (saída, entrada ou investimento; o tipo não muda depois); as padrão se renomeiam e mudam de cor | X | Pronto (Fase 4, [ADR 0013](../adr/0013-categorias-editaveis-e-metas-por-subcategoria.md), proposto) |

## 6. Plano de gastos (PLA)

| ID | Funcionalidade | Detalhes | Fontes | Situação |
|---|---|---|---|---|
| PLA-01 | Indicadores | Renda média, gastos médios, saldo do plano | P, R | Protótipo |
| PLA-02 | Gráfico renda × gastos | Barra de renda ao lado de uma barra de gastos empilhada por classificação, com legenda. Alterna entre "Atual" (médias) e "Com metas" | P, R | Feito na Fase 2: com valores nos blocos, dica e resumo em texto |
| PLA-03 | Recalcular médias | Usa os 3 meses fechados anteriores. Não altera as metas e ignora a neutra | P, R | Feito na Fase 2: com "Desfazer" no lugar da confirmação |
| PLA-04 | Aviso de saldo | "Vocês gastam R$ X (Y%) a mais do que ganham" ou "O plano sobra R$ X por mês" | P, R | Protótipo |
| PLA-05 | Reserva de emergência ideal | Meses (padrão 6) × custo essencial (obrigatórias + financiamentos + dívidas + dízimo). O número de meses é editável | P, R | Feito na Fase 2: de 1 a 36 meses (limite do banco), com a reserva recalculada enquanto digita |
| PLA-06 | Médias por classificação | Lista com média e meta somadas, e botão Editar por classificação | P | Protótipo |
| PLA-07 | Editar médias em lote | "Quanto vocês costumam gastar em {classificação}?": tabela com média e meta de cada categoria, barra proporcional e alternância Mensal/Anual que converte os valores | P, R | Protótipo |
| PLA-08 | Economia ao cumprir metas | Soma de (média − meta) quando a meta é menor, por mês e por ano | P, R | Feito na Fase 2: só categorias de gasto, como no protótipo |
| PLA-09 | Metas por categoria no período | Navegação por mês, período Mensal ou Anual (anual = gasto do ano × meta×12) | P, R | Protótipo |
| PLA-10 | Barra de progresso com marcador | Gasto do período sobre a barra, marcador na meta, nome em vermelho com ícone ⓘ quando passa da meta, "Restam R$ X" | P, R | Protótipo |
| PLA-11 | Média riscada | Média exibida riscada ao lado da barra, para comparar com a meta | R | Feito na Fase 2: riscada quando a meta é menor ([ADR 0012](../adr/0012-plano-versionado-e-metas.md)) |
| PLA-12 | Ordenação das metas | Alterna entre maior média, maior meta, maior gasto e nome | P, R | Protótipo |
| PLA-13 | Adicionar meta | Escolhe uma categoria e informa média e meta | P, R | Protótipo |
| PLA-14 | Metas no nível de subcategoria | Valor por subcategoria, somado na categoria e na classificação (ex.: Casa = água + energia + condomínio…) | X | Pronto (Fase 4, [ADR 0013](../adr/0013-categorias-editaveis-e-metas-por-subcategoria.md)): "Detalhar por subcategoria" no painel da meta; a categoria passa a valer a soma |
| PLA-15 | Valor calculado na meta | Campo aceita conta, ex.: `20*21` (marmita × dias úteis), `270*4` (consulta × semanas) | X | Feito na Fase 2: grava só o resultado ([ADR 0012](../adr/0012-plano-versionado-e-metas.md)) |
| PLA-16 | Análise meta × gasto × restante | Tabela por categoria do mês | X | Feito na Fase 4: cartão "Meta × gasto × restante" na tela Plano, por classificação e categoria, do mês ou do ano que as metas mostram; passou da meta fica negativo, com ícone e texto |

## 7. Futuro: aposentadoria e projetos (FUT)

| ID | Funcionalidade | Detalhes | Fontes | Situação |
|---|---|---|---|---|
| FUT-01 | Simulador de independência financeira | Controles deslizantes: idade de aposentadoria, renda desejada, outras fontes de renda, investimento mensal, rentabilidade real a.a. | P, R | Feito na Fase 3 |
| FUT-02 | Cálculo | Taxa mensal equivalente à real anual; capital necessário = valor presente dos saques (renda − outras fontes) até a expectativa de vida (95); aporte necessário para chegar lá partindo do total investido hoje | P, R | Feito na Fase 3 |
| FUT-03 | Gráfico de projeção | Patrimônio total projetado (área), principal investido (área) e aposentadoria ideal (linha), por idade. Marcador na idade de aposentadoria | P, R | Feito na Fase 3 |
| FUT-04 | Intervalo do gráfico | 2 anos, 5 anos, 10 anos, Máximo | P, R | Feito na Fase 3 |
| FUT-05 | Mensagem do simulador | "Vocês precisam investir R$ X/mês para chegar à aposentadoria ideal com R$ Y acumulados" | P, R | Feito na Fase 3 |
| FUT-06 | Salvar / desfazer meta | Os ajustes ficam em rascunho até "Salvar meta" | P, R | Feito na Fase 3 |
| FUT-07 | Mostrar negativos | Chave "Negativos" no gráfico, provavelmente para exibir o patrimônio abaixo de zero após o esgotamento | R | Feito na Fase 4: chave "Negativos" no gráfico; o eixo desce abaixo de zero e o resumo em texto diz em que idade o patrimônio acaba |
| FUT-08 | Configurações do simulador | Engrenagem no gráfico, provavelmente idade atual, expectativa de vida e premissas | R | Feito na Fase 3: pessoa de referência, data de nascimento e expectativa de vida |
| FUT-09 | Projetos: cadastro | Nome, tipo (categoria de Projetos), prioridade (essencial, desejo, sonho), data prevista, ativo, valor necessário, valor já alocado | P, R | Feito na Fase 3 |
| FUT-10 | Projetos: visão Prioridade | Quadro com 3 colunas, total dos ativos e nº de ativos por coluna; cartão com data, "em N meses", barra alocado/meta | P, R | Feito na Fase 3 |
| FUT-11 | Projetos: visão Tabela | Projeto, prioridade, data, meta, alocado, quanto falta por mês, ativo | P, R | Feito na Fase 3 |
| FUT-12 | Projetos: visão Resumo | Curto (até 2 anos), médio (3–4) e longo prazo (5+): total, alocado, quanto guardar por mês | P, R | Feito na Fase 3 |
| FUT-13 | Ativar / desativar projeto | Chave no cartão e na tabela. Projetos inativos não entram nos totais | P, R | Feito na Fase 3 |
| FUT-14 | Ativar / desativar coluna inteira | Chave no topo de cada prioridade (Essencial, Desejo, Sonho) | R | Feito na Fase 4: chave no alto de cada coluna da visão Prioridade; fica ligada enquanto algum projeto estiver ativo |

## 8. Patrimônio (PAT)

| ID | Funcionalidade | Detalhes | Fontes | Situação |
|---|---|---|---|---|
| PAT-01 | Investimentos por instituição | Banco – titular, data da última atualização, saldo e total | P, R | Feito na Fase 3 |
| PAT-02 | Bens | Cadastro com tipo (imóvel, veículo, outro), titular (ou família), descrição e valor estimado | P | Feito na Fase 3 |
| PAT-03 | Financiamentos e dívidas | Tipo (financiamento, empréstimo/dívida), instituição, descrição, saldo devedor, parcela mensal, parcelas restantes | P, R | Feito na Fase 3 |
| PAT-04 | Aviso de saldo zerado | Pede o saldo devedor dos itens com R$ 0,00 | P | Feito na Fase 3 |
| PAT-05 | Cartões de resumo | Ativos (investimentos + contas + bens), saldo dos financiamentos, saldo de empréstimos e dívidas, patrimônio líquido | P, R | Feito na Fase 3 |
| PAT-06 | Composição | Rosca: investimentos, saldo em conta, imóveis, veículos, outros bens | P | Feito na Fase 3 |

## 9. Investimentos (INV)

| ID | Funcionalidade | Detalhes | Fontes | Situação |
|---|---|---|---|---|
| INV-01 | Indicadores | Total investido e meta de investimento mensal (definir/alterar) | P, R | Protótipo |
| INV-02 | Progresso do mês | Investido no mês (categoria "Aplicação em investimentos") ÷ meta. Sem meta, sugere o aporte do simulador | P, R | Protótipo |
| INV-03 | Aviso de saldo não alocado | "Ainda falta alocar R$ X do saldo de investimentos nos objetivos" | P, R | Protótipo |
| INV-04 | Objetivo Reserva de emergência | Meta, valor alocado, barra vertical de liquidez diária | P, R | Protótipo |
| INV-05 | Objetivo Projetos de vida | Barras de curto (1–2 anos), médio (3–4) e longo prazo (5+); nº de projetos ativos; valor alocado | P, R | Feito na Fase 3: a meta de cada prazo é a soma dos projetos ativos |
| INV-06 | Objetivo Independência financeira | Capital necessário do simulador e % alocado | P, R | Protótipo |
| INV-07 | Distribuir meta | Dividir a meta mensal de investimento entre os objetivos, com "meta mensal" em cada cartão | R | Feito na Fase 4: "Distribuir meta" ao lado da meta mensal; a soma por objetivo não pode passar da meta; cada cartão de objetivo mostra "Meta mensal" (esquema v5, tabela `monthly_goal_shares`) |
| INV-08 | Carteira: tabela | Produto, classe, categoria, liquidez, instituição, saldo, % da carteira e objetivo (alterável na própria linha) | P, R | Protótipo |
| INV-09 | Carteira: resumo | Roscas por categoria, por classe e por objetivo | P, R | Protótipo |
| INV-10 | Cadastro de ativo | Produto; classe (CDB, LCI/LCA, título público, fundo, ações, FII, ETF, previdência, cripto, poupança, outro); categoria (renda fixa, variável, multimercado, internacional, previdência, outros); liquidez (diária, D+1, D+30, no vencimento); instituição; saldo; objetivo. Salvar atualiza a data da conta | P | Protótipo |
| INV-11 | Carteira: seleção, filtro e ordenação | Caixas de seleção, filtro e ordenação por coluna | R | Feito na Fase 4: busca por produto ou instituição, filtros por classe e objetivo, título de coluna que ordena e caixas de seleção com a soma do que foi marcado |
| INV-12 | Vínculo com a instituição | Ícone de link na coluna Instituição | R | Não faremos (decidido em 16/12/2026: nunca se soube o que o vínculo faz no app de referência) |

## 10. Proteção (PRO)

| ID | Funcionalidade | Detalhes | Fontes | Situação |
|---|---|---|---|---|
| PRO-01 | Abas Família / titular | A visão Família soma todos; a visão por titular permite configurar | P, R | Feito na Fase 3 |
| PRO-02 | Cobertura necessária | Educação e dependentes + padrão de vida (renda mensal × 12 × anos) + sucessão patrimonial | P, R | Feito na Fase 3 |
| PRO-03 | Sugestão de sucessão | ~15% da parte do patrimônio de cada titular (ITCMD, inventário, honorários) | P | Feito na Fase 3: 15% do patrimônio (ativos) dividido entre os titulares, já preenchido no campo enquanto não há valor salvo |
| PRO-04 | Cobertura atual e descoberto | Soma do capital das apólices de Vida, % coberto e valor descoberto | P, R | Feito na Fase 3: só apólices de vida contam; na aba do titular, as dele; na da família, todas |
| PRO-05 | Apólices | Seguradora, tipo (vida, saúde, auto, residencial, viagem, outro), segurado, renovação, capital segurado, prêmio mensal, total de prêmios | P, R | Feito na Fase 3: tipo em lista fechada; o segurado é um titular ou "Toda a família"; a renovação aparece na Agenda |
| PRO-06 | Cobertura atual por bloco | "Cobertura atual" em cada bloco (educação, padrão de vida, sucessão) | R | Feito na Fase 4: cada bloco mostra "Coberto R$ X (Y%)". As apólices não dizem a que bloco servem, então a cobertura atual preenche educação, padrão de vida e sucessão, nessa ordem |

## 11. Contas e cartões (CON)

| ID | Funcionalidade | Detalhes | Fontes | Situação |
|---|---|---|---|---|
| CON-01 | Resumo das contas | Total em contas correntes e total em investimentos | P, R | Protótipo |
| CON-02 | Conta | Banco, titular, saldo da conta corrente, investimentos ligados, sigla e cor do logo, data de atualização | P, R | Protótipo |
| CON-03 | Excluir conta | Os lançamentos continuam no histórico, sem meio de pagamento | P | Protótipo |
| CON-04 | Resumo dos cartões | Total utilizado de limite total e limite disponível | P, R | Protótipo |
| CON-05 | Cartão | Nome, final (4 dígitos), titular, limite, dia de fechamento, dia de vencimento, cor | P, R | Protótipo |
| CON-06 | Uso do cartão | Lançamentos do mês atual no cartão; % do limite; barra verde, amarela (> 50%) ou vermelha (> 80%) | P, R | Protótipo; no Alicerce a regra usa o que falta pagar de todas as faturas (inclusive parcelas futuras) |
| CON-07 | Variante do cartão | Platinum, Gold, Bandeirado, Company, exibida abaixo do cartão | R | Feito na Fase 4: campo opcional "Variante do cartão" e a linha "Cartão Gold" na lista (esquema v6, coluna `cards.variant`) |
| CON-08 | Fatura do cartão | Lançamentos entre dois fechamentos e pagamento da fatura como neutra | Docs de arquitetura | Feito no Alicerce (Fase 1): painel da fatura por mês, situação e pagamento neutro |

## 12. Dados e backup (DAD)

| ID | Funcionalidade | Detalhes | Fontes | Situação |
|---|---|---|---|---|
| DAD-01 | Salvamento automático | Estado salvo a cada alteração (no protótipo, `localStorage`) | P | Protótipo |
| DAD-02 | Exportar backup | Arquivo `alicerce-backup-AAAA-MM-DD.json` | P | Protótipo; no Alicerce pelo menu da família, com senha opcional no arquivo (Argon2id + AES-256-GCM, [ADR 0014](../adr/0014-backup-protegido-e-copia-automatica.md)) |
| DAD-03 | Importar backup | Valida a versão e a lista de lançamentos antes de substituir | P | Protótipo; no Alicerce (Fase 1) mostra o resumo e pede confirmação antes de substituir tudo |
| DAD-08 | Exportar lançamentos em CSV | Todos os lançamentos (sem os excluídos) para planilha, com os nomes de categoria, conta e tags | R | Feito no Alicerce (Fase 1); filtrado por período e PDF ficam para depois |
| DAD-09 | Lembrete de backup | Cartão na Início quando o último backup passou de 30 dias, com "Fazer backup agora" | R | Feito no Alicerce (Fase 4) |
| DAD-10 | Backup automático em pasta | Ao abrir o app, copia o backup (protegido pela senha do app) para a pasta escolhida a cada 7 dias | R | Feito no Alicerce (Fase 4) |
| DAD-04 | Restaurar dados de exemplo | Volta ao estado inicial, com confirmação | P | Feito no Alicerce (Fase 4, [ADR 0016](../adr/0016-dados-de-exemplo-e-dicas-de-primeiro-uso.md)) |
| DAD-05 | Dados de exemplo | 3 meses de lançamentos da família, contas, cartões, plano, projetos e investimentos | P | Feito no Alicerce (Fase 4, [ADR 0016](../adr/0016-dados-de-exemplo-e-dicas-de-primeiro-uso.md)) |
| DAD-06 | Migração de versão | Converte dados salvos com o nome antigo do projeto e atualiza as cores padrão | P | Protótipo |
| DAD-07 | Importar a planilha atual | Trazer lançamentos, metas e subcategorias de `Financeiro 2026.xlsx` | X | Feito: lançamentos pela importação de extrato (Fase 1), com um formulário para as contas identificadas na planilha (linha sem classificação com o banco em Estabelecimento e o titular em Descrição) e a escolha da conta dos demais lançamentos, e metas e subcategorias pelo botão "Importar metas da planilha" no Plano (Fase 4) |

## 13. Ideias dos dashboards de inspiração (D)

Opcionais, para avaliar depois.

| ID | Ideia |
|---|---|
| IDE-01 | Variação em relação ao mês anterior nos indicadores (ex.: "+8,5%" em entradas) |
| IDE-02 | Gráfico mensal de entradas × saídas ao longo do ano |
| IDE-03 | Taxa de poupança (quanto da renda sobrou no mês) |
| IDE-04 | Busca global de lançamentos no cabeçalho (feita como busca em tudo, Ctrl+K: [roadmap, Fase 1](../arquitetura/07-roadmap.md)) |
| IDE-05 | Exportar lançamentos em PDF ou CSV |
| IDE-06 | Seletor de intervalo de datas (ex.: janeiro a maio) |
| IDE-07 | Cartão de destaque com dica ou novidade no Início |

---

## Resumo das lacunas

Nenhuma lacuna em aberto: tudo o que existia no app de referência ou na planilha foi feito ou marcado como "Não faremos" nas tabelas acima. Os itens que estavam "A confirmar" (GER-05, LAN-19, INV-12) viraram "Não faremos" em 16/12/2026, e o FUT-08 foi feito na Fase 3.
