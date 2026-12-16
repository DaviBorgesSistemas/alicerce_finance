# ADR 0014: Backup protegido por senha, lembrete e cópia automática

- **Status:** Aceito
- **Data:** 2026-12-16
- **Decidido por:** Davi

## Contexto
O [ADR 0008](0008-backup-por-exportacao-json.md) definiu o backup em JSON, mas deixou três pontos em aberto: o arquivo sai legível, ninguém lembra de fazer backup e a cópia depende de a família agir. A [Segurança 5.2](../arquitetura/05-seguranca.md#52-backups) propunha senha no arquivo (AES-256-GCM), lembrete e cópia numa pasta escolhida (ex.: OneDrive).

## Decisão
1. **Senha no arquivo.** Opcional a cada backup manual (campo vazio = "Salvar sem senha"). Chave derivada da senha com **Argon2id** (19 MiB, 2 passadas, 1 faixa; o custo vai no cabeçalho do arquivo) e conteúdo cifrado com **AES-256-GCM**. Sal e nonce aleatórios por arquivo; o cabeçalho entra na autenticação do GCM. Senha errada e arquivo adulterado dão a mesma mensagem (o GCM não distingue). Custo vindo de um arquivo é limitado (até 256 MiB, 10 passadas) para um arquivo hostil não travar o computador. Biblioteca: pacote `cryptography` (Dart puro), no `alicerce_data`; a derivação roda em outro isolate. O arquivo protegido recebe o sufixo `-protegido` no nome.
2. **Lembrete.** Cartão na Início quando o último backup (manual ou automático) tem mais de **30 dias**, com "Fazer backup agora"; fixo, sem configuração. Sem nenhum backup, conta a partir da criação da família.
3. **Cópia automática.** A família escolhe uma pasta em "Backup automático" (menu da família). **Ao abrir o app** (depois de digitar a senha), se a última cópia na pasta tem **7 dias ou mais** (ou nunca houve), o app grava `alicerce-backup-AAAA-MM-DD-protegido.json`. A cópia automática é **sempre protegida pela senha do app**, mantida só na memória da sessão (nunca em disco), então roda depois do desbloqueio. Pasta que sumiu vira um aviso; o lembrete continua valendo. Não intercepta o fechamento da janela.
4. **Preferências** (pasta, último backup, última cópia) ficam em `settings`, chave `backup`: local, fora da sincronização e do backup.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| PBKDF2 com `pointycastle` | Argon2id resiste melhor a ataque com placa de vídeo; `cryptography` já serve à sincronização (Segurança 5.3) |
| Copiar ao fechar o app | Interceptar o fechamento da janela no Windows é frágil e atrasa a saída |
| Senha própria do backup também na cópia automática | Exigiria pedir a senha a cada cópia |
| Cópia automática sem senha | Deixaria dados financeiros legíveis numa pasta de nuvem |

## Consequências
- Positivas: backup em nuvem sem expor os dados; restaurar pede só a senha usada ao salvar (a do app, no caso da cópia automática).
- Negativas e custos: senha do backup esquecida = backup perdido (o aviso diz isso); trocar a senha do app não recifra cópias antigas, que continuam com a senha antiga; as cópias da pasta não são apagadas (uma por semana).
- O que precisa acontecer a partir de agora: a Fase 6 pode reaproveitar `cryptography` para os lotes da sincronização.
