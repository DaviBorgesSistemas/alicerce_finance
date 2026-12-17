# Documentação de arquitetura · Alicerce

Sistema de finanças da família: lançamentos, plano de gastos, metas, patrimônio, investimentos, proteção e aposentadoria.
O protótipo navegável (referência visual) está em [`../prototipo/alicerce/`](../prototipo/alicerce/). Estes documentos descrevem como construir o sistema real.

## Decisões tomadas (dez/2026)
| Tema | Decisão |
|---|---|
| Plataforma | **Flutter (Dart)**, um código para todas as plataformas |
| v1 | **Desktop Windows**, sem servidor e sem custo de hospedagem |
| Dados | **SQLite local** com drift, arquivo criptografado com **SQLCipher** e senha para abrir o app |
| Organização | Monólito modular em 3 pacotes; regras de negócio em Dart puro, reaproveitáveis pelo servidor |
| Modelo de dados | Dinheiro em centavos; UUID v7, `updated_at` e exclusão lógica (pronto para sincronizar); `household_id` em tudo (pronto para várias famílias) |
| Interface | Riverpod (estado), go_router (rotas), ícones Lucide, fontes Manrope e Sora, `window_manager` |
| Backup | Exportação e importação em JSON |
| Vários computadores | Depois do app completo e offline (desktop, celular, web): sincronização por **pasta compartilhada** (OneDrive, Drive, Syncthing), lotes criptografados, sem servidor |
| Bancos | Importação de CSV/OFX na v1; Open Finance numa fase futura |
| Depois do app offline | Servidor **Serverpod + PostgreSQL** (com Docker e login por e-mail e senha); a web sincroniza por ele |

## Leitura recomendada
| # | Documento | Conteúdo |
|---|---|---|
| 1 | [Visão geral](arquitetura/01-visao-geral.md) | Objetivo, usuários, escopo da v1, requisitos não funcionais, glossário |
| 2 | [Stack tecnológica](arquitetura/02-stack.md) | Flutter, drift, SQLCipher e bibliotecas, com status Aceito ou Proposto |
| 3 | [Arquitetura da solução](arquitetura/03-arquitetura.md) | Pacotes, estrutura do repositório, fluxo de dados, regras de cálculo, sincronização sem servidor, evolução para o servidor |
| 4 | [Banco de dados](arquitetura/04-banco-de-dados.md) | Convenções SQLite, modelo, índices, migrações, primeira execução |
| 5 | [Segurança e privacidade](arquitetura/05-seguranca.md) | Senha, criptografia, backups, sincronização, LGPD |
| 6 | [Build e distribuição](arquitetura/06-build-e-distribuicao.md) | Ambiente, instalador Windows, versões, integração contínua |
| 7 | [Roadmap](arquitetura/07-roadmap.md) | Decisões pendentes e fases, da fundação ao produto |

## Produto
- [Inventário de funcionalidades](produto/funcionalidades.md): tudo o que existe no protótipo, no app de referência e na planilha, com as lacunas

## Referência
- [Mapa do código](referencia/mapa-do-codigo.md): o que foi feito e o que é cada pacote, pasta e arquivo
- [Como gerar o instalador do Windows](referencia/gerar-instalador-windows.md)

## Artefatos
- [`banco/schema.sql`](banco/schema.sql): especificação das tabelas em SQLite (validada no SQLite 3.49)
- [`banco/categorias-padrao.json`](banco/categorias-padrao.json): 10 classificações e 56 categorias padrão (as mesmas do protótipo)

## Registros de decisão (ADRs)
| ADR | Decisão | Status |
|---|---|---|
| [0001](adr/0001-flutter-multiplataforma.md) | Flutter como plataforma única, começando pelo Windows | Aceito |
| [0002](adr/0002-sqlite-local-com-drift.md) | SQLite local com drift, sem servidor na v1 | Aceito |
| [0003](adr/0003-dinheiro-em-centavos.md) | Valores monetários em centavos (inteiros) | Aceito |
| [0004](adr/0004-monolito-modular-em-pacotes.md) | Monólito modular com regras num pacote Dart separado | Aceito |
| [0005](adr/0005-banco-criptografado-e-senha.md) | Banco criptografado (SQLCipher) e senha de abertura | Aceito |
| [0006](adr/0006-esquema-pronto-para-sincronizacao.md) | Esquema pronto para sincronização futura | Aceito |
| [0007](adr/0007-multifamilia-no-modelo.md) | Modelo de dados pronto para várias famílias | Aceito |
| [0008](adr/0008-backup-por-exportacao-json.md) | Backup por exportação e importação em JSON | Aceito |
| [0009](adr/0009-sincronizacao-por-pasta-compartilhada.md) | Sincronização entre computadores por pasta compartilhada, sem servidor | Aceito |
| [0010](adr/0010-modelo-de-lancamentos.md) | Lançamentos: mês da fatura, subcategorias opcionais, forma de pagamento e renda por titular | Aceito |
| [0011](adr/0011-instalador-inno-setup.md) | Instalador do Windows com Inno Setup, gerado por um script | Aceito |
| [0012](adr/0012-plano-versionado-e-metas.md) | Plano: versão por mês editando só o mês atual, contas nos campos e metas por categoria | Aceito |
| [0013](adr/0013-categorias-editaveis-e-metas-por-subcategoria.md) | Categorias editáveis, classificações próprias, metas por subcategoria e cores padrão validadas | Proposto |
| [0014](adr/0014-backup-protegido-e-copia-automatica.md) | Backup protegido por senha, lembrete e cópia automática | Aceito |
| [0015](adr/0015-notificacoes-locais.md) | Notificações locais: sino no app e aviso do Windows, sem servidor | Aceito |
| [0016](adr/0016-dados-de-exemplo-e-dicas-de-primeiro-uso.md) | Dados de exemplo num banco à parte e dicas de primeiro uso por tela | Aceito |
| [0017](adr/0017-banco-no-navegador-com-sqlite3-multiple-ciphers.md) | Banco criptografado no navegador com SQLite3 Multiple Ciphers (WebAssembly) | Aceito |
| [0018](adr/0018-distribuicao-interna-sem-lojas.md) | Distribuição interna: instalador no Windows, APK assinado no Android, sem lojas | Aceito |
| [0019](adr/0019-contas-de-acesso-e-chave-de-recuperacao.md) | Contas de acesso por pessoa (login e senha) e chave de recuperação; o banco abre com chave aleatória | Aceito |

**Aceito** = decidido. **Proposto** (nos documentos) = recomendação técnica que aguarda aprovação.
Para registrar uma nova decisão, copie [`adr/template.md`](adr/template.md).
