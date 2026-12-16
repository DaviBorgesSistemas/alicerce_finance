# ADR 0013: Categorias editáveis, classificações próprias e metas por subcategoria

- **Status:** Proposto
- **Data:** 2026-12-16
- **Decidido por:** a confirmar com o Davi (o item da Fase 4 do [roadmap](../arquitetura/07-roadmap.md) pede a tela Categorias com classificações próprias, subcategorias e metas por subcategoria; os detalhes abaixo são a proposta de implementação)

## Contexto
A tela Categorias é o último item de cadastro que faltava. Três decisões anteriores ficaram esperando por ela:
- o [ADR 0010](0010-modelo-de-lancamentos.md) disse que o usuário **não** cria classificações (o "Renda 1 / Renda 2" da planilha seria resolvido pelo titular no lançamento), mas o roadmap da Fase 4 pede "classificações próprias" (CAT-09);
- o mesmo ADR deixou as subcategorias como cadastro opcional por categoria (CAT-08, LAN-20) e as metas por subcategoria (PLA-14) para a tela Categorias;
- o [ADR 0012](0012-plano-versionado-e-metas.md) previu "coluna nova em `budget_entries`" para PLA-14.

Além disso, as cores padrão das classificações (vindas do protótipo) reprovam no validador de daltonismo da skill `dataviz`: no gráfico do Plano, as classificações vizinhas ficam com ΔE de 6,1 a 6,9, abaixo do mínimo de 15 para visão normal.

## Decisão
1. **Classificações próprias (CAT-09).** A família cria classificações com nome, cor e **tipo** (saída, entrada ou investimento). O tipo é escolhido ao criar e **não muda depois**, para os totais dos meses passados não mudarem sozinhos. A classificação neutra é reservada ao app e não recebe categorias novas. As padrão podem ser renomeadas e mudar de cor, mas não se excluem; as próprias só se excluem quando estão vazias (com "Desfazer"). Isso **substitui o item 4 do ADR 0010** na parte "o usuário não cria classificações"; a renda por titular no lançamento continua valendo.
2. **Arquivar em vez de excluir (CAT-06).** O protótipo exclui a categoria e deixa os lançamentos sem categoria; no Alicerce a categoria se **arquiva** (some do seletor, os lançamentos e o histórico continuam intactos) e se desarquiva. Não há exclusão de categoria nem de subcategoria. As quatro categorias que o app usa sozinho (`transf`, `fatura`, `aplicacao`, `resgate`) **não mudam de classificação nem se arquivam**.
3. **Ordem.** Classificações, categorias dentro da classificação e subcategorias dentro da categoria se reordenam com "Subir" e "Descer" (menu de cada item), por teclado e mouse; a ordem vale em todo o app (seletor, Plano, relatórios). Nome único (sem diferenciar acento e maiúsculas): entre classificações, entre todas as categorias da família e entre as subcategorias da mesma categoria.
4. **Subcategorias no lançamento.** O formulário de lançamento ganha o campo opcional "Subcategoria", que só aparece quando a categoria tem subcategorias.
5. **Metas por subcategoria (PLA-14).** Nova tabela `subcategory_budget_entries` (esquema **v4**), com a mesma forma de `budget_entries`: média e meta por subcategoria, versionadas por mês (ADR 0012: só se edita o mês atual). Quando uma categoria tem valores por subcategoria, a linha dela em `budget_entries` passa a ser a **soma** das subcategorias, gravada na mesma transação; por isso Plano, saúde financeira e relatórios continuam lendo só `budget_entries`, sem mudança. No Plano, "Detalhar por subcategoria" no painel da categoria mostra média, meta e gasto do mês de cada subcategoria e o total; zerar todas volta ao valor único. Categoria que vem das subcategorias aparece só para leitura na edição em lote por classificação e **fica de fora do "Recalcular médias"**.
6. **Cores padrão (CAT-01).** As oito classificações de gasto e investimento passam para a paleta categórica validada da skill `dataviz`, na ordem em que aparecem empilhadas no gráfico do Plano: Despesas obrigatórias `#257de0`, não obrigatórias `#f47230`, Dízimo `#00b894`, Empresa `#f2a600`, Financiamentos `#ee7fac`, Dívidas `#008a17`, Projetos `#6a4ce2`, Investimentos `#ec4647`. Renda (`#8cc63f`) e neutra (`#9aa39e`) ficam como eram. A migração para o esquema 4 troca a cor **só** de quem ainda tem a cor antiga. A tela oferece as mesmas cores (mais lima e cinza) para as classificações próprias.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Coluna `subcategory_id` em `budget_entries` (como previa o ADR 0012) | Todas as consultas do plano somam `budget_entries` por categoria; linhas de subcategoria na mesma tabela contariam em dobro ou exigiriam filtrar em cada uma. A tabela própria deixa o resto intacto |
| Meta da categoria **e** das subcategorias, independentes | A família teria dois números que podem divergir; a soma é o que o inventário pede ("somado na categoria e na classificação") |
| Excluir categoria como no protótipo | Faz os lançamentos perderem a categoria e apaga a meta; arquivar resolve o que o usuário quer (tirar da lista) sem perder histórico |
| Tipo da classificação editável | Trocar saída por entrada reescreve os totais de todos os meses passados |
| Ordenar arrastando | Não funciona por teclado nem em leitor de tela; "Subir/Descer" no menu serve aos dois |
| Manter as cores do protótipo e só escrever o valor nos gráficos | Era o estado anterior (decidido em 14/12/2026 até a tela Categorias); a paleta validada resolve na origem |

## Consequências
- Positivas: o cadastro fica completo e editável; PLA-14 entra sem mudar nenhuma consulta existente; as cores passam no validador (CVD e visão normal, vizinhas no gráfico de barras empilhadas).
- Negativas e custos: esquema v4 (tabela nova e troca de cores em dados existentes); a meta da categoria com subcategorias só muda pelas subcategorias; o "Recalcular médias" não mexe nessas categorias; **Investimentos fica vermelho e Dívidas verde**: as combinações que testei com Dívidas em vermelho ou Investimentos em verde (Despesas obrigatórias sempre azul, as outras em todas as ordens) reprovaram no validador para barras empilhadas na ordem do plano, e a ordem da paleta de referência passa; o nome e o valor continuam escritos em todo gráfico; a categoria renomeada ou movida muda nos lançamentos antigos (é o mesmo registro).
- O que precisa acontecer a partir de agora: o importador do backup do protótipo ainda traz as cores antigas das classificações (a família pode trocá-las na tela Categorias); a mesma tela deve ganhar, na Fase 4, o vínculo com a tela de regras de categorização.
