# ADR 0003: Valores monetários em centavos (inteiros)

- **Status:** Proposto
- **Data:** 2026-12-12

## Contexto
Números de ponto flutuante não representam centavos com exatidão (`0.1 + 0.2 = 0.30000000000000004`). Em finanças, somas precisam bater ao centavo.

## Decisão
Armazenar e trafegar dinheiro como **inteiro em centavos**: `BIGINT` no banco, `number` inteiro na API (`amountCents`) e conversão para "R$ 1.234,56" só na exibição. Em lançamentos, **negativo = saída** e **positivo = entrada**. Percentuais em pontos-base (400 = 4%).

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| `NUMERIC(14,2)` no banco | Exato no banco, mas vira string ou float no JavaScript, gerando conversões espalhadas |
| Biblioteca decimal (decimal.js) em tudo | Mais pesada; desnecessária se só há uma moeda com 2 casas |
| Campo de tipo (entrada/saída) + valor positivo | Mais um campo para manter consistente; somar exige `CASE` |

## Consequências
- Positivas: somas exatas, sem dependências; `number` do JS é exato até R$ 90 trilhões.
- Negativas: cuidado nas divisões (rateios e médias) com regra de arredondamento definida em `packages/domain` (meio para cima, com ajuste do resto na última parcela).
