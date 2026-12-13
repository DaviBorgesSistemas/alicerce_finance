# Alicerce · protótipo v2

Mesmas telas, funções e posição dos elementos do v1 (`../prototipo/`). O que muda é o desenho dos componentes, para o Alicerce ter identidade própria e não parecer uma cópia do app de referência:

- Fontes Manrope (texto) e Sora (números e títulos)
- Menu lateral flutuante com cantos arredondados e subtítulo em cada tela
- Ícones de categoria em blocos quadrados (antes eram círculos)
- Nota de saúde em arco de traços; os 4 pilares viraram mini cartões com nota e barra
- Faixas e pilares renomeados: Crítico, Em risco, Atenção, Saudável, Excelente · Controle do mês, Solidez patrimonial, Rumo à independência, Reservas e objetivos
- Valores com R$ e centavos menores e variação em relação ao mês anterior
- Formulários abrem num painel lateral; confirmações continuam no centro
- Seletor de categoria com as classificações em coluna à esquerda
- Tabelas com cabeçalho claro, controles em trilho, tags com #, avisos no canto superior direito
- Objetivos de investimento em barras horizontais; média do plano em selo (sem risco)

## Complementos do v2 (dez/2026)
Funções que faltavam em relação aos apps de referência do mercado:

- **Busca global** (`Ctrl+K` ou `/`): telas, ações, categorias, contas, cartões e lançamentos de todos os meses
- **Atalhos**: `N` novo lançamento · `T` transferência · `G` + letra para trocar de tela · `?` ajuda
- **Sino de alertas** com painel: sem categoria, metas estouradas, cartão acima de 80% do limite, vencimentos em 7 dias, saldos desatualizados
- **Agenda** (tela nova): calendário do mês, vencimentos de fatura, parcelas de dívidas, renovações de seguro, prazos de projetos e recorrências previstas; saldo projetado no fim do mês
- **Relatórios** (tela nova): fluxo de caixa mês a mês, taxa de poupança, tendência por categoria com minigráfico, gastos por tag, exportação CSV
- **Início**: próximos vencimentos, últimos lançamentos e metas do mês
- **Lançamentos**: filtro por categoria, exportar CSV, duplicar, transferência no formulário, "Previstos" (recorrências ainda não lançadas, com "Lançar"/"Lançar todos")
- **Contas e cartões**: fatura por ciclo (fechamento/vencimento, status, por categoria), registrar pagamento da fatura, transferência entre contas, atualizar saldo, ver extrato
- **Patrimônio**: evolução do patrimônio líquido (6/12/24 meses) e dia de vencimento das dívidas
- **Investimentos**: aporte, resgate e atualização de rendimento por ativo (opcionalmente lança no extrato e ajusta a conta)
- **Categorias**: editar nome e cor das classificações
- Menu do usuário: exportar todos os lançamentos em CSV e atalhos de teclado

Regras novas:
- **Fatura aberta** = lançamentos no cartão desde o último fechamento (antes era o mês civil).
- **Recorrência prevista** = mesmo estabelecimento, descrição e meio de pagamento nos 2 meses anteriores e ainda ausente no mês. Valor = média dos dois.
- **Evolução do patrimônio**: cada gravação salva uma fotografia do mês; meses sem fotografia são estimados voltando o resultado (entradas − saídas) dos meses seguintes.
- As notas de saúde ficam sempre entre 0 e 100.

---

# Base herdada do v1

Protótipo navegável em HTML, CSS e JavaScript puro. Não precisa de servidor nem de build.

## Como abrir
Dê dois cliques em `index.html` (ou arraste o arquivo para o Chrome ou Edge).

Os dados ficam salvos no `localStorage` do navegador. No menu do usuário (canto superior direito):
- **Exportar backup**: baixa um arquivo `.json`
- **Importar backup**: carrega um `.json`
- **Restaurar dados de exemplo**: volta ao estado inicial

## Telas
| Tela | O que faz |
|---|---|
| Início | Nota de saúde financeira (0–100) com 4 pilares e alertas acionáveis |
| Lançamentos | Extrato mensal: filtros, ordenação, seleção em massa, seletor de categoria, tags, parcelas/recorrência, gráfico de distribuição e importação de CSV |
| Plano | Renda × gastos médios, metas por categoria com progresso do mês ou do ano, edição de médias por classificação e recálculo pelos últimos 3 meses |
| Futuro | Simulador de aposentadoria (idade, renda, aportes, rentabilidade) e projetos por prioridade, em tabela ou resumo por prazo |
| Patrimônio | Investimentos por instituição, bens, financiamentos e dívidas, patrimônio líquido |
| Investimentos | Reserva de emergência, projetos de vida, independência financeira e carteira com objetivo por ativo |
| Proteção | Cobertura necessária por titular (educação, padrão de vida, sucessão) e apólices |
| Contas e cartões | Saldos, limites, faturas por ciclo, pagamento de fatura e transferências |
| Agenda | Calendário com lançamentos, vencimentos e recorrências previstas |
| Relatórios | Fluxo de caixa, tendência por categoria, tags |
| Categorias | Criar, editar e excluir categorias e trocar a classificação |

## Estrutura
```
index.html
css/styles.css
js/icons.js       ícones SVG
js/utils.js       formatação BRL, datas, máscara de moeda
js/data.js        classificações, categorias padrão e dados de exemplo
js/store.js       estado, persistência e cálculos (plano, reserva, aposentadoria, notas)
js/ui.js          modal, toast, seletor de categoria, formulários, gráficos
js/pages/*.js     uma tela por arquivo
js/app.js         roteador (#/rota) e menu
```

## Regras de cálculo (ajustáveis em `js/store.js`)
- **Entradas e saídas** ignoram a *Classificação neutra* (fatura de cartão, transferências, resgates).
- **Reserva de emergência** = meses (padrão 6) × (obrigatórias + financiamentos + dívidas + dízimo).
- **Aposentadoria**: rentabilidade real mensal, saque até a expectativa de vida (95 anos).
- **Uso do cartão** = lançamentos do mês atual feitos naquele cartão.
