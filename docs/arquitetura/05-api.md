# 5. API

REST + JSON, prefixo `/api/v1`. Os contratos são schemas Zod em `packages/contracts`, e a especificação **OpenAPI** é gerada a partir deles (servida em `/api/docs` só em desenvolvimento).

## 5.1 Convenções
| Tema | Regra |
|---|---|
| Autenticação | Cookie `alicerce_session` (httpOnly, Secure, SameSite=Strict). Ver [segurança](06-seguranca.md). |
| Família | Implícita: a família ativa da sessão. Para trocar: `POST /me/household`. Nenhuma rota recebe `householdId` no corpo. |
| Dinheiro | Inteiro em centavos: `{"amountCents": -45099}`. O front formata em `R$ -450,99`. |
| Datas | `"2026-12-10"` (data) e ISO 8601 com fuso (instantes) |
| Meses | `"2026-12"` em parâmetros de consulta |
| Nomes | `camelCase` no JSON (o banco usa `snake_case`) |
| Paginação | Por cursor: `?limit=50&cursor=<opaco>` → `{ items, nextCursor }` |
| Erros | `application/problem+json` (RFC 9457), ver 5.4 |
| Idempotência | `POST` de criação aceita o cabeçalho `Idempotency-Key`, para evitar lançamento duplicado em rede instável no celular |
| CSRF | Cookie SameSite=Strict + cabeçalho obrigatório `X-Requested-With: alicerce` em métodos de escrita |

## 5.2 Recursos
### Identidade e família
| Método | Rota | Descrição |
|---|---|---|
| POST | `/auth/signup` | Cria usuário e família (nome, e-mail, senha) |
| POST | `/auth/login` | E-mail e senha → cookie de sessão |
| POST | `/auth/logout` | Encerra a sessão |
| POST | `/auth/password/forgot` | Envia e-mail de redefinição (resposta igual exista ou não o e-mail) |
| POST | `/auth/password/reset` | Token + nova senha |
| GET | `/me` | Usuário, famílias e família ativa |
| POST | `/me/household` | Troca a família ativa |
| GET/PATCH | `/household` | Dados e configurações (meses de reserva, meta de investimento) |
| GET/POST/PATCH/DELETE | `/people[/:id]` | Titulares e dependentes |
| POST | `/invitations` | Convida um titular por e-mail |
| POST | `/invitations/:token/accept` | Aceita o convite |

### Cadastros
| Método | Rota | Descrição |
|---|---|---|
| GET | `/category-groups` | Classificações com categorias e subcategorias (uma chamada alimenta o seletor) |
| POST/PATCH/DELETE | `/categories[/:id]` | Gerenciar categorias (DELETE arquiva) |
| GET/POST/PATCH/DELETE | `/accounts[/:id]` | Contas (inclui o saldo de investimentos calculado) |
| GET/POST/PATCH/DELETE | `/cards[/:id]` | Cartões (inclui uso da fatura aberta e limite disponível) |
| GET | `/cards/:id/statements/:month` | Fatura do mês: lançamentos, total e pagamentos |
| GET/POST/DELETE | `/categorization-rules[/:id]` | Regras de categorização automática |

### Lançamentos
| Método | Rota | Descrição |
|---|---|---|
| GET | `/transactions?month=2026-12&categoryId=&groupCode=&paymentId=&type=in\|out&uncategorized=true&q=&sort=date:asc` | Extrato com filtros |
| GET | `/transactions/summary?month=2026-12` | Entradas, saídas, saldo nas contas, pendentes de categoria |
| GET | `/transactions/distribution?month=2026-12&by=category\|group` | Dados do gráfico de rosca |
| POST | `/transactions` | Cria; `installments: 3` gera parcelas com `seriesId` |
| PATCH | `/transactions/:id` | Edita; `applyToSeries: true` propaga às parcelas seguintes |
| DELETE | `/transactions/:id` | Exclusão lógica |
| POST | `/transactions/bulk` | `{ ids, action: "categorize"\|"tag"\|"delete", categoryId?, tag? }` |
| GET | `/transactions/:id/similar` | Sem categoria e parecidos (para "aplicar aos semelhantes") |
| GET/POST/PATCH/DELETE | `/recurring-rules[/:id]` | Recorrências |

