# 6. Build e distribuição

## 6.1 Ambiente de desenvolvimento
| Ferramenta | Versão mínima | Situação na máquina de desenvolvimento |
|---|---|---|
| Flutter (stable) | 3.41 | Instalado (3.41.7) |
| Dart | 3.11 | Instalado (3.11.5) |
| Visual Studio 2022, carga "Desenvolvimento para desktop com C++" | — | Instalado |
| Git | — | Instalado |
| VS Code com extensões Dart e Flutter | — | Recomendado |

Comandos do dia a dia (na raiz do workspace):
```bash
flutter pub get                                        # dependências de todos os pacotes
dart run build_runner watch -d                         # geração de código (drift, Riverpod)
flutter run -d windows                                 # roda o app
flutter test                                           # testes
flutter build windows --release                        # gera o executável
```

## 6.2 Instalador
| Opção | Prós | Contras | Status |
|---|---|---|---|
| **Inno Setup** | Gratuito, simples, instalador `.exe` clássico; não exige certificado | Sem atualização automática nativa; SmartScreen avisa "editor desconhecido" sem assinatura | Proposto (recomendado para a família) |
| **MSIX** (pacote `msix`) | Instalação e remoção limpas; atualização automática via arquivo `.appinstaller` | Exige certificado confiável (ou instalar o certificado manualmente) | Alternativa |
| ZIP portátil | Zero configuração | Sem atalho no menu Iniciar nem desinstalação | Só para testes |

**Assinatura de código:** sem certificado, o Windows mostra um aviso na primeira execução. Para uso da família isso é aceitável. Um certificado de assinatura (custo anual) só se justifica se o app for distribuído a terceiros.

Passo a passo para gerar o instalador: [Como gerar o instalador do Alicerce](../referencia/gerar-instalador-windows.md). O script está em [`installer/alicerce.iss`](../../installer/alicerce.iss).

## 6.3 Versionamento e atualização
- Identificador do app: **`br.com.dcbsys.alicerce`** (organização `br.com.dcbsys`). No Windows aparece como empresa no executável `alicerce.exe`; será o `applicationId` do Android, o bundle id do iOS e a identidade do MSIX quando essas plataformas entrarem.
- Versão semântica no `pubspec.yaml` do app (`1.0.0+1`), exibida em "Sobre".
- O esquema do banco tem numeração própria (`schemaVersion` do drift); o app migra ao abrir, com cópia de segurança antes ([Banco de dados §4.7](04-banco-de-dados.md#47-migrações)).
- Atualização na v1: baixar e rodar o novo instalador. Os dados ficam em `%APPDATA%\Alicerce` e não são tocados.

## 6.4 Integração contínua
Workflow em [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml), num runner Windows com o Flutter 3.41.7.

| Item | Proposta | Status |
|---|---|---|
| Onde hospedar o código | GitHub (`alicerce_finance`) | Aceito |
| A cada push | `dart format --set-exit-if-changed`, `flutter analyze`, `flutter test` (GitHub Actions) | Aceito |
| A cada versão (tag) | `flutter build windows --release` num runner Windows; executável como artefato (o instalador entra quando for escolhido) | Aceito |

## 6.5 Requisitos do computador da família
- Windows 10 (64 bits) ou 11
- Cerca de 100 MB livres para o app; o banco cresce poucos MB por ano
- Resolução mínima de 1280 × 720 (janela mínima de 1024 × 680)
