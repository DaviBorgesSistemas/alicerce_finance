# 3. Arquitetura da solução

## 3.1 Contexto (v1)
```mermaid
flowchart LR
    U[Família] -->|teclado e mouse| APP[Alicerce<br/>app Flutter Windows]
    APP -->|lê e grava| DB[(alicerce.db<br/>SQLite + SQLCipher)]
    EXT[Extratos CSV/OFX<br/>do banco] -->|importar| APP
    APP -->|exportar / importar| BK[Backup JSON<br/>e CSV]
    APP <-->|lotes criptografados| SP[Pasta compartilhada<br/>OneDrive, Drive, Syncthing...]
    SP <--> APP2[Alicerce no<br/>outro computador]
```
Tudo roda no computador da família. Nada sai dele sem uma ação explícita: exportar backup ou CSV, ou **ligar a sincronização** com outros computadores (seção 3.7), que só envia dados criptografados.

## 3.2 Pacotes
Workspace Dart com três pacotes ([ADR 0004](../adr/0004-monolito-modular-em-pacotes.md)). As setas indicam dependência; o `alicerce_core` não depende de ninguém.

```mermaid
flowchart TB
    APP[alicerce_app<br/>Flutter: telas, tema, rotas, estado]
    DATA[alicerce_data<br/>drift + SQLCipher, repositórios,<br/>importação CSV/OFX, backup JSON,<br/>sincronização por pasta]
    CORE[alicerce_core<br/>Dart puro: entidades, Money,<br/>regras de cálculo, interfaces, casos de uso,<br/>relógio e fusão da sincronização]
    APP --> CORE
    APP --> DATA
    DATA --> CORE
```

| Pacote | Pode usar | Não pode usar |
|---|---|---|
| `alicerce_core` | Só Dart (`dart:core`, `collection`, `meta`, `uuid`) | Flutter, drift, `dart:io` |
| `alicerce_data` | `alicerce_core`, drift, `dart:io` | Flutter (widgets) |
| `alicerce_app` | Todos | Acesso direto às tabelas: sempre pelos repositórios |

## 3.3 Estrutura do repositório
```
finance/
├─ pubspec.yaml                  # raiz do workspace (workspace: [...])
├─ analysis_options.yaml
├─ packages/
│  ├─ alicerce_core/
│  │  ├─ lib/src/
│  │  │  ├─ shared/              # Money, Month, Uuid, Result, erros de domínio
│  │  │  ├─ familia/             # Household, Person
│  │  │  ├─ categorias/          # CategoryGroup, Category, Subcategory, regras de categorização
│  │  │  ├─ contas/              # Account, Card, cálculo do mês da fatura
│  │  │  ├─ lancamentos/         # Transaction, parcelas, transferências
│  │  │  ├─ agenda/              # previstos (recorrências), eventos da agenda, saldo projetado
│  │  │  ├─ plano/               # BudgetEntry, médias, metas, reserva de emergência
│  │  │  ├─ futuro/              # Project, simulador de aposentadoria
│  │  │  ├─ patrimonio/          # Asset, Debt, patrimônio líquido
│  │  │  ├─ investimentos/       # Investment, objetivos, alocação
│  │  │  ├─ protecao/            # necessidade de cobertura, apólices
│  │  │  ├─ saude/               # nota de saúde financeira e alertas
│  │  │  ├─ relatorios/          # período, fluxo de caixa, tendência por categoria, CSV do relatório
│  │  │  └─ sync/                # relógio lógico, regra de fusão, interface SyncTransport
│  │  └─ test/                   # testes das regras, com exemplos numéricos
│  └─ alicerce_data/
│     ├─ lib/src/
│     │  ├─ db/                  # AppDatabase (drift), tabelas, migrações, abertura com senha
│     │  ├─ repositories/        # implementações das interfaces do core
│     │  ├─ importacao/          # leitores CSV e OFX, deduplicação, perfis por banco
│     │  ├─ backup/              # exportar e importar JSON (formatVersion)
│     │  ├─ sync/                # fila de saída, FolderTransport, criptografia dos lotes, aplicação dos lotes
│     │  └─ seed/                # categorias-padrao.json
│     └─ test/
├─ apps/
│  └─ alicerce_app/
│     ├─ lib/
│     │  ├─ main.dart
│     │  ├─ app/                 # tema, rotas, shell (menu lateral, barra superior)
│     │  ├─ ui/                  # componentes: cartão, KPI, modal lateral, seletor de categoria, campo de dinheiro, medidor, rosca
│     │  └─ features/            # uma pasta por tela: inicio, lancamentos, plano, futuro, patrimonio,
│     │                          # investimentos, protecao, contas, agenda, relatorios, categorias, senha, backup, sincronizacao
│     ├─ assets/fonts/
│     ├─ windows/                # projeto nativo gerado pelo Flutter
│     └─ test/
├─ docs/                         # esta documentação
└─ prototipo/                    # referência visual (HTML)
```

