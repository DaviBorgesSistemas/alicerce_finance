# ADR 0019: Contas de acesso por pessoa e chave de recuperação

- **Status:** Aceito (o desenho abaixo, em "A confirmar", pede sua revisão antes do código)
- **Data:** 2026-12-17
- **Decidido por:** Davi
- **Muda em parte:** [ADR 0005](0005-banco-criptografado-e-senha.md), que dizia "a senha é a chave do banco" e "senha esquecida não tem recuperação"

## Contexto
Hoje há uma senha só para a família, e ela é a própria chave do banco. Perdê-la significa perder os dados, e trocá-la recriptografa o banco inteiro. O Davi quer **login e senha por pessoa** e **recuperação de senha**, ainda sem servidor e sem e-mail. Com o banco criptografado, recuperar sem a senha só é possível se existir um segredo de recuperação guardado fora do app.

## Decisão
- **O banco passa a abrir com uma chave aleatória de 256 bits** (a "chave dos dados"), gerada na criação da família. Ninguém digita essa chave.
- **Cada titular tem uma conta:** login (nome de usuário) e senha. A senha deriva (Argon2id) uma chave que **cifra a chave dos dados** (AES-256-GCM). O resultado fica num arquivo `acesso.json` ao lado do banco: uma entrada por conta (login, sal, custo, chave dos dados cifrada).
- **Trocar a senha** cifra de novo só a chave dos dados daquela conta; o banco não é recriptografado.
- **Chave de recuperação:** ao criar a família, o app mostra **uma vez** uma chave de 24 caracteres (para imprimir ou guardar). Ela cifra uma cópia da chave dos dados no mesmo arquivo. "Esqueci a senha" pede o login e a chave de recuperação e define uma senha nova. A chave usada é trocada por outra, que o app mostra de novo.
- **Perdeu a senha e a chave de recuperação:** só o backup restaura, como hoje ([ADR 0008](0008-backup-por-exportacao-json.md), [ADR 0014](0014-backup-protegido-e-copia-automatica.md)).
- **Migração:** quem já tem banco abre com a senha atual, escolhe o login, o app passa o banco para a chave aleatória (cópia `alicerce.db.bak-v<N>` antes), cria a conta e mostra a chave de recuperação.
- **Espera crescente** após 5 senhas erradas, por conta, como já está em [Segurança 5.1](../arquitetura/05-seguranca.md#51-senha-e-criptografia-do-banco).

## A confirmar
- O login é só um nome de usuário local (sem e-mail); no servidor da Fase 7 ele pode virar o e-mail.
- Só **titulares** têm conta; dependentes não entram no app.
- Um titular logado pode **definir uma senha nova para outro titular** (sem a chave de recuperação)? Recomendado: sim, é o caso comum de "minha esposa esqueceu".
- Bloqueio por inatividade passa a voltar à tela de login da mesma pessoa.
- No navegador a chave bruta precisa funcionar no SQLite3 Multiple Ciphers ([ADR 0017](0017-banco-no-navegador-com-sqlite3-multiple-ciphers.md)); testar antes de implementar.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Um login só para a família, senha continua sendo a chave | Não dá para ter senhas diferentes por pessoa nem recuperar |
| Pergunta secreta ou código por e-mail | Sem servidor não há e-mail, e pergunta secreta enfraquece a criptografia |
| Guardar a chave dos dados no Cofre do Windows | Abre sem senha para quem usa a conta do Windows (alternativa já rejeitada no ADR 0005) |

## Consequências
- Positivas: senha por pessoa, troca de senha instantânea, recuperação sem servidor e sem enfraquecer a criptografia.
- Negativas e custos: o arquivo `acesso.json` passa a ser parte dos dados (apagá-lo sem a chave de recuperação deixa o banco ilegível; entra no backup e na cópia de segurança antes de migrar); quem tem a chave de recuperação abre tudo, então ela precisa ser guardada como um segredo; a migração do banco existente exige teste em todas as plataformas.
- O que precisa acontecer a partir de agora: atualizar [Segurança 5.1](../arquitetura/05-seguranca.md#51-senha-e-criptografia-do-banco), o [banco](../arquitetura/04-banco-de-dados.md) e marcar o ADR 0005 como parcialmente substituído quando o código entrar.
