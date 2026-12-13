# ADR 0002: Dados locais em SQLite com drift, sem servidor na v1

- **Status:** Aceito
- **Data:** 2026-12-12 (confirmado em 2026-12-13, após avaliar o Hive CE)
- **Decidido por:** Davi

## Contexto
Na v1 não há servidor: os dados ficam no computador da família. O sistema faz muitas somas e agrupamentos (gasto por categoria no mês, médias, relatórios, faturas) e, no futuro, vai sincronizar com um PostgreSQL.

## Decisão
- Banco **SQLite** em um único arquivo local, acessado pelo **drift** (consultas tipadas, migrações versionadas, streams que atualizam a tela).
- Sem servidor, sem sincronização e sem login na v1.
- O arquivo é criptografado com SQLCipher ([ADR 0005](0005-banco-criptografado-e-senha.md)).

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Hive CE (chave-valor) | Sem linguagem de consulta: somas e relatórios seriam feitos em memória; sem relações nem migrações estruturadas; modelo diferente do PostgreSQL futuro |
| Isar / ObjectBox | Bancos de objetos: mesmos problemas de relatórios e de sincronização com um banco relacional |
| sqflite | Não roda no desktop sem adaptação e não tem consultas tipadas |
| PostgreSQL local | Exigiria instalar e manter um servidor no computador da família |

## Consequências
- Positivas: SQL para relatórios; integridade com chaves estrangeiras; transações atômicas; mesmo modelo relacional do servidor futuro.
- Negativas: geração de código (`build_runner`) no fluxo de desenvolvimento; na web, o SQLite roda em WebAssembly (avaliar na fase web).
- Preferências simples (tamanho da janela, último mês aberto) podem ficar numa tabela `settings` do próprio banco.
