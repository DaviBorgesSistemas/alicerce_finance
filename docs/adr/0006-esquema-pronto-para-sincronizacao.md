# ADR 0006: Esquema pronto para sincronização futura (Serverpod + PostgreSQL)

- **Status:** Aceito
- **Data:** 2026-12-12
- **Decidido por:** Davi

## Contexto
A v1 é só local, mas a fase seguinte terá um servidor **Serverpod + PostgreSQL** para sincronizar desktop, celular e web. Mudar a forma dos dados depois exigiria migrar tudo.

## Decisão
Desde a v1, toda tabela sincronizável tem:

| Coluna | Regra |
|---|---|
| `id` | **UUID v7** (texto) gerado no próprio app: dispositivos diferentes nunca colidem e a ordem é cronológica |
| `created_at`, `updated_at` | Instantes em UTC, atualizados pelo repositório a cada gravação |
| `deleted_at` | **Exclusão lógica**: a linha some das telas, mas continua existindo para a sincronização propagar a exclusão |

Também ficam preparados desde já:
- `household_id` em todas as tabelas de dados ([ADR 0007](0007-multifamilia-no-modelo.md));
- regras de negócio em `alicerce_core`, reaproveitáveis pelo servidor Serverpod ([ADR 0004](0004-monolito-modular-em-pacotes.md)).

O protocolo de sincronização (última gravação vence por linha, relógio lógico no `updated_at`, fila de saída) foi definido antes do servidor, para sincronizar computadores por pasta compartilhada: ver [ADR 0009](0009-sincronizacao-por-pasta-compartilhada.md). O servidor reaproveita o mesmo protocolo.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| IDs inteiros autoincrementais | Colidem entre dispositivos |
| Exclusão física | A sincronização não teria como saber o que foi apagado |
| Decidir tudo só na fase do servidor | Obrigaria migrar todos os dados existentes |

## Consequências
- Positivas: a chegada do servidor não muda a estrutura das tabelas.
- Negativas: consultas precisam filtrar `deleted_at IS NULL` (centralizado nos repositórios); uma limpeza periódica pode remover de vez linhas excluídas há muito tempo, depois de sincronizadas.
- Docker, PostgreSQL, login por e-mail e senha e a escolha da hospedagem entram **só na fase do servidor**.
