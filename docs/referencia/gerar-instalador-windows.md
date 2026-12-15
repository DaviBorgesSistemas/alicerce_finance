# Como gerar o instalador do Alicerce (Windows)

Passo a passo para gerar o `Alicerce-Setup.exe` à mão. A escolha do Inno Setup está em [Build e distribuição, 6.2](../arquitetura/06-build-e-distribuicao.md#62-instalador).

## Pré-requisitos
- Flutter **3.44.4**, a versão do projeto (`.fvmrc`). O script usa o de `.fvm\versions\3.44.4` se existir; senão, usa o `flutter` do PATH e avisa. Um Flutter antigo demais falha com "requires SDK version ^3.11.0".
- [Inno Setup 6](https://jrsoftware.org/isinfo.php) instalado (`winget install JRSoftware.InnoSetup`).

## 1 a 4. Gerar o instalador (um comando)
Na raiz do projeto, no PowerShell:
```powershell
.\installer\build-installer.ps1
```
O script:
1. faz o build de release em `apps\alicerce_app\build\windows\x64\runner\Release\`. Essa pasta inteira é o app: `alicerce.exe`, as `.dll` (incluindo `sqlcipher.dll`) e a pasta `data\`. Copiar só o `.exe` não funciona;
2. copia para ela as DLLs do Visual C++ (`msvcp140.dll`, `vcruntime140.dll`, `vcruntime140_1.dll`), que não vêm no build e sem as quais o app pode não abrir num Windows limpo;
3. compila [`installer\alicerce.iss`](../../installer/alicerce.iss) com a versão do `pubspec.yaml` do app;
4. deixa o instalador em `installer\dist\Alicerce-Setup.exe` (fora do git).

Se o PowerShell recusar o script ("a execução de scripts foi desabilitada"), rode uma vez `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`.

> O ícone vem de `apps\alicerce_app\windows\runner\resources\app_icon.ico`. Se trocar o ícone e o antigo continuar aparecendo, apague `apps\alicerce_app\build\windows` e gere de novo.

Antes de levar para a família, dê duplo clique em `Release\alicerce.exe` e confira se o app abre. O teste que vale é numa máquina sem o Flutter instalado.

## 5. Instalar no computador da família
1. Copie o `Alicerce-Setup.exe` por pendrive ou nuvem e dê duplo clique.
2. Se aparecer "O Windows protegeu o computador", clique em **Mais informações** e depois em **Executar assim mesmo**. O aviso é esperado: o instalador não tem assinatura de código.
3. Abra o app e restaure o backup ou importe a planilha, se for o caso.

## Nova versão
1. Aumente `version` no `pubspec.yaml` do app (ex.: `1.0.0+1` → `1.1.0+2`). É a única fonte da versão; o `alicerce.iss` a recebe do script.
2. Rode `.\installer\build-installer.ps1`.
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
| `requires SDK version ^3.11.0` | O `flutter` do PATH é antigo. Rode `fvm install` na raiz para o script usar o do projeto. |
| App não abre numa máquina limpa | Faltam as DLLs do Visual C++. Gere pelo script, que as copia. |
| Ícone antigo no `.exe` | Build em cache. Apague `build\windows` e gere de novo. |
| "Inno Setup 6 não encontrado" | Instale com `winget install JRSoftware.InnoSetup`. |
| Inno Setup não acha os arquivos | Compilou o `.iss` direto, sem o build. Use o script. |
| Aviso "editor desconhecido" | Falta de assinatura de código. Siga o passo 5. |