### Importação
| Método | Rota | Descrição |
|---|---|---|
| POST | `/imports` (multipart: `file`, `accountId` ou `cardId`) | `202 Accepted` + `{ importId }`; processado pelo worker |
| GET | `/imports/:id` | Status: `pendente`, `processando`, `concluido` ou `erro`, com contadores |
| DELETE | `/imports/:id` | Desfaz a importação (remove os lançamentos do lote) |

### Plano, futuro, patrimônio, investimentos, proteção
| Método | Rota | Descrição |
|---|---|---|
| GET | `/budget?month=2026-12&period=month\|year` | Média, meta e realizado por categoria, totais por classificação |
| PUT | `/budget/:categoryId` | `{ avgCents, goalCents, effectiveMonth }` |
| PUT | `/budget/groups/:groupCode` | Edição em lote ("Quanto vocês costumam gastar em…?") |
| POST | `/budget/recalculate` | Recalcula médias pelos últimos N meses |
| GET/POST/PATCH/DELETE | `/projects[/:id]` | Projetos |
| GET/PUT | `/retirement` | Parâmetros da aposentadoria |
| GET | `/retirement/simulation?retireAge=&monthlyCents=…` | Simulação sem salvar (o front também simula localmente com `packages/domain`) |
| GET/POST/PATCH/DELETE | `/investments[/:id]` | Carteira; PATCH de saldo grava em `investment_balances` |
| GET | `/investments/goals` | Reserva, projetos (curto, médio, longo) e independência: meta × alocado |
| GET/POST/PATCH/DELETE | `/assets[/:id]`, `/debts[/:id]` | Bens e dívidas |
| GET | `/net-worth` | Ativos, dívidas, patrimônio líquido e composição |
| GET/PUT | `/protection/needs/:personId` | Necessidade de cobertura |
| GET/POST/PATCH/DELETE | `/insurance-policies[/:id]` | Apólices |
| GET | `/health-score` | Nota geral, quatro pilares e alertas |

### Dados e privacidade
| Método | Rota | Descrição |
|---|---|---|
| GET | `/export?format=json\|csv` | Exporta todos os dados da família (portabilidade, LGPD) |
| DELETE | `/me` | Exclui a conta do usuário. Se for o último titular, agenda a exclusão da família (com prazo para desistir). |

## 5.3 Exemplo
```http
POST /api/v1/transactions
Content-Type: application/json
X-Requested-With: alicerce
Idempotency-Key: 6f1c...

{
  "date": "2026-12-10",
  "amountCents": -45099,
  "categoryId": "0193b2c4-...",
  "merchant": "Supermercado Bom Preço",
  "description": "Compra do mês",
  "cardId": "0193b2c5-...",
  "tags": ["mercado-mensal"],
  "installments": 1
}
```
```http
201 Created
{
  "id": "0193b2d0-...",
  "date": "2026-12-10",
  "amountCents": -45099,
  "statementMonth": "2027-01",
  "category": { "id": "0193b2c4-...", "name": "Mercado", "groupCode": "obrig" },
  "payment": { "type": "card", "id": "0193b2c5-...", "label": "Cartão final 1122" },
  "tags": ["mercado-mensal"]
}
```

## 5.4 Erros
```json
{
  "type": "/erros/validacao",
  "title": "Dados inválidos",
  "status": 422,
  "errors": [{ "path": "amountCents", "message": "O valor não pode ser zero" }]
}
```
| Status | Quando |
|---|---|
| 400 | Requisição malformada |
| 401 | Sem sessão ou sessão expirada |
| 403 | Papel sem permissão (ex.: `viewer` tentando editar) |
| 404 | Não existe **ou é de outra família** (nunca revelar a diferença) |
| 409 | Conflito (duplicado, idempotência) |
| 422 | Validação |
| 429 | Limite de tentativas (login, importação) |