## 3.4 Fluxo de uma operação
Exemplo: salvar um lançamento.

```mermaid
sequenceDiagram
    participant T as Tela (alicerce_app)
    participant C as Caso de uso (core)
    participant R as Repositório (data)
    participant D as SQLite
    T->>C: salvarLancamento(dados)
    C->>C: valida (valor ≠ 0, um meio de pagamento, mês da fatura)
    C->>R: save(transaction)
    R->>D: INSERT/UPDATE em transação (id UUID v7, updated_at)<br/>+ registro na fila sync_outbox
    D-->>R: ok
    R-->>T: stream do mês emite a lista nova
```
As telas observam **streams** do drift: quando um dado muda, todas as telas que dependem dele se atualizam sozinhas (como o `S.onChange` do protótipo).

## 3.5 Regras de cálculo
Ficam em `alicerce_core`, cobertas por testes com exemplos numéricos. Antes de implementar, cada uma ganha uma especificação com entradas e resultado esperado, a partir do `prototipo/alicerce/js/store.js`:

| Regra | Onde aparece |
|---|---|
| Nota de saúde financeira (4 pilares e nota geral) | Início |
| Mês da fatura de uma compra no cartão (fechamento, meses curtos) | Lançamentos, Contas |
| Média por categoria nos últimos meses | Plano |
| Reserva de emergência | Plano, Investimentos |
| Simulação de aposentadoria (aporte necessário, curva de patrimônio) | Futuro |
| Aporte mensal por projeto ("falta / mês") | Futuro |
| Necessidade de cobertura de seguro | Proteção |
| Previstos (recorrências ainda não lançadas no mês) | Lançamentos, Agenda |

## 3.6 Evolução: servidor e outros aparelhos
Antes do servidor, vários computadores já sincronizam por uma pasta compartilhada (seção 3.7). O servidor troca só o **transporte**: a fila de saída, o relógio e a regra de fusão continuam os mesmos.

```mermaid
flowchart LR
    W[App Windows] <-->|sincroniza| S[Serverpod]
    M[App celular] <-->|sincroniza| S
    B[App web] <-->|sincroniza| S
    S --> P[(PostgreSQL)]
    S -. usa .-> CORE[alicerce_core]
```
- Cada aparelho mantém seu SQLite local e continua funcionando sem internet.
- Como os IDs nascem no aparelho e toda linha tem `updated_at` e `deleted_at`, a sincronização envia e recebe só o que mudou desde a última vez ([ADR 0006](../adr/0006-esquema-pronto-para-sincronizacao.md)).
- O servidor reaproveita `alicerce_core` para validar e calcular.
- O protocolo é o da seção 3.7 (`ServerpodTransport` no lugar de `FolderTransport`); autenticação e hospedagem são decididas no início dessa fase.

## 3.7 Sincronização entre computadores (sem servidor)
**Aceito** ([ADR 0009](../adr/0009-sincronizacao-por-pasta-compartilhada.md)). Permite usar o Alicerce em mais de um computador sem hospedar nada: os computadores trocam arquivos por uma pasta que a família já sincroniza (OneDrive, Google Drive, Dropbox, Syncthing ou pendrive).

```mermaid
flowchart LR
    subgraph A[Computador A]
        DA[(alicerce.db)] --> OA[sync_outbox]
    end
    subgraph B[Computador B]
        DB[(alicerce.db)] --> OB[sync_outbox]
    end
    OA -->|grava lotes| FA[devices/A/]
    OB -->|grava lotes| FB[devices/B/]
    FA -->|lê e mescla| DB
    FB -->|lê e mescla| DA
    subgraph P[Pasta compartilhada]
        FA
        FB
    end
```

