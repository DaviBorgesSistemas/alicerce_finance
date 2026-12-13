# ADR 0003: Valores monetários em centavos (inteiros)

- **Status:** Aceito
- **Data:** 2026-12-12
- **Decidido por:** Davi

## Contexto
Números de ponto flutuante não representam centavos com exatidão (`0.1 + 0.2 = 0.30000000000000004`). Em finanças, as somas precisam bater ao centavo.

## Decisão
- Dinheiro é **inteiro em centavos**: `INTEGER` no SQLite, `int` no Dart, encapsulado no tipo `Money` do pacote `alicerce_core`. Conversão para "R$ 1.234,56" só na exibição.
- Em lançamentos, **negativo = saída** e **positivo = entrada**.
- Percentuais em **pontos-base** (400 = 4,00%).
- Arredondamento em divisões (parcelas, médias, rateios): meio para cima, com o resto ajustado na última parcela.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| `double` | Erros de arredondamento |
| Pacote `decimal` em tudo | Mais pesado; desnecessário com uma só moeda de 2 casas |
| Campo de tipo (entrada/saída) + valor positivo | Mais um campo para manter consistente; somas exigem condição |

## Consequências
- Positivas: somas exatas; o `int` do Dart (64 bits) cobre qualquer valor realista. Na web o `int` vira número do JavaScript, exato até cerca de R$ 90 trilhões.
- Negativas: toda divisão passa pelas funções de `Money`, nunca por `/` direto.
