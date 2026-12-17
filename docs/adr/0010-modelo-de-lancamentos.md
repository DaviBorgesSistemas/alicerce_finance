# ADR 0010: Modelo dos lançamentos: fatura, subcategorias, forma de pagamento e renda por titular

- **Status:** Aceito
- **Data:** 2026-12-13
- **Decidido por:** Davi

## Contexto
O [roadmap](../arquitetura/07-roadmap.md#decisões-pendentes) listava decisões que precisavam de resposta antes da Fase 1, porque mudam o banco ou o escopo dos lançamentos. Elas vêm de lacunas do [inventário](../produto/funcionalidades.md): a planilha `Financeiro 2026.xlsx` tem subcategorias, forma de pagamento e renda separada por pessoa, e o protótipo não tem; a fatura do cartão estava só nos documentos de arquitetura.

## Decisão
1. **Fatura do cartão (CON-08).** Cada lançamento de cartão guarda o **mês da fatura** (`transactions.statement_month`), calculado pela data da compra e pelo dia de fechamento do cartão, e que pode ser ajustado à mão. A fatura recebe o nome do mês do **vencimento**, como nos bancos: com fechamento dia 5 e vencimento dia 15, uma compra de 10/12 entra na fatura de janeiro. A compra feita no próprio dia do fechamento ainda entra na fatura que fecha naquele dia. Em meses curtos, o dia cai no último dia do mês. O **pagamento da fatura** é um lançamento **neutro** na conta que paga, para o gasto não contar duas vezes. A regra está em `alicerce_core` (`BillingDays`, `StatementCycle`). *(Dezembro de 2026: quando o extrato do cartão informa a fatura (o período, no OFX; o vencimento no nome do arquivo, no CSV do Nubank), vale o que o banco diz, inclusive para a compra do dia do fechamento, que o Nubank põe na fatura seguinte; importar o arquivo de novo corrige os lançamentos que estavam em outra fatura. Ver `placeOnCardStatements`.)*
2. **Subcategorias (CAT-08, LAN-20).** Viram cadastro próprio por categoria (a tabela `subcategories` já existe). No lançamento, a subcategoria é **opcional**. Metas no nível da subcategoria (PLA-14) ficam para a Fase 2, com o Plano.
3. **Forma de pagamento (LAN-21).** Campo **opcional** no lançamento, com lista fechada: pix, débito, crédito, boleto, dinheiro, transferência, outro. Nova coluna `transactions.payment_method`.
4. **Renda por pessoa (FAM-05, CAT-09).** A renda continua numa classificação só; o lançamento pode apontar para o **titular** (nova coluna `transactions.person_id`), e os relatórios separam por pessoa. O usuário **não** cria classificações novas. *(Em 16/12/2026, o [ADR 0013](0013-categorias-editaveis-e-metas-por-subcategoria.md) propôs liberar classificações próprias na tela Categorias; a renda por titular no lançamento continua valendo.)*

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Gasto do cartão pela data da compra, sem fatura | Não mostra o total de cada fatura nem quando ela vence |
| Mês da fatura pelo mês do fechamento | Os bancos chamam a fatura pelo mês do vencimento; a família confere assim |
| Subcategoria obrigatória, como na planilha | Atrasa o cadastro do dia a dia; importações de extrato não trazem subcategoria |
| Forma de pagamento só como tag | Tag é livre; a forma precisa de lista fechada para filtros e relatórios |
| Classificações criadas pelo usuário ("Renda 1", "Renda 2") | Multiplica classificações e complica a nota de saúde e o plano; o titular no lançamento resolve a separação |

## Consequências
- Positivas: o total de cada fatura e o uso do limite saem direto do banco (índice `transactions_card_statement_idx`); a renda por pessoa não muda as classificações padrão.
- Negativas e custos: duas colunas novas em `transactions` (migração do esquema); o mês da fatura gravado precisa ser recalculado se o dia de fechamento do cartão mudar (só para faturas ainda abertas).
- O que precisa acontecer a partir de agora: no item "Lançamentos" da Fase 1, acrescentar `payment_method` e `person_id` ao [`schema.sql`](../banco/schema.sql) com a migração para a versão 2 do esquema; cadastro de subcategorias junto da tela de Categorias; fatura e pagamento no item "Fatura do cartão".
