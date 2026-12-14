# Como gerar o instalador do Alicerce (Windows)

Passo a passo para gerar o `Alicerce-Setup.exe` à mão. A escolha do Inno Setup está em [Build e distribuição, 6.2](../arquitetura/06-build-e-distribuicao.md#62-instalador).

## Pré-requisitos
- Flutter **3.44.4**, a versão do projeto (`.fvmrc`). Está em `.fvm\versions\3.44.4`. O `flutter` do PATH pode ser mais antigo e falha com "requires SDK version ^3.11.0".
- [Inno Setup 6](https://jrsoftware.org/isinfo.php) instalado.

## 1. Gerar o build de release
```powershell
cd C:\Projetos\mine\alicerce_finance\apps\alicerce_app
..\..\.fvm\versions\3.44.4\bin\flutter.bat build windows --release
```
Com o FVM no PATH, `fvm flutter build windows --release` faz o mesmo.

O resultado fica em `apps\alicerce_app\build\windows\x64\runner\Release\`. Essa pasta inteira é o app: `alicerce.exe`, as `.dll` (incluindo `sqlcipher.dll`) e a pasta `data\`. Copiar só o `.exe` não funciona.

> O ícone vem de `apps\alicerce_app\windows\runner\resources\app_icon.ico`. Se trocar o ícone e o antigo continuar aparecendo, apague `apps\alicerce_app\build\windows` e gere de novo.

## 2. Copiar as DLLs do Visual C++
Essas três DLLs não vêm no build. Sem elas, o app pode não abrir num Windows limpo.
```powershell
$release = "C:\Projetos\mine\alicerce_finance\apps\alicerce_app\build\windows\x64\runner\Release"
"msvcp140.dll","vcruntime140.dll","vcruntime140_1.dll" | ForEach-Object { Copy-Item "C:\Windows\System32\$_" $release }
```
Refaça este passo sempre que apagar a pasta `build`.

## 3. Testar o build
Dê duplo clique em `Release\alicerce.exe`. O app deve abrir e abrir o banco normalmente. O teste que vale é numa máquina sem o Flutter instalado.

## 4. Compilar o instalador
1. Abra [`installer\alicerce.iss`](../../installer/alicerce.iss) (duplo clique abre no Inno Setup).
2. Aperte **Ctrl+F9** (Build > Compile).
3. O instalador sai em `installer\dist\Alicerce-Setup.exe`.

Pela linha de comando: `iscc installer\alicerce.iss`.

## 5. Instalar no computador da família
1. Copie o `Alicerce-Setup.exe` por pendrive ou nuvem e dê duplo clique.
2. Se aparecer "O Windows protegeu o computador", clique em **Mais informações** e depois em **Executar assim mesmo**. O aviso é esperado: o instalador não tem assinatura de código.
3. Abra o app e restaure o backup ou importe a planilha, se for o caso.

## Nova versão
1. Aumente `AppVersion` no `alicerce.iss` (e a versão no `pubspec.yaml` do app).
2. Repita os passos 1 a 4.
3. Rode o novo instalador no computador da família. O `AppId` é o mesmo, então ele atualiza por cima.

Os dados ficam em `%APPDATA%\Alicerce`, fora da pasta do programa, e não são tocados ao atualizar ou desinstalar.

## Resetar os dados (voltar à tela de cadastro)
O banco criptografado (senha e cadastro) é o arquivo `%APPDATA%\Alicerce\alicerce.db`. Com o app **fechado**:

```powershell
# Reversível: guarda uma cópia (o horário no nome evita colidir com um .bak anterior)
Rename-Item "$env:APPDATA\Alicerce\alicerce.db" ("alicerce.db.bak-" + (Get-Date -Format "yyyyMMdd-HHmmss"))

# Definitivo
Remove-Item "$env:APPDATA\Alicerce\alicerce.db"
```
Ao abrir o app de novo, ele volta ao cadastro inicial.

- O `flutter run` e o app instalado usam **o mesmo arquivo**. Resetar apaga também os dados de desenvolvimento.
- Para testar o instalador como a família vai ver, resete antes.
- A pasta `Alicerce` também guarda o `janela.json` (posição da janela), que não é banco e pode ficar.

## Problemas comuns
| Sintoma | Causa e correção |
|---|---|
| `requires SDK version ^3.11.0` | Usou o `flutter` do PATH. Use o do `.fvm` (passo 1). |
| App não abre numa máquina limpa | Faltam as DLLs do Visual C++ (passo 2). |
| Ícone antigo no `.exe` | Build em cache. Apague `build\windows` e gere de novo. |
| Inno Setup não acha os arquivos | O build não foi gerado, ou a pasta `build` foi apagada depois. Refaça os passos 1 e 2. |
| Aviso "editor desconhecido" | Falta de assinatura de código. Siga o passo 5. |
