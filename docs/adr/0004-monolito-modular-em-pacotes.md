# ADR 0004: Monólito modular, com regras de negócio num pacote Dart separado

- **Status:** Aceito
- **Data:** 2026-12-12
- **Decidido por:** Davi

## Contexto
Uma pessoa desenvolve. As regras de cálculo (nota de saúde, aposentadoria, reserva, fatura) precisam rodar no app agora e no servidor (Serverpod) depois, sem duplicação.

## Decisão
Um único aplicativo, dividido em **três pacotes** num workspace Dart:

| Pacote | Conteúdo | Depende de |
|---|---|---|
| `alicerce_core` | Dart puro: entidades, `Money`, regras de cálculo, **interfaces** de repositório, casos de uso | nada de Flutter nem de banco |
| `alicerce_data` | drift + SQLCipher, implementações dos repositórios, importação CSV/OFX, backup JSON | `alicerce_core` |
| `alicerce_app` | Flutter: telas, tema, navegação, estado | `alicerce_core`, `alicerce_data` |

Dentro de cada pacote o código é organizado por **módulo de domínio** (família, categorias, contas, lançamentos, importação, plano, patrimônio, investimentos, futuro, proteção, saúde, agenda, relatórios, backup). Um módulo usa outro só pela interface pública, nunca pelas tabelas.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Tudo num pacote só | Regras ficariam presas ao Flutter e ao drift; o servidor não conseguiria reaproveitar |
| Um pacote por módulo | Burocracia demais para uma pessoa |

## Consequências
- Positivas: o `alicerce_core` é testável sem interface nem banco e vai inteiro para o servidor.
- Negativas: exige disciplina de dependências (verificável com regras de análise estática de import).
