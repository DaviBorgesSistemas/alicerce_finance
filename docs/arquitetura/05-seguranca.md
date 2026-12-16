# 5. Segurança e privacidade

Dados financeiros da família são sensíveis. Na v1 tudo fica no computador, então a proteção principal é o **arquivo criptografado** e a **senha de abertura** ([ADR 0005](../adr/0005-banco-criptografado-e-senha.md)).

## 5.1 Senha e criptografia do banco
| Item | Decisão | Status |
|---|---|---|
| Criptografia | Arquivo SQLite inteiro com **SQLCipher 4** (AES-256, páginas autenticadas com HMAC) | Aceito |
| Derivação da chave | Feita pelo SQLCipher a partir da senha (PBKDF2-HMAC-SHA512, 256 mil iterações por padrão) | Aceito |
| Armazenamento da senha | **Nenhum**: a senha só existe na memória enquanto o app está aberto | Aceito |
| Senha mínima | 8 caracteres, com medidor de força na criação | Aceito |
| Senha errada | Mensagem genérica; espera crescente após 5 tentativas erradas | Aceito |
| Trocar senha | `PRAGMA rekey`, pedindo a senha atual | Aceito |
| Senha esquecida | **Sem recuperação**; só o backup restaura. Aviso claro e confirmação ao criar a senha. | Aceito |
| Bloqueio automático | Pedir a senha de novo após X minutos sem uso (padrão 15, ajustável) | Aceito |
| "Lembrar neste computador" | Guardar a chave no Cofre de Credenciais do Windows (DPAPI), opcional | Proposto (avaliar depois da v1) |

## 5.2 Backups
| Item | Decisão | Status |
|---|---|---|
| Formato | JSON versionado com todos os dados da família ([ADR 0008](../adr/0008-backup-por-exportacao-json.md)) | Aceito |
| Proteção do arquivo | Opção de **proteger o backup com senha** a cada exportação: AES-256-GCM, chave derivada com Argon2id ([ADR 0014](../adr/0014-backup-protegido-e-copia-automatica.md)). Sem senha, o backup sai legível e a tela avisa para guardá-lo em lugar seguro | Aceito |
| Lembrete | Aviso na Início quando o último backup tiver mais de 30 dias | Aceito |
| Cópia automática | Ao abrir o app, se a última cópia tem 7 dias ou mais, grava um backup **protegido pela senha do app** na pasta escolhida (ex.: OneDrive); a senha fica só na memória da sessão | Aceito |
| Teste de restauração | Importar um backup recém-gerado num banco temporário e comparar contagens e somas (teste automatizado, feito em `drift_backup_repository_test.dart`) | Aceito |
| Arquivo não confiável | Ao restaurar, só viram SQL tabelas e colunas que existem no esquema (valores sempre vinculados); limite de 100 MB; uma família por arquivo; tudo numa transação, com conferência das referências no fim. No CSV, texto que começa com `=`, `+`, `-` ou `@` é gravado como texto, para a planilha não executar fórmulas | Aceito |

## 5.3 Sincronização por pasta compartilhada
Aceito ([ADR 0009](../adr/0009-sincronizacao-por-pasta-compartilhada.md)). A pasta fica num serviço de terceiros (OneDrive, Drive...), então tudo o que vai para ela é criptografado.

| Item | Decisão | Status |
|---|---|---|
| Chave de sincronização | Aleatória, 256 bits, gerada no primeiro computador; guardada dentro do banco SQLCipher de cada computador | Aceito |
| Senha de sincronização | Comum à família, usada só para um computador novo entrar. Protege a cópia da chave em `household.json` (Argon2id + AES-256-GCM) | Aceito |
| Lotes e fotos | AES-256-GCM com a chave de sincronização; nonce aleatório por arquivo; cabeçalho (família, computador, número do lote, versões) autenticado junto | Aceito |
| O que fica visível na nuvem | Só nomes de arquivos (ids e números de lote), tamanhos e horários; nenhum valor, descrição ou nome | Aceito |
| Trocar a senha de sincronização | Recifra só a cópia da chave em `household.json`; os lotes não mudam | Aceito |
| Computador perdido ou roubado | Remover o computador da família e **trocar a chave** (gera chave nova e nova foto; os demais entram de novo com a senha) | Aceito |
| Arquivo adulterado | Rejeitado pela autenticação do GCM e registrado; a sincronização continua com os demais | Aceito |

## 5.4 Proteções do aplicativo
| Ameaça | Mitigação |
|---|---|
| Cópia do arquivo do banco | Criptografia SQLCipher |
| Injeção SQL | Consultas do drift são parametrizadas; SQL manual só com variáveis vinculadas |
| Arquivo de importação malicioso | Só CSV e OFX (`.csv`, `.ofx`, `.qfx`), limite de 10 MB (`maxStatementBytes`), leitura como texto; o arquivo nunca é executado. **Aceito** |
| Dados em logs | Logs sem valores, descrições, nomes ou senhas; só IDs e tipos de erro |
| Avisos do Windows | O Centro de Notificações guarda o histórico e aparece a quem está perto da tela: o aviso não leva valores em reais, só o nome do cartão, da categoria ou da parcela ([ADR 0015](../adr/0015-notificacoes-locais.md)) |
| Dependências vulneráveis | Revisão das dependências a cada atualização; poucas dependências |
| Instalador adulterado | Distribuição só pelo canal oficial; assinatura de código avaliada em [Build e distribuição](06-build-e-distribuicao.md) |
| Tela à vista | Opção de ocultar valores, como o "olho" dos apps de banco (Proposto) |

## 5.5 Minimização de dados
**Nunca armazenar:** número completo de cartão (só os 4 últimos dígitos), CVV, senhas de banco, CPF.

## 5.6 LGPD
Enquanto o sistema for só da família, é uso pessoal e doméstico, fora do escopo prático da LGPD. Se virar produto (com servidor), passam a valer: papel de controlador, política de privacidade e termos de uso, canal do encarregado de dados, exportação e exclusão de dados a pedido do titular e plano de resposta a incidentes.

## 5.7 Fase do servidor (referência)
Entram junto com o Serverpod: login por e-mail e senha com hash Argon2id, sessões revogáveis, limite de tentativas, TLS em toda comunicação, isolamento por família no PostgreSQL (Row Level Security) e backups criptografados do servidor. Os detalhes serão definidos no início dessa fase.
