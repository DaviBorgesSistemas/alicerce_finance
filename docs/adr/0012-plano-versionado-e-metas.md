# ADR 0012: Plano de gastos: versão por mês, contas nos campos e metas por categoria

- **Status:** Aceito
- **Data:** 2026-12-14
- **Decidido por:** Davi

## Contexto
O item "Médias e metas por categoria" da Fase 2 abre a tela Plano. A tabela `budget_entries` já guarda média e meta por categoria com `effective_month`, mas faltava dizer qual mês uma edição altera. O [roadmap](../arquitetura/07-roadmap.md#decisões-pendentes) também pedia uma resposta, antes da Fase 2, sobre aceitar contas como `20*21` nos campos de meta (PLA-15), e o [ADR 0010](0010-modelo-de-lancamentos.md) deixou as metas por subcategoria (PLA-14) para a Fase 2. A média riscada ao lado da barra (PLA-11) era uma lacuna do app de referência.

## Decisão
1. **Versão por mês, editando só o mês atual.** Salvar uma média ou uma meta grava a versão do **mês atual** (`effective_month` = mês de hoje). Ela vale desse mês em diante, até haver uma versão mais nova; os meses anteriores continuam com o valor que tinham. Meses passados aparecem na tela Plano **só para leitura**; meses futuros mostram o plano atual e, se editados, também gravam a versão do mês atual.
2. **Contas nos campos de média e meta (PLA-15).** Os campos aceitam `+ - * /` e parênteses (`20*21`, `270*4`, `(50+30)*4`). Só o **resultado**, arredondado ao centavo, é gravado; a fórmula não é guardada. Sem mudança no esquema.
3. **Metas por subcategoria (PLA-14) ficam para a Fase 4**, junto com o cadastro de subcategorias na tela Categorias. Por enquanto, a meta é por categoria. *(Feitas na Fase 4 pelo [ADR 0013](0013-categorias-editaveis-e-metas-por-subcategoria.md), com tabela própria em vez de coluna nova em `budget_entries`.)*
4. **Média riscada (PLA-11).** Quando a meta é menor que a média, a média aparece riscada ao lado da barra, mostrando a economia pretendida; sem meta menor, aparece normal.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Editar a versão do mês aberto na tela | Permite reescrever o passado sem querer; o pedido foi proteger os meses anteriores |
| Um valor só por categoria, sem histórico | Mudar a meta mudaria também a comparação dos meses passados |
| Guardar a fórmula junto com o valor | Exige coluna nova e migração; o ganho (rever a conta depois) é pequeno |
| Metas por subcategoria agora | O app ainda não cadastra subcategorias; exigiria a tela de Categorias antes |

## Consequências
- Positivas: o histórico das metas fica correto sem trabalho do usuário; a digitação fica parecida com a da planilha; o esquema não muda neste item.
- Negativas e custos: não dá para corrigir a meta de um mês passado pela tela; a conta digitada não fica guardada.
- O que precisa acontecer a partir de agora: o período anual soma as versões de cada mês do ano. A meta por subcategoria entra na Fase 4 com coluna nova em `budget_entries` e migração.
