# 7. Roadmap

Fases incrementais: cada uma termina com algo **utilizável pela família**. Não há prazos fixos; a ordem importa mais que as datas.

```mermaid
flowchart LR
    F0[Fase 0<br/>Fundação] --> F1[Fase 1<br/>Lançamentos]
    F1 --> F2[Fase 2<br/>Plano e saúde]
    F2 --> F3[Fase 3<br/>Patrimônio e futuro]
    F3 --> F4[Fase 4<br/>Servidor e sincronização]
    F4 --> F5[Fase 5<br/>Celular e web]
    F5 --> F6[Fase 6<br/>Automação]
    F6 --> F7[Fase 7<br/>Produto]
```

## Decisões pendentes
Precisam de resposta **antes da Fase 1**, porque mudam o banco ou o escopo. Detalhes no [inventário de funcionalidades](../produto/funcionalidades.md).

| Tema | Pergunta | Itens do inventário |
|---|---|---|
| Subcategorias | Viram cadastro próprio, com metas no nível da subcategoria? (o esquema já tem a tabela `subcategories`) | LAN-20, CAT-08, PLA-14 |
| Renda por pessoa | Separar a renda de cada titular (Renda 1, Renda 2)? | FAM-05 |
| Forma de pagamento | Registrar a forma (pix, débito, boleto) além da conta ou do cartão? | LAN-21 |
| Classificações próprias | O usuário pode criar classificações, além de categorias? | CAT-09 |
| Fatura do cartão | Confirmar o modelo: mês da fatura por lançamento e pagamento como neutra | CON-08 |
| Valor calculado na meta | Aceitar contas como `20*21` nos campos de meta? | PLA-15 |
| Itens "Proposto" | Aprovar ou trocar as escolhas da [stack](02-stack.md), da [segurança](05-seguranca.md) e da [distribuição](06-build-e-distribuicao.md) | — |

## Fase 0: Fundação
- [ ] Workspace Dart com `alicerce_core`, `alicerce_data` e `alicerce_app`; análise estática e formatação
- [ ] **Teste técnico do SQLCipher no Windows** com drift: criar, abrir com senha, recusar senha errada, trocar senha (maior risco técnico; fazer primeiro)
- [ ] Banco a partir de [`schema.sql`](../banco/schema.sql); seed de [`categorias-padrao.json`](../banco/categorias-padrao.json)
- [ ] `Money`, `Month` e UUID v7 no core, com testes
- [ ] Tema (cores, fontes Manrope e Sora, espaçamentos) a partir do protótipo; shell com menu lateral e barra superior
- [ ] Telas de criar senha, abrir e trocar senha; primeira execução (família, titulares, dependentes)
- [ ] Componentes base: cartão, KPI, painel lateral de formulário, seletor de categoria, campo de dinheiro
- [ ] CI com análise e testes; build `--release` gerando o executável

**Pronto quando:** o app abre com senha, cria a família com as categorias padrão e mostra o menu com as telas vazias.

## Fase 1: Lançamentos (o essencial do dia a dia)
- [ ] Contas e cartões (fechamento, vencimento, conta que paga a fatura)
- [ ] Lançamentos: cadastro, filtros, ordenação, seleção em massa, tags, parcelas, transferências, duplicar
- [ ] Seletor de categorias e "aplicar aos semelhantes" → regras de categorização
- [ ] Importação CSV e OFX com deduplicação e perfis por banco
- [ ] Fatura do cartão e pagamento de fatura (neutra)
- [ ] Backup: exportar e importar JSON; exportar CSV
- [ ] Importadores do backup do protótipo e da planilha `Financeiro 2026.xlsx`
- [ ] Busca global (Ctrl+K) e atalhos de teclado
- [ ] Instalador para o computador da família

**Pronto quando:** a família para de usar a planilha para registrar gastos.

## Fase 2: Plano e saúde financeira
- [ ] Médias e metas por categoria (versionadas por mês), edição por classificação
- [ ] Recalcular médias pelos últimos meses
- [ ] Gráfico renda × gastos; economia ao cumprir metas
- [ ] Reserva de emergência
- [ ] Nota de saúde financeira e alertas (Início)
- [ ] Recorrências e "Previstos"; Agenda de vencimentos
- [ ] Relatórios (fluxo de caixa, tendências por categoria)

## Fase 3: Patrimônio, investimentos, futuro e proteção
- [ ] Carteira de investimentos, objetivos e histórico de saldos
- [ ] Bens, financiamentos e dívidas; patrimônio líquido
- [ ] Projetos (prioridade, tabela, resumo por prazo)
- [ ] Simulador de aposentadoria
- [ ] Proteção: necessidades por titular e apólices

**Pronto quando:** o aplicativo antigo pode ser cancelado (paridade completa com o protótipo).

## Fase 4: Servidor e sincronização
- [ ] Decidir hospedagem, protocolo de sincronização e tratamento de conflitos
- [ ] Serverpod + PostgreSQL em Docker, reaproveitando `alicerce_core`
- [ ] Login por e-mail e senha; convite do segundo titular; papéis
- [ ] Sincronização do SQLite local com o servidor (primeira carga a partir do backup JSON)
- [ ] Backup automático no servidor

## Fase 5: Celular e web
- [ ] Layouts de celular e tablet (referência: versão responsiva do protótipo)
- [ ] Build Android e iOS; web com SQLite em WebAssembly
- [ ] Publicação nas lojas ou distribuição interna

## Fase 6: Automação
- [ ] Open Finance via agregador (ex.: Pluggy, Belvo)
- [ ] Notificações: fatura vencendo, meta estourada, lançamentos sem categoria
- [ ] Relatórios anuais (base para o imposto de renda)

## Fase 7: Produto (se decidir vender)
- [ ] Cadastro público, período de teste, planos e cobrança
- [ ] Termos de uso, política de privacidade, encarregado de dados (LGPD)
- [ ] Painel administrativo e métricas de uso
- [ ] Página pública

## Riscos e mitigação
| Risco | Mitigação |
|---|---|
| SQLCipher difícil de empacotar no Windows | Teste técnico como primeiro item da Fase 0; se falhar, reavaliar antes de seguir |
| Senha esquecida sem backup | Aviso na criação da senha, lembrete de backup, cópia automática para pasta escolhida |
| Disco com defeito ou computador perdido | Backup JSON fora do computador (pendrive, nuvem pessoal) |
| Formatos de CSV/OFX variam entre bancos | Perfis por banco e testes com arquivos reais anonimizados |
| Mudança de esquema quebrar dados existentes | Migrações do drift testadas e cópia do arquivo antes de migrar |
| Escopo crescer antes de usar | Cada fase entrega valor; a família usa desde a Fase 1 |
| Sincronização complexa na Fase 4 | Esquema já preparado (UUID, `updated_at`, `deleted_at`) desde a v1 |
