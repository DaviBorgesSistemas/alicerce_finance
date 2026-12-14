# 1. Visão geral

## Objetivo
Substituir o aplicativo de planejamento financeiro usado hoje e a planilha `Financeiro 2026.xlsx` por um sistema próprio. Ele precisa:
- concentrar lançamentos de todas as contas e cartões da família;
- classificar cada gasto em classificações, categorias e subcategorias;
- comparar o realizado com um **plano** (média e meta por categoria);
- acompanhar patrimônio, investimentos, projetos de vida, proteção (seguros) e aposentadoria;
- resumir a situação em uma **nota de saúde financeira** com alertas acionáveis.

## Forma do produto
| Fase | Como roda |
|---|---|
| **v1** | Aplicativo **desktop Windows** em Flutter, dados num arquivo SQLite criptografado no próprio computador. Sem servidor, sem login por e-mail, sem custo de hospedagem. ([ADR 0001](../adr/0001-flutter-multiplataforma.md), [ADR 0002](../adr/0002-sqlite-local-com-drift.md)) |
| Vários computadores | Cada computador com seu banco, sincronizando por uma **pasta compartilhada** (OneDrive, Drive, Syncthing), com arquivos criptografados. Sem servidor. ([ADR 0009](../adr/0009-sincronizacao-por-pasta-compartilhada.md)) |
| Servidor | **Serverpod + PostgreSQL** sincronizando os dados entre aparelhos; login por e-mail e senha; Docker ([ADR 0006](../adr/0006-esquema-pronto-para-sincronizacao.md)) |
| Celular e web | O mesmo código Flutter compilado para Android, iOS e navegador |

## Usuários
| Perfil | Descrição | v1 |
|---|---|---|
| Titular | Adulto da família (ex.: Ana, Davi) | Sem login individual; cada computador tem sua senha de abertura e, com a sincronização, todos veem os mesmos dados |
| Dependente | Pessoa sem acesso próprio, usada em categorias, projetos e proteção (ex.: Elisa) | Cadastro em `people` |
| Planejador (futuro) | Consultor convidado, somente leitura | Só com o servidor |

O modelo de dados já separa os dados por família ([ADR 0007](../adr/0007-multifamilia-no-modelo.md)). Na v1 existe uma família por instalação; com a sincronização, vários computadores compartilham a mesma família.

## Escopo
### Versão 1 (paridade com o protótipo, no desktop)
- Senha de abertura e banco criptografado
- Perfil da família: titulares e dependentes
- Contas e cartões (limite, fechamento, vencimento) e faturas
- Lançamentos: cadastro, categorização, tags, parcelas, recorrências, transferências, filtros, seleção em massa
- Importação de extrato **CSV e OFX**, com deduplicação e regras de categorização automática
- Plano: média e meta por categoria, por mês
- Projetos, aposentadoria, patrimônio (bens e dívidas), carteira de investimentos e objetivos
- Proteção: necessidade de cobertura por titular e apólices
- Agenda de vencimentos, relatórios, busca global e atalhos de teclado
- Nota de saúde financeira e alertas
- Backup: exportar e importar JSON; exportar lançamentos em CSV

### Decisões de escopo pendentes
Algumas lacunas do [inventário de funcionalidades](../produto/funcionalidades.md) mudam o banco e precisam de decisão antes da Fase 1. Lista em [Roadmap → Decisões pendentes](07-roadmap.md#decisões-pendentes).

### Fora da versão 1
- Servidor, login por e-mail e senha, Docker, hospedagem (a sincronização entre computadores vem antes, sem servidor: [Roadmap, Fase 6](07-roadmap.md#fase-6-sincronização-entre-dispositivos))
- Celular e web (entram na [Fase 5](07-roadmap.md#fase-5-celular-e-web-ainda-offline), ainda offline), macOS e Linux
- Open Finance (conexão automática com bancos)
- Cotação automática de investimentos
- Cobrança e planos pagos
- Multimoeda (só BRL)

### Evolução para produto (futuro)
Se o sistema for vendido, entram itens que a arquitetura já comporta: cadastro público de famílias, planos e cobrança, painel administrativo, termos de uso, política de privacidade e o papel de **controlador** de dados perante a LGPD.

## Requisitos não funcionais
| Atributo | Requisito |
|---|---|
| Privacidade | Arquivo do banco inteiro criptografado; nada sai do computador sem ação do usuário; o que vai para a pasta de sincronização sai criptografado. Ver [Segurança](05-seguranca.md). |
| Exatidão | Nenhum erro de arredondamento: dinheiro em centavos inteiros ([ADR 0003](../adr/0003-dinheiro-em-centavos.md)). |
| Durabilidade | Gravações em transação; backup JSON restaurável ([ADR 0008](../adr/0008-backup-por-exportacao-json.md)). |
| Desempenho | Telas principais em menos de 1 s com 10 anos de lançamentos (cerca de 36 mil linhas). Abertura do app em menos de 3 s. |
| Usabilidade | Português do Brasil; teclado e mouse (atalhos como no protótipo); janela redimensionável a partir de 1024 × 680. |
| Custo | Zero na v1: sem servidor nem serviços pagos (a sincronização usa a nuvem pessoal que a família já tem, ou Syncthing). |
| Manutenção | Uma pessoa consegue manter: uma linguagem (Dart), um repositório, testes automatizados nas regras de cálculo. |
| Portabilidade | Mesmo código para celular e web nas fases seguintes; layouts responsivos desde a v1. |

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
| Fatura | Lançamentos de um cartão entre dois fechamentos. |
