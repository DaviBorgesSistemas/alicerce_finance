# 3. Arquitetura da solução

Estilo: **monólito modular** ([ADR 0004](../adr/0004-monolito-modular.md)). É uma API única, dividida em módulos de domínio com fronteiras claras, que atende uma SPA/PWA, e usa um banco PostgreSQL.

## 3.1 Contexto (C4 nível 1)
```mermaid
flowchart LR
    titular([Titular da família<br/>navegador ou celular])
    planejador([Planejador convidado<br/>somente leitura · futuro])
    alicerce[["Alicerce<br/>sistema de finanças da família"]]
    banco[(Bancos<br/>arquivos CSV/OFX)]
    email[Serviço de e-mail<br/>convites, redefinir senha]
    openfin[Open Finance<br/>agregador · fase 4]

    titular -- usa --> alicerce
    planejador -. consulta .-> alicerce
    banco -- extratos exportados manualmente --> titular
    alicerce -- envia e-mails --> email
    alicerce -. importa transações .-> openfin
```

## 3.2 Containers (C4 nível 2): cada caixa é um container Docker
```mermaid
flowchart TB
    user([Usuário])
    subgraph host["Servidor com Docker (docker compose)"]
        proxy["proxy<br/>Caddy<br/>HTTPS + arquivos do PWA"]
        api["api<br/>Node.js + Fastify<br/>REST / JSON"]
        worker["worker<br/>mesma imagem da api<br/>importações, recorrências"]
        db[("db<br/>PostgreSQL 16<br/>volume persistente")]
        backup["backup<br/>pg_dump agendado"]
    end
    storage[("Armazenamento externo<br/>backups criptografados")]
    user -- HTTPS 443 --> proxy
    proxy -- "/api → api:3000" --> api
    api -- SQL via Prisma --> db
    worker -- SQL + fila pg-boss --> db
    backup -- pg_dump --> db
    backup -- envia --> storage
```

| Container | Imagem | Porta interna | Observação |
|---|---|---|---|
| `proxy` | `alicerce-web` (Caddy + build do React) | 80/443 expostas | Única porta aberta para a internet |
| `api` | `alicerce-api` | 3000 | Sem estado: pode ter várias réplicas |
| `worker` | `alicerce-api` (comando `node dist/worker.js`) | — | Mesma imagem, outro processo |
| `db` | `postgres:16-alpine` | 5432 (só na rede interna) | Volume `pgdata` |
| `backup` | `prodrigestivill/postgres-backup-local` ou script próprio | — | Diário, com retenção |

- **Web** e **API** ficam no mesmo domínio (`app.exemplo.com` e `app.exemplo.com/api`). Isso permite cookie `SameSite=Strict` e dispensa CORS.
- Detalhes do Compose, Dockerfiles e ambientes em [Infraestrutura e Docker](07-infraestrutura.md).

## 3.3 Módulos de domínio (C4 nível 3, dentro da API)
```mermaid
flowchart LR
    subgraph API
        auth[identidade<br/>usuários, sessões, convites]
        fam[família<br/>household, pessoas, configurações]
        cat[categorias<br/>classificações, categorias, subcategorias, regras]
        cont[contas<br/>contas, cartões, faturas]
        lanc[lançamentos<br/>CRUD, parcelas, recorrências, tags]
        imp[importação<br/>CSV/OFX, deduplicação, autocategorização]
        plano[plano<br/>médias e metas mensais]
        pat[patrimônio<br/>bens, dívidas]
        inv[investimentos<br/>carteira, objetivos, histórico]
        fut[futuro<br/>projetos, aposentadoria]
        prot[proteção<br/>necessidades, apólices]
        saude[saúde financeira<br/>notas e alertas · somente leitura]
    end
    imp --> lanc
    imp --> cat
    lanc --> cat
    lanc --> cont
    plano --> cat
    saude --> plano & pat & inv & fut & lanc
    inv --> cont
```

Regras dos módulos:
1. Cada módulo tem `routes.ts` (HTTP), `service.ts` (regras), `repository.ts` (Prisma) e `schemas.ts` (Zod, reexportados de `packages/contracts`).
2. Um módulo **não acessa as tabelas de outro**: chama o `service` dele.
3. Cálculos puros (nota de saúde, aposentadoria, reserva, ciclo de fatura) ficam em `packages/domain` e têm testes unitários.
4. Toda consulta recebe `householdId` do contexto da sessão, nunca do corpo da requisição.

