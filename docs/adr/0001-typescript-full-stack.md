# ADR 0001: TypeScript no front e no back

- **Status:** Aceito
- **Data:** 2026-12-12
- **Decidido por:** Davi

## Contexto
O sistema tem regras de cálculo (nota de saúde financeira, aposentadoria, reserva, ciclo de fatura) que precisam rodar no servidor, como fonte da verdade, e no navegador, para simulações instantâneas como os sliders da tela Futuro. O protótipo já está em JavaScript, e o projeto deve ser mantível por uma pessoa.

## Decisão
Usar **TypeScript** em todo o sistema: **React + Vite** no front-end e **Node.js 22 + Fastify** no back-end, em um monorepo pnpm com pacotes compartilhados (`packages/domain` e `packages/contracts`).

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Angular/Ionic + Node | Viável, mas a escolha foi React |
| C# (.NET) ou Python no back | Duas linguagens; regras de domínio duplicadas entre front e back |
| JavaScript sem tipos | Perde a segurança de tipos em cálculos financeiros e nos contratos da API |

## Consequências
- Positivas: um schema Zod valida a API e o formulário; as funções de domínio são testadas uma vez e usadas nos dois lados.
- Negativas: Node não é o mais rápido para processamento pesado (irrelevante neste volume).
- A partir de agora: `tsc --strict` obrigatório no CI.
