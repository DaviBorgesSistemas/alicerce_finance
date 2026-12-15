# ADR 0011: Instalador do Windows com Inno Setup

- **Status:** Aceito
- **Data:** 2026-12-14
- **Decidido por:** Davi

## Contexto
A família precisa instalar o Alicerce no computador de casa sem depender do Flutter, de rede ou de conhecimento técnico. O app é 100% offline até a Fase 5: não há servidor de atualização, e a versão nova chega como um arquivo levado por pendrive ou nuvem e instalado à mão. O build do Flutter é uma pasta inteira (`alicerce.exe`, DLLs, incluindo `sqlcipher.dll`, e `data\`) e ainda precisa das DLLs do Visual C++ num Windows limpo.

## Decisão
O instalador do Windows é um `.exe` do **Inno Setup 6**, gerado pelo script `installer/build-installer.ps1`. Ele instala só para o usuário atual (sem pedir administrador) e atualiza por cima, porque usa sempre o mesmo `AppId`. A versão vem só do `pubspec.yaml` do app.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| MSIX (pacote `msix`) | Exige certificado confiável, ou instalar o certificado à mão em cada computador. A atualização automática pelo `.appinstaller` não serve num app sem rede |
| ZIP portátil | Sem atalho no menu Iniciar e sem desinstalação; fica só para testes |

## Consequências
- Positivas: gratuito, sem certificado; instalação e atualização simples; os dados em `%APPDATA%\Alicerce` não são tocados ao atualizar ou desinstalar.
- Negativas e custos: sem assinatura de código, o SmartScreen mostra "editor desconhecido" na primeira execução (aceitável para a família; reavaliar se o app for distribuído a terceiros). Quem gera o instalador precisa do Inno Setup 6 instalado.
- O que precisa acontecer a partir de agora: a cada versão, aumentar `version` no `pubspec.yaml` do app e rodar `installer/build-installer.ps1`. O instalador gerado (`installer/dist/`) não vai para o git. Quando o Android, o iOS ou a loja da Microsoft entrarem, a distribuição dessas plataformas vira outra decisão.
