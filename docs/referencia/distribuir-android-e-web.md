# Como gerar o APK do Android e o site

A decisão de não usar lojas está no [ADR 0018](../adr/0018-distribuicao-interna-sem-lojas.md). O instalador do Windows tem [guia próprio](gerar-instalador-windows.md).

## Pré-requisitos
- Flutter do projeto (`rps setup`), Android SDK e JDK 17 (o `keytool` vem com ele).

## Android: criar a chave (uma vez só)
```powershell
rps android-key
```
O script pede uma senha (8 caracteres ou mais) e cria:
- `%USERPROFILE%\.alicerce\alicerce-release.jks`, a chave, válida por cerca de 27 anos;
- `apps\alicerce_app\android\key.properties`, que diz ao Gradle onde está a chave e a senha (o git ignora os dois).

**Guarde agora uma cópia do `.jks` e da senha fora deste computador** (nuvem pessoal ou pendrive). Sem a chave não dá para atualizar o app já instalado: o Android recusa um APK assinado por outra chave, e a família teria de desinstalar, perdendo o banco, e restaurar um backup. Em outro computador, copie o `.jks` e crie o `key.properties` com este formato:
```properties
storeFile=C:/caminho/alicerce-release.jks
storePassword=...
keyAlias=alicerce
keyPassword=...
```

## Android: gerar o APK
```powershell
rps bump minor   # só se for versão nova (o Android precisa de um número de build maior)
rps android
```
O APK sai em `installer\dist\Alicerce-<versão>.apk` (cerca de 80 MB, com todas as arquiteturas; fora do git). Sem o `key.properties`, o script para e avisa.

## Android: instalar
1. Leve o arquivo ao celular (cabo, nuvem ou mensagem) e abra.
2. Na primeira vez, o Android pede para liberar a instalação de apps desta origem. Libere só para o app que usou (Arquivos, Drive...).
3. Se o Play Protect avisar, escolha **Instalar mesmo assim**.
4. Uma versão nova se instala por cima; os dados ficam no aparelho.

## Web (só o build)
```powershell
rps build-web
```
Gera `apps\alicerce_app\build\web` (cerca de 3 minutos). A publicação ficou para a Fase 7. Para testar, sirva a pasta com qualquer servidor estático (`python -m http.server` dentro dela); abrir o `index.html` direto não funciona.

## iOS
Não há build: exige um Mac com Xcode e conta de desenvolvedor da Apple.
