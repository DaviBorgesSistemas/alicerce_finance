# ADR 0005: Banco criptografado (SQLCipher) e senha para abrir o app

- **Status:** Aceito
- **Data:** 2026-12-12
- **Decidido por:** Davi
- **Mudado em parte por:** [ADR 0019](0019-contas-de-acesso-e-chave-de-recuperacao.md) (login por pessoa e recuperação; ainda não implementado)

## Contexto
O arquivo do banco fica no computador da família e contém dados financeiros sensíveis. Qualquer pessoa ou programa com acesso ao disco poderia copiá-lo.

## Decisão
- O arquivo SQLite é **inteiro criptografado com SQLCipher** (AES-256).
- O app pede uma **senha ao abrir**. A senha é a chave do SQLCipher, que deriva a chave de criptografia internamente (PBKDF2-HMAC-SHA512). Nenhuma senha ou chave é gravada em disco.
- Trocar a senha recriptografa o banco (`PRAGMA rekey`).
- **Senha esquecida não tem recuperação**: só um backup exportado restaura os dados ([ADR 0008](0008-backup-por-exportacao-json.md)). O app avisa isso na criação da senha.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Sem criptografia, confiar no BitLocker | Nem todo Windows Home tem BitLocker ativo; o arquivo copiado ficaria legível |
| Criptografar só alguns campos | Complexo e vaza metadados (datas, quantidades, nomes de categorias) |
| Guardar a chave no Cofre de Credenciais do Windows | Abre sem senha para quem usa a mesma conta do Windows; pode virar opção ("lembrar neste computador") |

## Consequências
- Positivas: o arquivo copiado é ilegível sem a senha.
- Negativas: perder a senha sem backup significa perder os dados; empacotar o SQLCipher no Windows é o maior risco técnico da v1 e é validado logo na Fase 0.
