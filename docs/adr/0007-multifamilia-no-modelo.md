# ADR 0007: Modelo de dados pronto para várias famílias

- **Status:** Aceito
- **Data:** 2026-12-12
- **Decidido por:** Davi

## Contexto
O sistema começa para uma família, mas pode atender outras e, talvez, ser vendido. Acrescentar o conceito de família depois exigiria migrar todos os dados.

## Decisão
- Toda tabela de dados tem `household_id`, que referencia `households`.
- Na v1 o banco local tem **uma família**; os repositórios sempre filtram por ela.
- No servidor futuro, o isolamento entre famílias ganha barreiras no PostgreSQL (Row Level Security e chaves estrangeiras compostas), além do filtro na aplicação.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Sem `household_id` na v1 | Barato agora, caro depois: toda tabela e consulta precisaria mudar |
| Um arquivo de banco por família | Funciona no local, mas não corresponde ao modelo do servidor |

## Consequências
- Positivas: dados locais sobem para o servidor sem conversão.
- Negativas: uma coluna a mais em cada tabela e em cada índice.
- No servidor, testes automatizados de isolamento entre famílias serão obrigatórios.
