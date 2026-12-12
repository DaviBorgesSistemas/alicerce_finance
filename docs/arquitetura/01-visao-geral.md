# 1. Visão geral

## Objetivo
Substituir o aplicativo de planejamento financeiro usado hoje e a planilha `Financeiro 2026.xlsx` por um sistema próprio. Ele precisa:
- concentrar lançamentos de todas as contas e cartões da família;
- classificar cada gasto em categorias (classificações, categorias e subcategorias);
- comparar o realizado com um **plano** (média e meta por categoria);
- acompanhar patrimônio, investimentos, projetos de vida, proteção (seguros) e aposentadoria;
- resumir a situação em uma **nota de saúde financeira** com alertas acionáveis.

## Usuários
| Perfil | Descrição | Quantidade esperada |
|---|---|---|
| Titular | Adulto da família com acesso total (ex.: Ana, Davi) | 1 a 4 por família |
| Dependente | Pessoa sem login, usada em categorias, projetos e proteção (ex.: Elisa) | 0 a N |
| Planejador (futuro) | Consultor convidado com acesso somente leitura | 0 a 1 |

O sistema é **multifamília** desde o início: cada família (`household`) é isolada ([ADR 0008](../adr/0008-multifamilia.md)). No começo existe uma só (a nossa), mas o modelo já permite outras famílias e uma eventual venda como produto.

### Evolução para produto (futuro)
Se o sistema for vendido, entram itens que **não fazem parte da versão 1**, mas que a arquitetura já comporta:
- cadastro público de novas famílias e período de teste;
- planos e cobrança recorrente (ex.: Stripe, Pagar.me, Asaas);
- painel administrativo interno e suporte;
- termos de uso, política de privacidade e papel de **controlador** de dados perante a LGPD;
- limites por plano (número de titulares, importações por mês, Open Finance).

## Escopo
### Versão 1 (paridade com o protótipo)
- Login por e-mail e senha (com redefinição de senha por e-mail), família, convite de titulares
- Contas, cartões (limite, fechamento, vencimento) e faturas
- Lançamentos: CRUD, categorização, tags, parcelas e recorrências, filtros, seleção em massa
- Importação de extrato **CSV e OFX**, com deduplicação e regras de categorização automática
- Plano: média e meta por categoria, por mês
- Projetos, aposentadoria, patrimônio (bens e dívidas), carteira de investimentos e objetivos
- Proteção: necessidade de cobertura por titular e apólices
- Nota de saúde financeira e alertas
- Exportação e backup dos dados (JSON e CSV)

### Fora da versão 1
- Open Finance (conexão automática com bancos): avaliar na fase 4, ver [roadmap](08-roadmap.md)
- Cotação automática de investimentos
- App nativo nas lojas (o PWA atende, ver [ADR 0005](../adr/0005-pwa.md))
- Login com Google e verificação em duas etapas (podem entrar depois, sem mudar a arquitetura)
- Cobrança e planos pagos
- Multi-moeda (só BRL)

## Requisitos não funcionais
| Atributo | Requisito |
|---|---|
| Privacidade | Dados financeiros são sensíveis: criptografia em trânsito (TLS) e em repouso (disco e backups), isolamento por família, LGPD. Ver [segurança](06-seguranca.md). |
| Exatidão | Nenhum erro de arredondamento: dinheiro em centavos inteiros ([ADR 0003](../adr/0003-dinheiro-em-centavos.md)). Somas da tela batem com as do banco. |
| Disponibilidade | Uso pessoal: 99% basta. Indisponibilidade curta em deploy é aceitável. |
| Desempenho | Telas principais em menos de 1 s com 10 anos de lançamentos (cerca de 50 mil linhas por família). |
| Usabilidade | Funciona bem no celular (PWA instalável) e no desktop. Em português do Brasil. |
| Custo | Infraestrutura barata enquanto for só a família (ordem de grandeza: dezenas de reais por mês). |
| Manutenção | Uma pessoa consegue manter: uma linguagem só, um repositório, um banco. |
| Portabilidade | Tudo roda em **containers Docker** ([ADR 0007](../adr/0007-docker.md)). A hospedagem pode ser escolhida e trocada sem reescrever nada. |
| Escalabilidade | API sem estado: dá para rodar várias réplicas do container quando houver mais famílias. |

## Glossário
| Termo | Significado |
|---|---|
| Classificação | Grupo de categorias com um **tipo**: entrada, saída, neutra ou investimento. Ex.: *Despesas obrigatórias*. |
| Categoria | Ex.: *Mercado*, *Casa*. Pertence a uma classificação. |
| Subcategoria | Detalhe opcional da categoria. Ex.: *Casa → Energia*. |
| Neutra | Movimento que não é receita nem despesa: pagamento de fatura, transferência entre contas da família, resgate. Não entra em entradas e saídas. |
| Plano | Valor **médio** e **meta** mensal por categoria. |
| Reserva de emergência | Meses (padrão 6) × custo essencial mensal. |
| Projeto | Objetivo com valor e data. Prioridade: essencial, desejo ou sonho. |
| Fatura | Conjunto de lançamentos de um cartão entre dois fechamentos. |
