# Alicerce · protótipo do sistema financeiro da família

Protótipo navegável em HTML, CSS e JavaScript puro. Não precisa de servidor nem de build.

> **Uso interno.** O visual desta versão imita o app de referência (menu branco, fundo cinza, botões retangulares) para servir de comparação. Não hospedar nem publicar. A versão com identidade própria é a [v2](../prototipo-v2/).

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
| Contas e cartões | Saldos, limites e uso dos cartões no mês |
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
