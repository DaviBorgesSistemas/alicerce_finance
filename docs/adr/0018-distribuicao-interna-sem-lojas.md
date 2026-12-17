# ADR 0018: Distribuição interna, sem lojas

- **Status:** Aceito
- **Data:** 2026-12-17
- **Decidido por:** Davi

## Contexto
O app roda no Windows, no Android, no iPhone (ainda sem build) e no navegador, sempre offline. A família é a única usuária. As lojas pedem contas pagas, ficha, política de privacidade e revisão, e o iOS ainda exige um Mac.

## Decisão
- **Windows:** instalador do Inno Setup ([ADR 0011](0011-instalador-inno-setup.md)).
- **Android:** APK de release assinado por uma chave própria, gerado por `rps android` e instalado direto (arquivo por pendrive, nuvem ou mensagem). A chave fica fora do git, em `%USERPROFILE%\.alicerce`.
- **iOS:** fora desta decisão. Fica para quando houver um Mac e a família quiser (TestFlight ou conta de desenvolvedor).
- **Web:** só o build (`rps build-web`) está pronto; **não será publicada agora**. A hospedagem entra na Fase 7, junto com o servidor.
- Nenhuma loja.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Google Play (teste interno) | US$ 25 de conta, ficha e política de privacidade, sem ganho para uma família |
| App Store e Microsoft Store | Contas pagas, revisão e um Mac; trabalho grande para o uso atual |
| Assinar com a chave de debug | Cada computador tem a sua; o Android recusaria atualizar o app por cima |

## Consequências
- Positivas: custo zero e sem depender de revisão de loja.
- Negativas e custos: sem atualização automática (a versão nova é um APK novo, instalado por cima); a primeira instalação pede liberar "fontes desconhecidas"; o Play Protect pode avisar sobre app fora da loja.
- **Risco principal:** quem perde a chave de assinatura não consegue mais atualizar o app instalado. Teria de desinstalar (apagando o banco) e restaurar de um backup. A cópia do `.jks` e da senha precisa ficar fora do computador.
- A cada versão: `rps bump`, `rps installer` e `rps android`.
