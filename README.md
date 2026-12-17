# Alicerce

Sistema de finanças da família, em Flutter, para Windows. Os dados ficam só no computador, num banco criptografado.

## Tutorial: do projeto baixado ao app instalado
Para quem acabou de baixar o projeto num Windows 10 ou 11 de 64 bits. Digite os comandos no PowerShell ou no terminal do VS Code.

### 1. Instale os programas (uma vez por máquina)
```powershell
winget install Git.Git
winget install Python.Python.3.13
winget install JRSoftware.InnoSetup
winget install Microsoft.VisualStudio.2022.Community
```
- **Visual Studio:** abra o **Visual Studio Installer**, clique em **Modificar** e marque **Desenvolvimento para desktop com C++**. Sem isso o app não compila.
- **Flutter 3.41 ou mais novo:** siga o [guia oficial](https://docs.flutter.dev/install) e ponha a pasta `flutter\bin` no PATH.

Feche o terminal e abra outro, para ele achar os programas novos.

### 2. Instale o rps e o fvm (uma vez por máquina)
O rps roda os atalhos do projeto; o fvm instala a versão certa do Flutter.
```powershell
dart pub global activate rps
dart pub global activate fvm
```
Se depois o terminal não reconhecer `rps` ou `fvm`, ponha `%LOCALAPPDATA%\Pub\Cache\bin` no PATH e abra outro terminal.

### 3. Entre na pasta do projeto
```powershell
git clone https://github.com/DaviBorgesSistemas/alicerce_finance.git   # pule se já baixou
cd alicerce_finance
```
Todos os comandos `rps` só funcionam nessa pasta, a que tem o `rps.yaml`.

### 4. Prepare o projeto
```powershell
rps setup
```
Instala o Flutter do projeto, baixa as dependências e gera o código do banco. A primeira vez demora, porque baixa o Flutter inteiro. Deu certo se terminar com `Built with build_runner`.

### 5. Abra o app para testar
```powershell
rps start
```
O app abre numa janela. Para encerrar, feche a janela ou aperte `q` no terminal.

### 6. Confira se está tudo certo
```powershell
rps check
```
Leva alguns minutos. Deu certo se terminar com `Tudo certo.` Se aparecer `FALHOU`, o motivo vem logo abaixo.

### 7. Gere o instalador
```powershell
rps installer
```
O arquivo sai em `installer\dist\Alicerce-Setup.exe`. É versão nova de um app já instalado? Rode antes `rps bump patch`.

### 8. Instale
```powershell
.\installer\dist\Alicerce-Setup.exe
```
Para instalar em outro computador, copie só esse arquivo e dê dois cliques nele. Se aparecer "O Windows protegeu o computador", clique em **Mais informações** e em **Executar assim mesmo**: o aviso vem porque o instalador não tem assinatura.

Instalar por cima de uma versão antiga não apaga seus dados. Problemas nessa parte? Veja o [guia do instalador](docs/referencia/gerar-instalador-windows.md).

### No dia a dia
Depois de baixar mudanças do projeto, rode `rps setup` e `rps start`. Os passos 1 e 2 não se repetem.

## Comandos
Rode sempre na raiz do projeto. `rps ls` lista todos.

| Quero… | Comando |
|---|---|
| Abrir o app | `rps start` (Windows), `rps start-android` (celular), `rps start-web` (Chrome) |
| Baixar as dependências | `rps get` |
| Limpar o build e baixar as dependências | `rps clean` |
| Gerar o código do banco | `rps gen` (ou `rps gen-watch`, que gera a cada arquivo salvo) |
| Atualizar as cópias depois de mudar `schema.sql` ou `categorias-padrao.json` | `rps gen-reference` e depois `rps gen` |
| Formatar o código | `rps format` |
| Procurar erros sem rodar o app | `rps analyze` |
| Rodar todos os testes | `rps test` |
| Rodar os testes de um pacote | `rps test-core`, `rps test-data` ou `rps test-app` |
| Rodar só alguns testes | `rps test-core --name fatura` |
| Conferir tudo antes do commit | `rps check` |
| Medir o desempenho das consultas | `rps benchmark` |
| Aumentar a versão do app | `rps bump patch` (correção), `minor` (novidade) ou `major` (mudança grande) |
| Gerar o instalador | `rps installer` ([guia](docs/referencia/gerar-instalador-windows.md)) |
| Gerar o APK do Android | `rps android` ([guia](docs/referencia/distribuir-android-e-web.md)) |
| Voltar o app à tela de cadastro | `rps reset-data`, com o app fechado; guarda uma cópia do banco |

Os comandos usam o Flutter da versão escrita no `.fvmrc`, instalado pelo [fvm](https://fvm.app), não o do PATH.

## Criar um comando
Acrescente uma entrada em `scripts:` no [`rps.yaml`](rps.yaml), com `$script` e `$description`:
- **Só Flutter ou Dart:** escreva o comando direto, com `fvm flutter` ou `fvm dart`. Ligue os passos com `&&`, que para na primeira falha.
- **Tem lógica própria:** crie um script em Python em [`scripts/`](scripts/) e aponte a entrada para ele.

## Documentação
Arquitetura, decisões e roadmap: [`docs/`](docs/README.md).
