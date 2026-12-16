# ADR 0008: Backup por exportação e importação em JSON

- **Status:** Aceito
- **Data:** 2026-12-12
- **Decidido por:** Davi

## Contexto
Sem servidor, os dados existem só no computador da família. Disco com defeito, computador roubado ou senha esquecida ([ADR 0005](0005-banco-criptografado-e-senha.md)) significariam perder tudo.

## Decisão
- O app **exporta** todos os dados da família para um arquivo **JSON** versionado (`formatVersion`) e **importa** esse arquivo, restaurando tudo.
- Valores em centavos e datas em ISO-8601 no arquivo, iguais ao banco.
- Lançamentos também podem ser exportados em **CSV** para uso em planilhas (não é backup).

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Copiar o arquivo `.db` | Depende da mesma versão do esquema e da mesma senha; não serve para migrar dados entre versões |
| Backup automático na nuvem | Exige conta e serviço externo; fica para a fase do servidor |

## Consequências
- Positivas: formato legível, independente da versão do banco; o mesmo formato pode alimentar a primeira sincronização com o servidor.
- Negativas: o JSON sai **sem criptografia**, a menos que se adote a proteção por senha do arquivo (proposta em [Segurança](../arquitetura/05-seguranca.md)).
- Senha no arquivo, lembrete periódico e cópia automática para uma pasta escolhida: [ADR 0014](0014-backup-protegido-e-copia-automatica.md).
