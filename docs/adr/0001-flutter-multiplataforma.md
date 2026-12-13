# ADR 0001: Flutter (Dart) como plataforma única, começando pelo desktop Windows

- **Status:** Aceito
- **Data:** 2026-12-12
- **Decidido por:** Davi

## Contexto
Não queremos pagar hospedagem agora, então o sistema começa como **aplicativo desktop**. Mais tarde ele precisa rodar no **celular e na web sem reescrever o código** para cada plataforma. O projeto é mantido por uma pessoa.

## Decisão
Usar **Flutter (Dart)** para todo o aplicativo.
- **v1:** apenas **Windows**.
- **Depois:** Android, iOS, web, macOS e Linux, a partir do mesmo código.
- O protótipo HTML (`prototipo/alicerce/`) é **só referência visual**: o código dele não é reaproveitado.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| React + Tauri (desktop) | Bom no desktop, mas o celular exigiria outra base (React Native ou PWA) |
| PWA em TypeScript | Depende de servidor e hospedagem desde o início |
| .NET MAUI | Ecossistema menor para web; C# no cliente e no servidor sem ganho claro |
| Kotlin Multiplatform | Interface compartilhada (Compose) ainda menos madura no desktop e na web |

## Consequências
- Positivas: uma linguagem e um código para todas as plataformas; regras de negócio em Dart reaproveitáveis pelo servidor futuro (Serverpod, ver [ADR 0006](0006-esquema-pronto-para-sincronizacao.md)).
- Negativas: a interface é desenhada pelo Flutter (não é HTML), então a web fica mais pesada que um site comum; o visual do protótipo precisa ser reconstruído em widgets.
- A partir de agora: os layouts são pensados de forma responsiva desde a v1 (janela redimensionável no desktop), para facilitar a chegada do celular.
