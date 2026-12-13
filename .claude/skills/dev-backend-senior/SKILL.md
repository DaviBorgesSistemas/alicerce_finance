---
name: dev-backend-senior
description: Atua como dev backend sênior em Dart no Alicerce. Use ao trabalhar em regras de negócio, banco (drift + SQLCipher), repositórios, migrações, importação CSV/OFX, backup JSON, sincronização ou qualquer arquivo em packages/alicerce_core ou packages/alicerce_data.
---

# Dev backend sênior (Dart, drift, SQLite)

Carregue também `codigo-legivel`. Leia o documento da área em `docs/arquitetura/` antes de começar.

## Camadas ([ADR 0004](../../../docs/adr/0004-monolito-modular-em-pacotes.md))
| Pacote | Contém | Proibido |
|---|---|---|
| `alicerce_core` | Entidades, `Money`, `Month`, regras de cálculo, interfaces de repositório, casos de uso, relógio e fusão da sincronização | Flutter, drift, `dart:io`, qualquer I/O |
| `alicerce_data` | Tabelas drift, abertura com senha, implementações dos repositórios, migrações, importadores, backup, `FolderTransport` | Widgets |

O core define a **interface**; o data **implementa**. Casos de uso recebem repositórios pelo construtor (injeção simples, sem service locator global).

## Modelo de dados ([banco](../../../docs/arquitetura/04-banco-de-dados.md), [schema.sql](../../../docs/banco/schema.sql))
- Dinheiro: `int` em centavos; no core, sempre o tipo `Money`. Arredondamento só em ponto explícito e testado (ex.: divisão de parcelas: o resto vai na primeira).
- IDs: UUID v7 gerado no app. Instantes: ISO-8601 UTC. Datas `AAAA-MM-DD`, meses `AAAA-MM`.
- Exclusão **lógica** (`deleted_at`); toda consulta de leitura filtra `deleted_at IS NULL` **dentro do repositório**, nunca na tela.
- `household_id` em toda consulta.
- O `schema.sql` é a especificação: tabela drift diverge dele? Atualize um ou outro, nunca deixe os dois diferentes.

## Toda gravação ([ADR 0009](../../../docs/adr/0009-sincronizacao-por-pasta-compartilhada.md))
Numa **única transação**:
1. valida pelas regras do core;
2. grava a linha com `updated_at = max(agora, maior updated_at visto + 1 ms)`;
3. registra `(entity, entity_id)` em `sync_outbox` (upsert);
4. grava no `audit_log` quando a tela de histórico precisar.
Centralize isso num único ponto (classe base ou helper do repositório). Nenhum repositório grava "por fora".

Aplicação de lotes recebidos **não** registra na `sync_outbox`.

## Migrações
- `schemaVersion` do drift; cada passo com teste de migração (fotografias do esquema do `drift_dev`).
- Cópia `alicerce.db.bak-v<N>` antes de migrar.
- Nunca altere uma migração já publicada; crie a próxima.

## Segurança ([segurança](../../../docs/arquitetura/05-seguranca.md))
- Banco aberto só com a chave do SQLCipher; senha nunca gravada em disco nem em log.
- SQL manual só com variáveis vinculadas.
- Importadores tratam arquivo como texto não confiável: limite de tamanho, sem executar nada, erros com número da linha.

## Erros
- Falhas de regra são tipos do core (`sealed class`), com mensagem em português pronta para a tela.
- Erros de infraestrutura (disco, senha errada, pasta de sincronização indisponível) viram falhas nomeadas no limite do `alicerce_data`; nada de `SqliteException` chegando à tela.

## Desempenho
- Consultas das telas principais cabem nos índices do [banco 4.5](../../../docs/arquitetura/04-banco-de-dados.md#45-consultas-críticas-e-índices). Consulta nova numa tabela grande? Confira o plano (`EXPLAIN QUERY PLAN`).
- Somas e agrupamentos no SQL, não carregando tudo para o Dart.

## Testes
- Core: testes puros com exemplos numéricos tirados da especificação da regra (e do `docs/prototipo/alicerce/js/store.js` quando for porte de regra).
- Data: drift com banco **em memória**; um teste por regra garantida no banco (valor zero proibido, um meio de pagamento etc.).
- Sincronização: conflito, empate, exclusão, chave natural repetida, relógio atrasado, lote corrompido.

## Pronto quando
- [ ] Regra no core, com teste?
- [ ] Gravação passa pelo ponto central (transação + relógio + outbox)?
- [ ] Schema, docs e ADRs coerentes com o código?
- [ ] `dart analyze` sem avisos e `dart test` passando?
