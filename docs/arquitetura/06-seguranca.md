# 6. Segurança e privacidade

Dados financeiros de uma família são sensíveis. Se o sistema for vendido, passam a ser dados de terceiros sob a LGPD. A segurança é requisito da versão 1, não um item para depois.

## 6.1 Autenticação (e-mail e senha)
| Item | Decisão |
|---|---|
| Senha | Mínimo de 10 caracteres; checagem contra senhas vazadas comuns (lista local, sem enviar a senha para fora) |
| Hash | **Argon2id** (`@node-rs/argon2`), parâmetros OWASP (m=19 MiB, t=2, p=1) |
| Sessão | Token aleatório de 256 bits no cookie `alicerce_session`. O banco guarda só o **SHA-256** (`sessions.id_hash`). |
| Cookie | `HttpOnly; Secure; SameSite=Strict; Path=/` · expira em 30 dias, renovado com o uso; 12 h de inatividade em dispositivo não confiável (opcional) |
| Por que não JWT | Sessão em banco permite revogar na hora (logout, troca de senha, "sair de todos os dispositivos") ([ADR 0006](../adr/0006-sessao-com-cookie.md)) |
| Força bruta | Rate limit por IP e por e-mail (`@fastify/rate-limit`) e bloqueio temporário após 10 falhas (`users.locked_until`) |
| Redefinição de senha | Token de uso único, 30 min, só o hash é armazenado. Resposta idêntica exista ou não o e-mail. Todas as sessões são revogadas ao redefinir. |
| Confirmação de e-mail | Obrigatória antes de convidar outros titulares |
| Evolução prevista | Verificação em duas etapas (TOTP) e login com Google podem ser adicionados sem mudar o modelo (novas tabelas `user_totp` e `user_identities`) |

## 6.2 Autorização
- **Família:** toda requisição resolve `householdId` pela sessão e confere `household_members`.
- **Papéis:**

| Ação | owner | admin | member | viewer |
|---|:-:|:-:|:-:|:-:|
| Ver tudo da família | ✓ | ✓ | ✓ | ✓ |
| Criar e editar lançamentos, plano, contas | ✓ | ✓ | ✓ | — |
| Gerenciar categorias e regras | ✓ | ✓ | ✓ | — |
| Convidar e remover membros | ✓ | ✓ | — | — |
| Excluir a família, exportar tudo | ✓ | — | — | — |

- **Isolamento no banco:** FKs compostas + Row Level Security ([banco de dados §4.2](04-banco-de-dados.md#42-multifamília-multi-tenant)). Testado: sem `app.household_id` nenhuma linha é devolvida.
- **Respostas:** recurso de outra família devolve **404**, nunca 403, para não revelar que existe.

## 6.3 Proteções da aplicação
| Ameaça | Mitigação |
|---|---|
| CSRF | SameSite=Strict + cabeçalho `X-Requested-With` obrigatório em escrita |
| XSS | React escapa por padrão; proibido `dangerouslySetInnerHTML` com dados do usuário; Content-Security-Policy restritiva no Caddy |
| Injeção SQL | Prisma e consultas parametrizadas; SQL cru só com `$queryRaw` usando template tags |
| Upload malicioso | Só CSV/OFX, limite de 5 MB, interpretação no worker (fora da requisição), o arquivo nunca é executado |
| Cabeçalhos | HSTS, `X-Content-Type-Options`, `Referrer-Policy`, `Permissions-Policy` (via Caddy) |
| Dependências | Dependabot e `pnpm audit` no CI; imagens Docker com base mínima e varredura (Trivy) no CI |
| Segredos | Nunca no repositório: `.env` local e *secrets* do provedor ou Docker em produção. Há um `.env.example` sem valores reais. |
| Logs | Sem senhas, tokens, valores de cookie nem descrições de lançamentos; IDs no lugar de dados pessoais |

## 6.4 Dados em repouso e backups
- Disco do servidor ou volume do banco criptografado (recurso do provedor ou LUKS na VPS).
- **Backup diário** com `pg_dump`, criptografado (age ou GPG) **antes** de sair do servidor, enviado para armazenamento externo (S3 compatível).
- Retenção: 7 diários, 4 semanais e 6 mensais.
- **Teste de restauração mensal** num container descartável. Backup que nunca foi restaurado não conta como backup.
- Metas: perda máxima de dados (RPO) ≤ 24 h; tempo de recuperação (RTO) ≤ 4 h.

## 6.5 LGPD
| Tema | Enquanto for só a família | Se virar produto |
|---|---|---|
| Papel | Uso pessoal/doméstico, fora do escopo prático da LGPD | Empresa como **controladora**; provedores (hospedagem, e-mail) como operadores |
| Base legal | — | Execução de contrato (art. 7º, V) |
| Transparência | — | Política de privacidade e termos de uso |
| Direitos do titular | Exportar e excluir já existem na API | Canal do encarregado (DPO), prazos de resposta |
| Minimização | Não guardar CPF, número completo de cartão nem senha de banco | Idem |
| Incidentes | — | Plano de resposta e comunicação à ANPD |
| Open Finance (futuro) | — | Consentimento explícito por instituição, revogável; tokens do agregador criptografados |

**Nunca armazenar:** número completo de cartão (só os 4 últimos dígitos), CVV, senhas de banco, CPF (enquanto não houver necessidade fiscal).
