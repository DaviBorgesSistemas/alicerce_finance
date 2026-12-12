# ADR 0007: Docker em todos os ambientes

- **Status:** Aceito
- **Data:** 2026-12-12
- **Decidido por:** Davi

## Contexto
A hospedagem de produção ainda não foi escolhida. O ambiente de desenvolvimento deve ser fácil de reproduzir (Postgres, API, front, e-mail), e o sistema pode crescer para várias famílias.

## Decisão
Usar **Docker** no desenvolvimento, no CI e em produção:
- `compose.yaml` para desenvolvimento (db, api, web, mailpit);
- `compose.prod.yaml` para produção (proxy Caddy, api, worker, db, backup);
- imagens `alicerce-api` e `alicerce-web` publicadas no GitHub Container Registry a cada versão.

## Consequências
- Positivas: "funciona na minha máquina" = funciona em produção; a hospedagem pode ser escolhida e trocada depois (VPS, PaaS ou nuvem); onboarding com um comando.
- Negativas: Docker Desktop consome memória no Windows; é preciso aprender Compose básico.
- Detalhes em [Infraestrutura e Docker](../arquitetura/07-infraestrutura.md).
