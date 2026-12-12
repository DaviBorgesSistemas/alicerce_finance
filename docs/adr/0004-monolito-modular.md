# ADR 0004: Monólito modular em vez de microsserviços

- **Status:** Proposto
- **Data:** 2026-12-12

## Contexto
O projeto começa com uma família e uma pessoa desenvolvendo, mas pode crescer para várias famílias. Microsserviços trariam custo operacional (vários deploys, comunicação em rede, consistência distribuída) sem benefício nessa escala.

## Decisão
Uma única API (com um processo **worker** usando a mesma imagem Docker), organizada em **módulos de domínio** com fronteiras explícitas: identidade, família, categorias, contas, lançamentos, importação, plano, patrimônio, investimentos, futuro, proteção e saúde financeira. Um módulo só acessa outro pelo `service`, nunca pelas tabelas.

## Consequências
- Positivas: deploy simples, transações locais, refatoração fácil.
- Negativas: exige disciplina para não acoplar módulos (verificável com regras de lint de import).
- Se um módulo precisar escalar sozinho (ex.: importação ou Open Finance), ele já está isolado e pode virar um serviço próprio.
