# ADR 0017: Banco criptografado no navegador com SQLite3 Multiple Ciphers

- **Status:** Aceito
- **Data:** 2026-12-17
- **Decidido por:** Davi

## Contexto
No desktop e no celular o banco é cifrado pelo SQLCipher ([ADR 0005](0005-banco-criptografado-e-senha.md)). O SQLCipher não existe no navegador, mas o banco da família não pode ficar legível no armazenamento do navegador (IndexedDB), que qualquer extensão ou pessoa com acesso ao perfil do navegador consegue ler.

## Decisão
1. A web usa o **SQLite3 Multiple Ciphers** compilado para WebAssembly (`sqlite3mc.wasm`, publicado pelo pacote `sqlite3` na mesma versão que o app usa). A senha entra pelo mesmo `PRAGMA key` do desktop; o código que destrava o banco é um só para as três plataformas.
2. O arquivo fica no **IndexedDB** do navegador, aberto na thread principal (`WasmDatabase` do drift com `IndexedDbFileSystem`), sem worker: o worker do drift abre o banco sem dar chance de informar a chave.
3. **Esta cifra não é a do SQLCipher** (por padrão, ChaCha20): o arquivo do navegador não abre no desktop e vice-versa. Os dados andam entre plataformas pelo backup JSON (e, depois, pela sincronização), como já estava previsto.
4. O `sqlite3mc.wasm` vai junto do app (`apps/alicerce_app/web/`), sem baixar nada em tempo de execução.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Cifrar o arquivo inteiro por fora (Argon2id + AES-GCM) | Lenta com bancos grandes e deixa o arquivo decifrado na memória o tempo todo |
| SQLite comum e só um aviso | Contraria a regra de banco sempre criptografado |
| Worker do drift com a cifra | Exige compilar um worker próprio só para injetar a chave; mais peças sem ganho para uma família |

## Consequências
- Positivas: uma regra de senha para as três plataformas; o arquivo no navegador é ilegível sem a senha.
- Negativas e custos: `sqlite3mc.wasm` tem cerca de 0,8 MB a mais para baixar; sem worker, o banco roda na thread da tela e a gravação no IndexedDB é mais lenta que em disco; duas abas abertas ao mesmo tempo podem corromper o banco (não há trava entre abas); limpar os dados do site apaga o banco, então o backup JSON é a única cópia segura.
- O que precisa acontecer a partir de agora: item "Ajustar importação e backup para plataformas sem acesso livre a pastas" (baixar e enviar arquivos pelo navegador); avisar na web que limpar os dados do site apaga o banco.