### Estrutura da pasta
```
<pasta escolhida>\alicerce-sync\
├─ household.json            # id da família, versão do formato, chave de sincronização
│                            # protegida pela senha de sincronização (sal e parâmetros do Argon2id)
└─ devices\
   └─ <device_id>\           # cada computador escreve SÓ na própria subpasta
      ├─ device.json         # nome ("Notebook da Ana"), versão do app e do esquema,
      │                      # último lote lido de cada outro computador
      ├─ changes\000001.alc  # lotes de alterações (criptografados)
      └─ snapshots\000120.alc# foto completa periódica (criptografada)
```
O `alicerce.db` **nunca** vai para a pasta: serviços de nuvem copiam arquivos no meio de uma gravação e corrompem o SQLite.

### Como uma alteração viaja
1. **Gravação local.** O repositório grava a linha com `updated_at` do relógio lógico e registra `(tabela, id)` na fila `sync_outbox`, na mesma transação.
2. **Envio.** O app lê as linhas atuais apontadas pela fila (várias edições da mesma linha viram uma), monta um lote JSON (mesmo formato do backup), criptografa, grava como `.tmp` e renomeia para `<seq>.alc`. Só então limpa a fila.
3. **Recebimento.** Para cada outro computador, o app lê os lotes com número maior que o último aplicado (`sync_peers.last_seq`). Arquivo incompleto ou com autenticação inválida é ignorado e tentado de novo depois.
4. **Fusão**, numa transação, com as chaves estrangeiras verificadas só no final (`PRAGMA defer_foreign_keys`):
   - linha nova: insere;
   - linha existente: fica a de maior `updated_at`; empate, maior hash do conteúdo; a versão perdedora vai para o `audit_log`;
   - exclusão: é só uma linha com `deleted_at` preenchido;
   - **chave natural repetida** (ex.: a mesma tag "viagem" criada nos dois computadores, a meta da mesma categoria e mês, o mesmo `external_id` importado de um OFX nos dois): fica a linha de menor UUID v7 (a mais antiga), a outra recebe `deleted_at` e as referências passam para a que ficou. Todos os computadores aplicam a mesma regra e chegam ao mesmo resultado.
   - O que chega pela sincronização **não** entra na `sync_outbox`: cada computador envia só o que ele mesmo gravou.
5. **Telas.** Os streams do drift atualizam as telas abertas sozinhos.

### Relógio lógico
Relógios de computadores diferem. Para que um relógio atrasado não perca a disputa contra uma gravação antiga, o `updated_at` segue: `novo = max(agora, maior updated_at já visto + 1 ms)`. O "maior visto" inclui o que chegou nos lotes. O formato da coluna não muda (ISO-8601 UTC).

### Quando sincroniza
- ao abrir o app (depois da senha) e ao fechar;
- a cada 5 minutos com o app aberto, se houver algo na fila ou arquivos novos na pasta;
- botão **Sincronizar agora** e indicador na barra superior ("Sincronizado há 2 min", "3 alterações a enviar", "Pasta indisponível").

### Entrar com um computador novo
1. No primeiro computador: **Configurações → Sincronização → Ativar**, escolher a pasta e criar a senha de sincronização. O app gera uma **chave aleatória de 256 bits**, guarda no banco (protegida pelo SQLCipher) e grava em `household.json` uma cópia cifrada com a senha de sincronização. Em seguida grava uma foto completa.
2. No computador novo, na primeira execução: **Entrar numa família existente**, criar a senha local do app, escolher a pasta e digitar a senha de sincronização. O app importa a foto mais recente e aplica os lotes seguintes. Nenhuma categoria padrão é criada.
3. Cada computador tem sua **própria senha local** (SQLCipher); só a senha de sincronização é comum.

### Fotos e limpeza
- Cada computador grava uma foto completa a cada 500 lotes ou 30 dias. Ela serve para um computador novo entrar sem ler todo o histórico.
- Cada computador apaga os **próprios** lotes antigos quando todos os outros (`device.json`) já os leram. Um computador que ficou meses desligado e encontra lotes apagados recomeça pela foto mais recente, mesclando pela mesma regra.
- Um computador pode ser removido da família (sai da lista e seus lotes deixam de ser esperados).

### Versões diferentes do app
Cada lote leva `formatVersion` e `schemaVersion`. Lote de versão **mais nova** que a do app: a sincronização para e pede atualização (nada é perdido; os lotes esperam). Lote de versão mais antiga: convertido pelos mesmos conversores do backup JSON.

### Limites conhecidos
- Não é tempo real: depende do serviço de nuvem.
- A fusão é por linha, não por campo: se duas pessoas editarem o mesmo lançamento antes de sincronizar, uma edição vence e a outra fica no histórico.
- Sem a senha de sincronização, um computador novo não entra (o backup JSON continua sendo a recuperação).
