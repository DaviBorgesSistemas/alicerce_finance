# 2. Stack tecnológica

**Aceito** = decidido. **Proposto** = recomendação que aguarda aprovação; pode mudar sem afetar as decisões aceitas.

## Plataforma e linguagem
| Item | Escolha | Status |
|---|---|---|
| Framework | **Flutter** (canal stable). **Use 3.44 ou mais novo** (mínimo exigido pelo `material_ui`); testado até a 3.50.3 | Aceito ([ADR 0001](../adr/0001-flutter-multiplataforma.md)) |
| Linguagem | **Dart 3.12 ou mais novo** (vem com o Flutter 3.44; os `pubspec.yaml` pedem `^3.11.5`) | Aceito |
| Plataforma da v1 | **Windows 10/11 (x64)** | Aceito |
| Compilação Windows | Visual Studio 2022 com "Desenvolvimento para desktop com C++" (instalado) | — |
| Organização do código | Workspace Dart (`pub workspaces`) com 3 pacotes ([ADR 0004](../adr/0004-monolito-modular-em-pacotes.md)) | Aceito |

## Dados
| Item | Escolha | Status |
|---|---|---|
| Banco | **SQLite** via **drift** | Aceito ([ADR 0002](../adr/0002-sqlite-local-com-drift.md)) |
| Criptografia do banco | **SQLCipher** | Aceito ([ADR 0005](../adr/0005-banco-criptografado-e-senha.md)) |
| Empacotamento do SQLCipher no Windows | Pacote `sqlite3` 3.x com `hooks: user_defines: sqlite3: source: sqlcipher` no `pubspec.yaml` da raiz: baixa a build pronta (sha256 conferido) e inclui `sqlcipher.dll` no app. SQLCipher 4.18.0 community, SQLite 3.53.4 | Validado na Fase 0 |
| IDs | UUID v7 (pacote `uuid`) | Aceito ([ADR 0006](../adr/0006-esquema-pronto-para-sincronizacao.md)) |
| Dinheiro | `int` em centavos, tipo `Money` próprio | Aceito ([ADR 0003](../adr/0003-dinheiro-em-centavos.md)) |
| Backup | JSON próprio (`dart:convert`) | Aceito ([ADR 0008](../adr/0008-backup-por-exportacao-json.md)) |
| Sincronização entre computadores | Lotes JSON numa pasta compartilhada (OneDrive, Drive, Syncthing...), sem servidor | Aceito ([ADR 0009](../adr/0009-sincronizacao-por-pasta-compartilhada.md)) |
| Criptografia dos lotes e do backup | Pacote `cryptography` (AES-256-GCM, Argon2id) | Proposto |
| Importação CSV | pacote `csv` (8.x), com perfis por banco em `alicerce_data/lib/src/importacao/csv_profiles.dart` | Aceito |
| Importação OFX | Leitor próprio (OFX 1.x SGML e 2.x XML dos bancos brasileiros) | Aceito |
| Digitais (duplicados, arquivo importado) | sha256 do pacote `crypto` | Aceito |

## Interface
| Item | Escolha | Status |
|---|---|---|
| Gerência de estado | **Riverpod** | Aceito |
| Navegação | **go_router** (rotas iguais às do protótipo: `/lancamentos`, `/plano`…) | Aceito |
| Gráficos | **fl_chart**; desenho próprio (`CustomPainter`) para o medidor da nota e a rosca | Proposto |
| Formatação | `intl` com `pt_BR` (moeda, datas, nomes de meses) | Aceito |
| Fontes | **Manrope** (texto) e **Sora** (números), embutidas no app (licença OFL) | Aceito |
| Tema | `ThemeData` próprio com os tokens do protótipo (`docs/prototipo/alicerce/css/styles.css`) | Aceito (segue o protótipo) |
| Janela | `window_manager` (tamanho mínimo, posição lembrada) | Aceito |
| Arquivos | `file_selector` (abrir CSV/OFX, salvar backup) | Aceito |
| Avisos do sistema | `local_notifier` (toast do Windows; [ADR 0015](../adr/0015-notificacoes-locais.md)) | Aceito |
| Ícones | **Lucide** (`lucide_icons_flutter`, licença ISC), ícones de linha como os do protótipo | Aceito |

## Qualidade
| Item | Escolha | Status |
|---|---|---|
| Testes | `package:test` (core), `flutter_test` (widgets), testes de integração do drift com banco em memória | Aceito |
| Análise estática | `flutter_lints` + regras de import entre pacotes | Proposto |
| Geração de código | `build_runner` (drift, Riverpod) | — |
| Formatação | `dart format` | Aceito |
| Atalhos de comandos | **rps** (`rps.yaml` na raiz; ferramenta global, fora das dependências do app) | Aceito |
| Versão do Flutter | **fvm**, com a versão no `.fvmrc` | Aceito |
| Scripts com lógica própria (verificação, versão, instalador) | **Python** 3.10 ou mais novo, em `scripts/` (multiplataforma; só a biblioteca padrão, sem `pip install`) | Aceito |

## Distribuição
Ver [Build e distribuição](06-build-e-distribuicao.md): CI no GitHub Actions **Aceito**; instalador com Inno Setup **Aceito** ([ADR 0011](../adr/0011-instalador-inno-setup.md)).

## Fase do servidor (referência, fora da v1)
| Item | Escolha prevista |
|---|---|
| Servidor | **Serverpod** (Dart), reaproveitando `alicerce_core` |
| Banco | **PostgreSQL** |
| Containers | **Docker** (desenvolvimento e produção) |
| Login | E-mail e senha |
| Hospedagem | A definir quando a fase começar |
