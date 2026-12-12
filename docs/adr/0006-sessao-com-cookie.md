# ADR 0006: Login por e-mail e senha com sessão em cookie httpOnly

- **Status:** Aceito (login por e-mail e senha) · Proposto (mecanismo de sessão)
- **Data:** 2026-12-12
- **Decidido por:** Davi (método de login)

## Contexto
O login será por **e-mail e senha** (decisão sua). Falta definir como manter a sessão no navegador com segurança, numa SPA servida no mesmo domínio da API.

## Decisão
- Senhas com hash **Argon2id**.
- Ao entrar, a API gera um token aleatório de 256 bits e o envia em cookie `HttpOnly; Secure; SameSite=Strict`. No banco fica só o hash (`sessions.id_hash`).
- Revogação imediata (logout, troca de senha, "sair de todos os dispositivos") apagando as linhas da sessão.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| JWT no `localStorage` | Exposto a XSS; difícil de revogar |
| JWT em cookie | Resolve o XSS, mas a revogação continua difícil; sem vantagem com uma API só |
| Provedor externo (Auth0, Clerk, Cognito) | Custo por usuário e dependência; desnecessário para e-mail e senha |

## Consequências
- Positivas: simples, revogável, imune a roubo de token por JavaScript.
- Negativas: uma consulta ao banco por requisição (desprezível; pode ganhar cache em memória).
- Login com Google e verificação em duas etapas podem ser adicionados depois sem mudar este modelo.