## 3.4 Estrutura do repositório
```
finance/
├─ apps/
│  ├─ web/                    # React + Vite (PWA)
│  │  ├─ src/
│  │  │  ├─ pages/            # inicio, lancamentos, plano, futuro, patrimonio, ...
│  │  │  ├─ components/       # CategoryPicker, Gauge, Donut, MoneyInput, Modal...
│  │  │  ├─ api/              # hooks TanStack Query por recurso
│  │  │  └─ styles/tokens.css # tokens herdados do protótipo
│  │  └─ vite.config.ts
│  └─ api/                    # Fastify
│     ├─ src/
│     │  ├─ modules/<modulo>/{routes,service,repository}.ts
│     │  ├─ plugins/          # auth, household-context, error-handler, rate-limit
│     │  ├─ jobs/             # importacao, recorrencias, backup
│     │  ├─ server.ts
│     │  └─ worker.ts
│     └─ prisma/
│        ├─ schema.prisma
│        └─ migrations/
├─ packages/
│  ├─ domain/                 # regras puras + testes
│  └─ contracts/              # schemas Zod compartilhados
├─ docs/                      # esta documentação
├─ prototipo/                 # protótipo HTML (referência visual)
├─ docker/
│  ├─ api.Dockerfile          # build multi-stage da API/worker
│  ├─ web.Dockerfile          # build do React + Caddy
│  └─ Caddyfile
├─ compose.yaml               # desenvolvimento: db, api, web, mailpit
├─ compose.prod.yaml          # produção: proxy, api, worker, db, backup
├─ .env.example
└─ .github/workflows/ci.yml
```

## 3.5 Fluxos principais

### Importação de extrato
```mermaid
sequenceDiagram
    actor U as Usuário
    participant W as Web
    participant A as API
    participant J as Worker
    participant D as PostgreSQL
    U->>W: envia arquivo CSV/OFX e escolhe conta ou cartão
    W->>A: POST /imports (multipart)
    A->>D: cria import_batch (status=pendente) e enfileira job
    A-->>W: 202 Accepted {importId}
    J->>D: lê o job
    J->>J: interpreta o arquivo e normaliza datas e valores
    J->>D: deduplica por (conta, external_id) ou hash(data, valor, descrição)
    J->>D: aplica regras de categorização
    J->>D: insere lançamentos e marca o lote como concluído
    W->>A: GET /imports/{id} (polling)
    A-->>W: {status, inseridos, duplicados, sem_categoria}
    W-->>U: "42 importados, 3 duplicados ignorados, 5 sem categoria"
```

### Categorização com aprendizado
1. O usuário escolhe uma categoria para um lançamento.
2. A API procura outros lançamentos **sem categoria** com o mesmo estabelecimento ou descrição normalizada e devolve a quantidade.
3. Se o usuário aceitar aplicar aos semelhantes, a API atualiza os lançamentos e cria ou atualiza uma `categorization_rule`.
4. Importações futuras aplicam essa regra automaticamente.

### Cartão de crédito e fatura
- O lançamento no cartão guarda `card_id` e `statement_month` (mês da fatura), calculado por `packages/domain` a partir do **dia de fechamento**.
- O pagamento da fatura é um lançamento na **conta** com categoria *Pagamento fatura de cartão* (classificação neutra). Assim a despesa não é contada duas vezes.
- "Utilizado no cartão" = soma dos lançamentos da fatura aberta menos os pagamentos vinculados.

## 3.6 Decisões transversais
| Tema | Decisão |
|---|---|
| Dinheiro | Inteiro em centavos (`BIGINT`) com sinal: negativo é saída, positivo é entrada ([ADR 0003](../adr/0003-dinheiro-em-centavos.md)) |
| Datas | Data do lançamento: `DATE` (sem fuso). Auditoria: `TIMESTAMPTZ`. Fuso de referência para "hoje": `America/Sao_Paulo`. |
| IDs | UUID v7 (ordenável no tempo) gerado na aplicação |
| Exclusão | Exclusão lógica (`deleted_at`) em lançamentos, contas e cartões. Exclusão física só na remoção de conta (LGPD). |
| Auditoria | Tabela `audit_log`: quem alterou o quê e quando (útil numa família com mais de um titular) |
| Cálculos agregados | Calculados sob demanda com SQL e `packages/domain`. Criar visões materializadas só se a medição mostrar necessidade. |
| Internacionalização | Só pt-BR, mas os textos ficam centralizados para facilitar traduzir depois |
