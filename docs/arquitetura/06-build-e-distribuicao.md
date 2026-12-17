# 6. Build e distribuição

## 6.1 Ambiente de desenvolvimento
| Ferramenta | Versão mínima | Situação na máquina de desenvolvimento |
|---|---|---|
| Flutter do projeto (`.fvmrc`) | 3.44.4 | Instalado pelo [fvm](https://fvm.app), que o `rps setup` chama |
| Dart no PATH (vem com o Flutter 3.41 ou mais novo), para rodar o rps | 3.11 | Instalado (3.11.5) |
| Python, para rodar os scripts | 3.10 | Instalado (3.13.3) |
| Visual Studio 2022, carga "Desenvolvimento para desktop com C++" | — | Instalado |
| Git | — | Instalado |
| VS Code com extensões Dart e Flutter | — | Recomendado |
| [rps](https://pub.dev/packages/rps) (`dart pub global activate rps`) | 0.11 | Instalado (0.10.1; atualizar) |

Comandos do dia a dia (na raiz do workspace), com o rps. Os comandos completos estão no [`rps.yaml`](../../rps.yaml); `rps ls` lista todos.
```powershell
rps setup        # máquina nova: Flutter do projeto, dependências e código gerado
rps get          # dependências de todos os pacotes
rps clean        # apaga os arquivos de build e baixa as dependências
rps gen          # geração de código do drift (rps gen-watch fica observando)
rps start        # roda o app no Windows (start-android no celular, start-web no Chrome)
rps test         # todos os testes (um pacote só: test-core, test-data, test-app)
rps check        # verificação completa antes de entregar
rps bump minor   # aumenta a versão do app (patch, minor ou major)
rps installer    # gera o executável e o instalador do Windows
rps android      # gera o APK assinado (antes, uma vez: rps android-key)
rps reset-data   # volta o app à tela de cadastro, guardando uma cópia do banco
```
Os comandos chamam `fvm flutter` e `fvm dart`, que usam a versão do `.fvmrc`, não a do PATH. O que tem lógica própria fica em [`scripts/`](../../scripts/), em Python. A CI não usa o rps: chama os comandos direto.

## 6.2 Instalador
| Opção | Prós | Contras | Status |
|---|---|---|---|
| **Inno Setup** | Gratuito, simples, instalador `.exe` clássico; não exige certificado | Sem atualização automática nativa; SmartScreen avisa "editor desconhecido" sem assinatura | **Aceito** ([ADR 0011](../adr/0011-instalador-inno-setup.md)) |
| **MSIX** (pacote `msix`) | Instalação e remoção limpas; atualização automática via arquivo `.appinstaller` | Exige certificado confiável (ou instalar o certificado manualmente) | Descartado |
| ZIP portátil | Zero configuração | Sem atalho no menu Iniciar nem desinstalação | Só para testes |

**Assinatura de código:** sem certificado, o Windows mostra um aviso na primeira execução. Para uso da família isso é aceitável. Um certificado de assinatura (custo anual) só se justifica se o app for distribuído a terceiros.

O instalador sai com um comando, na raiz: `rps installer` (build de release, DLLs do Visual C++ e compilação do [`installer/alicerce.iss`](../../installer/alicerce.iss) com a versão do `pubspec.yaml`). Passo a passo e problemas comuns: [Como gerar o instalador do Alicerce](../referencia/gerar-instalador-windows.md).

## 6.3 Versionamento e atualização
- Identificador do app: **`br.com.dcbsys.alicerce`** (organização `br.com.dcbsys`). No Windows aparece como empresa no executável `alicerce.exe`; será o `applicationId` do Android, o bundle id do iOS e a identidade do MSIX quando essas plataformas entrarem.
- Versão semântica no `pubspec.yaml` do app (`1.0.0+1`), exibida em "Sobre".
- O esquema do banco tem numeração própria (`schemaVersion` do drift); o app migra ao abrir, com cópia de segurança antes ([Banco de dados §4.7](04-banco-de-dados.md#47-migrações)).
- A versão do instalador vem só do `pubspec.yaml` (a parte `X.Y.Z`); o script a passa ao Inno Setup.
- Atualização na v1: baixar e rodar o novo instalador. Os dados ficam em `%APPDATA%\Alicerce` e não são tocados.

## 6.4 Integração contínua
Workflow em [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml), num runner Windows com o Flutter 3.44.4.

| Item | Proposta | Status |
|---|---|---|
| Onde hospedar o código | GitHub (`alicerce_finance`) | Aceito |
| A cada push | `dart format --set-exit-if-changed`, `flutter analyze`, `flutter test` (GitHub Actions) | Aceito |
| A cada versão (tag) | `flutter build windows --release` num runner Windows; executável como artefato (o instalador entra quando for escolhido) | Aceito |

## 6.4.1 Celular (Android e iOS)
- **Distribuição:** interna, sem lojas ([ADR 0018](../adr/0018-distribuicao-interna-sem-lojas.md)). `rps android-key` cria a chave de assinatura (uma vez; guarde uma cópia) e `rps android` gera `installer/dist/Alicerce-<versão>.apk`, assinado. Passo a passo: [Como gerar o APK do Android e o site](../referencia/distribuir-android-e-web.md).
- **Android:** `fvm flutter build apk --debug` no Windows (precisa do Android SDK; o Gradle baixa o resto). O banco é cifrado pelo SQLCipher que o pacote `sqlite3` compila para o aparelho (`libsqlcipher.so`) e fica na pasta privada do app.
- **iOS:** só compila num Mac com Xcode (`flutter build ios`); não dá para gerar no Windows.
- Identificador nas duas: `br.com.dcbsys.alicerce`.
- **Web:** `rps start-web` abre no Chrome; `rps build-web` gera `apps/alicerce_app/build/web`. O banco é cifrado pelo SQLite3 Multiple Ciphers em WebAssembly ([ADR 0017](../adr/0017-banco-no-navegador-com-sqlite3-multiple-ciphers.md)); o `sqlite3mc.wasm` em `web/` precisa ser o da versão do pacote `sqlite3` (`pubspec.lock`). `rps test-web` roda os testes do banco no Chrome. A publicação do site fica para a Fase 7.

## 6.5 Requisitos do computador da família
- Windows 10 (64 bits) ou 11
- Cerca de 100 MB livres para o app; o banco cresce poucos MB por ano
- Resolução mínima de 1280 × 720 (janela mínima de 1024 × 680)
