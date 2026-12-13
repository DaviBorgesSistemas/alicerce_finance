# 2. Stack tecnológica

**Aceito** = decidido. **Proposto** = recomendação que aguarda aprovação; pode mudar sem afetar as decisões aceitas.

## Plataforma e linguagem
| Item | Escolha | Status |
|---|---|---|
| Framework | **Flutter** (canal stable; instalado: 3.41.7) | Aceito ([ADR 0001](../adr/0001-flutter-multiplataforma.md)) |
| Linguagem | **Dart 3** (instalado: 3.11.5) | Aceito |
| Plataforma da v1 | **Windows 10/11 (x64)** | Aceito |
| Compilação Windows | Visual Studio 2022 com "Desenvolvimento para desktop com C++" (instalado) | — |
| Organização do código | Workspace Dart (`pub workspaces`) com 3 pacotes ([ADR 0004](../adr/0004-monolito-modular-em-pacotes.md)) | Aceito |

## Dados
| Item | Escolha | Status |
|---|---|---|
| Banco | **SQLite** via **drift** | Aceito ([ADR 0002](../adr/0002-sqlite-local-com-drift.md)) |
| Criptografia do banco | **SQLCipher** | Aceito ([ADR 0005](../adr/0005-banco-criptografado-e-senha.md)) |
| Empacotamento do SQLCipher no Windows | Pacote a confirmar no teste técnico da Fase 0 (biblioteca SQLCipher do ecossistema `sqlite3`/drift) | A validar |
| IDs | UUID v7 (pacote `uuid`) | Aceito ([ADR 0006](../adr/0006-esquema-pronto-para-sincronizacao.md)) |
| Dinheiro | `int` em centavos, tipo `Money` próprio | Aceito ([ADR 0003](../adr/0003-dinheiro-em-centavos.md)) |
| Backup | JSON próprio (`dart:convert`) | Aceito ([ADR 0008](../adr/0008-backup-por-exportacao-json.md)) |
| Sincronização entre computadores | Lotes JSON numa pasta compartilhada (OneDrive, Drive, Syncthing...), sem servidor | Aceito ([ADR 0009](../adr/0009-sincronizacao-por-pasta-compartilhada.md)) |
| Criptografia dos lotes e do backup | Pacote `cryptography` (AES-256-GCM, Argon2id) | Proposto |
| Importação CSV | pacote `csv` | Proposto |
| Importação OFX | Leitor próprio (OFX 1.x SGML e 2.x XML dos bancos brasileiros) | Proposto |

## Interface
| Item | Escolha | Status |
|---|---|---|
| Gerência de estado | **Riverpod** | Proposto |
| Navegação | **go_router** (rotas iguais às do protótipo: `/lancamentos`, `/plano`…) | Proposto |
| Gráficos | **fl_chart**; desenho próprio (`CustomPainter`) para o medidor da nota e a rosca | Proposto |
| Formatação | `intl` com `pt_BR` (moeda, datas, nomes de meses) | Aceito |
| Fontes | **Manrope** (texto) e **Sora** (números), embutidas no app (licença OFL) | Proposto (vem do protótipo) |
| Tema | `ThemeData` próprio com os tokens do protótipo (`prototipo/alicerce/css/styles.css`) | Proposto |
| Janela | `window_manager` (tamanho mínimo, posição lembrada) | Proposto |
| Arquivos | `file_selector` (abrir CSV/OFX, salvar backup) | Proposto |
| Ícones | Conjunto de ícones de linha equivalente ao do protótipo (ex.: Lucide para Flutter) | Proposto |

## Qualidade
| Item | Escolha | Status |
|---|---|---|
| Testes | `package:test` (core), `flutter_test` (widgets), testes de integração do drift com banco em memória | Aceito |
| Análise estática | `flutter_lints` + regras de import entre pacotes | Proposto |
| Geração de código | `build_runner` (drift, Riverpod) | — |
| Formatação | `dart format` | Aceito |

## Distribuição
Ver [Build e distribuição](06-build-e-distribuicao.md): instalador (MSIX ou Inno Setup) e CI estão em **Proposto**.

## Fase do servidor (referência, fora da v1)
| Item | Escolha prevista |
|---|---|
| Servidor | **Serverpod** (Dart), reaproveitando `alicerce_core` |
| Banco | **PostgreSQL** |
| Containers | **Docker** (desenvolvimento e produção) |
| Login | E-mail e senha |
| Hospedagem | A definir quando a fase começar |
