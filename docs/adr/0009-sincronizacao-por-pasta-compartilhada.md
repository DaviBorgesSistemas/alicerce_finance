# ADR 0009: Sincronização entre computadores por pasta compartilhada, sem servidor

- **Status:** Aceito
- **Data:** 2026-12-13
- **Decidido por:** Davi

## Contexto
O servidor Serverpod não será hospedado agora ([ADR 0006](0006-esquema-pronto-para-sincronizacao.md)), mas a família precisa usar o Alicerce em **mais de um computador** com os mesmos dados. Restrições:
- custo zero, sem servidor próprio nem serviço pago;
- os dados continuam criptografados fora do computador ([ADR 0005](0005-banco-criptografado-e-senha.md));
- cada computador funciona sem internet e grava no seu próprio SQLite;
- quando o servidor chegar, o mecanismo não pode ser jogado fora.

## Decisão
Cada computador sincroniza por uma **pasta compartilhada** escolhida pela família (OneDrive, Google Drive, Dropbox, Syncthing ou até um pendrive). O serviço de nuvem só transporta arquivos; ele nunca vê dados abertos.

1. **Nunca se compartilha o `alicerce.db`.** Cada computador troca **lotes de alterações** criptografados.
2. **Cada computador escreve só na sua subpasta** (`devices/<device_id>/`) e só lê as dos outros. Dois computadores nunca gravam o mesmo arquivo, então o serviço de nuvem nunca gera "cópias em conflito".
3. **Lote = linhas inteiras alteradas** desde o último envio, no mesmo formato JSON do backup ([ADR 0008](0008-backup-por-exportacao-json.md)), criptografado com AES-256-GCM.
4. **Conflito: última gravação vence, por linha**, comparando `updated_at`. O `updated_at` segue um relógio lógico híbrido simples: `novo = max(agora, maior updated_at já visto + 1 ms)`, para que um relógio atrasado não perca gravações novas. Empate: vence o maior hash do conteúdo (todos os computadores chegam ao mesmo resultado). A versão perdedora vai para o `audit_log`, para consulta.
5. **Exclusões** viajam como qualquer alteração, pelo `deleted_at` (já previsto no ADR 0006).
6. **O segundo computador "entra" na família**, não cria outra: escolhe a pasta, digita a **senha de sincronização** e importa a foto mais recente. Assim as categorias padrão não são criadas em dobro.
7. **Transporte trocável.** A lógica (fila de saída, relógio, fusão) fica atrás de uma interface `SyncTransport`. Hoje: `FolderTransport`. Na fase do servidor: `ServerpodTransport`, com o mesmo protocolo.

Detalhes em [Arquitetura → 3.7](../arquitetura/03-arquitetura.md#37-sincronização-entre-computadores-sem-servidor).

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Colocar o `alicerce.db` dentro do OneDrive/Drive | O serviço copia o arquivo no meio de uma gravação e corrompe o SQLite; se dois computadores gravarem, um arquivo inteiro sobrescreve o outro ou vira "cópia em conflito" |
| Exportar e importar o backup JSON à mão | Substitui tudo em vez de mesclar; quem usar os dois computadores no mesmo dia perde dados |
| Banco como serviço gratuito (Supabase, Firebase, PowerSync) | Dados financeiros num terceiro, limites do plano gratuito, dependência de fornecedor; contraria "sem hospedagem agora" |
| Servidor Serverpod num computador de casa | Exige uma máquina ligada, porta aberta no roteador e manutenção; é a Fase do servidor |
| Extensão CRDT para SQLite (ex.: cr-sqlite) | Mais uma biblioteca nativa para empacotar junto com o SQLCipher no Windows (já o maior risco técnico); desnecessário para uma família |

## Consequências
- Positivas: custo zero; funciona sem internet; dados criptografados na nuvem; o protocolo é reaproveitado pelo servidor.
- Negativas:
  - a sincronização não é instantânea: depende do serviço de nuvem (normalmente segundos a poucos minutos);
  - dois computadores editando **o mesmo** lançamento antes de sincronizar: uma versão vence (a outra fica no histórico). Na mesma linha, os campos não são mesclados;
  - a família guarda mais uma senha (a de sincronização); sem ela, um computador novo não entra (o backup JSON continua valendo).
- O que precisa acontecer:
  - **desde a Fase 0**, os repositórios gravam na fila `sync_outbox` e usam o relógio lógico no `updated_at`; é barato e evita migrar depois;
  - todos os computadores precisam da mesma versão do esquema para sincronizar: lote de versão mais nova bloqueia a sincronização e pede atualização do app.
