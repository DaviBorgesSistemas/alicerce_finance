# 8. Roadmap

Fases incrementais: cada uma termina com algo **utilizável pela família**. Não há prazos fixos; a ordem importa mais que as datas.

```mermaid
flowchart LR
    F0[Fase 0<br/>Fundação] --> F1[Fase 1<br/>Lançamentos]
    F1 --> F2[Fase 2<br/>Plano e saúde]
    F2 --> F3[Fase 3<br/>Patrimônio e futuro]
    F3 --> F4[Fase 4<br/>Automação]
    F4 --> F5[Fase 5<br/>Produto]
```

## Fase 0: Fundação
- [ ] Repositório git, monorepo pnpm (`apps/web`, `apps/api`, `packages/domain`, `packages/contracts`)
- [ ] `compose.yaml` com Postgres, API, web e Mailpit; `.env.example`
- [ ] Prisma configurado a partir de [`banco/schema.sql`](../banco/schema.sql), migração inicial com RLS
- [ ] CI: lint, typecheck, testes, build das imagens Docker
- [ ] Tokens visuais e componentes base portados do protótipo (Modal, CategoryPicker, MoneyInput, Gauge, Donut)
- [ ] Cadastro, login, logout, redefinição de senha; criação da família com as categorias padrão

**Pronto quando:** `docker compose up` sobe tudo e é possível criar a conta e entrar.

## Fase 1: Lançamentos (o essencial do dia a dia)
- [ ] Contas e cartões (com fechamento e vencimento)
- [ ] Lançamentos: CRUD, filtros, ordenação, seleção em massa, tags, parcelas
- [ ] Seletor de categorias e "aplicar aos semelhantes" → regras de categorização
- [ ] Importação CSV e OFX com deduplicação (worker)
- [ ] Fatura do cartão e pagamento de fatura (neutra)
- [ ] Importador do backup JSON do protótipo e da planilha `Financeiro 2026.xlsx`
- [ ] PWA instalável e responsivo (tabela vira lista de cartões no celular)
- [ ] Primeiro deploy (após escolher a hospedagem) e backup diário funcionando

**Pronto quando:** a família para de usar a planilha para registrar gastos.

## Fase 2: Plano e saúde financeira
- [ ] Médias e metas por categoria (versionadas por mês), edição por classificação
- [ ] Recalcular médias pelos últimos meses
- [ ] Gráfico renda × gastos, economia ao cumprir metas
- [ ] Reserva de emergência
- [ ] Nota de saúde financeira e alertas (Início)
- [ ] Recorrências automáticas (condomínio, assinaturas)

## Fase 3: Patrimônio, investimentos, futuro e proteção
- [ ] Carteira de investimentos, objetivos e histórico de saldos
- [ ] Bens, financiamentos e dívidas; patrimônio líquido
- [ ] Projetos (prioridade, tabela, resumo por prazo)
- [ ] Simulador de aposentadoria (mesma função no front e no back)
- [ ] Proteção: necessidades por titular e apólices
- [ ] Convite do segundo titular; papéis

**Pronto quando:** o aplicativo antigo pode ser cancelado (paridade completa).

## Fase 4: Automação
- [ ] Open Finance via agregador (ex.: Pluggy, Belvo): consentimento, sincronização diária pelo worker
- [ ] Notificações (push do PWA ou e-mail): fatura vencendo, meta estourada, lançamentos sem categoria
- [ ] Relatórios anuais (base para o imposto de renda)
- [ ] Verificação em duas etapas (opcional)

## Fase 5: Produto (se decidir vender)
- [ ] Cadastro público, período de teste, planos e cobrança recorrente
- [ ] Termos de uso, política de privacidade, encarregado de dados (LGPD)
- [ ] Painel administrativo interno e métricas de uso
- [ ] Postgres gerenciado, monitoramento e alertas 24×7, ambiente de homologação
- [ ] Página pública (landing page)

## Riscos e mitigação
| Risco | Mitigação |
|---|---|
| Formatos de CSV/OFX variam entre bancos | Importador com "perfis" por banco, testes com arquivos reais anonimizados |
| Perda de dados | Backup diário criptografado + teste de restauração mensal desde a fase 1 |
| Escopo crescer antes de usar | Cada fase entrega valor; a família usa desde a fase 1 |
| Vazamento entre famílias | FKs compostas + RLS + testes automatizados de isolamento no CI |
| Custo do Open Finance | Só na fase 4, depois de validar o uso; repassar no plano pago |
