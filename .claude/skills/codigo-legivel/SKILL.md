---
name: codigo-legivel
description: Padrões de código legível do Alicerce (Dart/Flutter). Use SEMPRE que for escrever, alterar ou revisar qualquer código do projeto, em qualquer pacote.
---

# Código o mais legível possível

O leitor é uma pessoa que nunca viu o arquivo e precisa entender e mudar o código com segurança. Escreva para ela.

## Nomes
- Nome diz **o que é** ou **o que faz**, sem abreviação: `monthlyEssentialCost`, não `mec` nem `cost2`.
- Booleanos começam com `is`, `has`, `can`, `should`: `isArchived`, `hasStatement`.
- Funções são verbos: `calculateStatementMonth`, `findByMonth`. Getters são substantivos: `netWorth`.
- Unidade no nome quando não houver tipo: `amountCents`, `rateBp`, `timeoutMinutes`. Com tipo (`Money`, `Duration`), sem sufixo.
- Termos do domínio iguais aos do [glossário](../../../docs/arquitetura/01-visao-geral.md#glossário), em inglês no código: lançamento = `Transaction`, classificação = `CategoryGroup`, fatura = `Statement`, família = `Household`.

## Funções
- Uma função faz uma coisa. Se precisa de "e" para descrever, divida.
- **Retorno antecipado** em vez de `if` aninhado:
  ```dart
  // Evite
  if (card != null) { if (!card.isArchived) { ... } }
  // Prefira
  if (card == null || card.isArchived) return null;
  ```
- Até ~3 parâmetros posicionais; acima disso, parâmetros nomeados (`required`).
- Sem efeito colateral escondido: função que calcula não grava; função que grava diz isso no nome (`save`, `delete`).

## Tipos e dados
- `final` por padrão; `var` só quando o valor muda. Classes de dados imutáveis com `copyWith`.
- Modele estados com `sealed class` + `switch` exaustivo, não com `String` ou flags soltas:
  ```dart
  sealed class SyncStatus {}
  final class Synced extends SyncStatus { Synced(this.at); final DateTime at; }
  final class PendingChanges extends SyncStatus { PendingChanges(this.count); final int count; }
  final class FolderUnavailable extends SyncStatus {}
  ```
- `enum` para valores fechados (tipo de classificação, prioridade do projeto).
- Records para retornos pequenos e locais (`(Money income, Money expense)`); classe nomeada se atravessa camadas.
- Nada de `dynamic`. `!` só onde a invariante é óbvia na linha de cima.
- Números mágicos viram constantes nomeadas: `const emergencyReserveMonths = 6;`.

## Comentários
- Comentário explica **por quê**, nunca o que o código já diz.
  ```dart
  // Em meses curtos o fechamento dia 31 cai no último dia do mês (regra do banco emissor).
  final closingDay = min(card.closingDay, lastDayOf(month));
  ```
- `///` em toda API pública dos pacotes, com um exemplo quando o uso não é óbvio.
- Sem código comentado, sem `TODO` sem dono ou contexto.

## Organização
- Um conceito por arquivo; o nome do arquivo é o nome do conceito em `snake_case`.
- Ordem dentro da classe: construtores, campos, getters, métodos públicos, privados.
- Imports: `dart:`, pacotes, depois relativos do mesmo pacote. Nunca importe `src/` de outro pacote.
- Arquivo passou de ~300 linhas ou widget passou de ~80 linhas no `build`? Divida.

## Erros
- Erros de regra de negócio são tipos do domínio (`sealed class` de falhas ou exceções específicas), com mensagem que dá para mostrar ao usuário.
- Nunca engula exceção (`catch (_) {}`); trate, converta ou deixe subir.
- Logs sem valores, descrições, nomes ou senhas ([Segurança](../../../docs/arquitetura/05-seguranca.md)).

## Testes como documentação
- Nome do teste é uma frase: `test('compra depois do fechamento entra na fatura do mês seguinte', ...)`.
- Estrutura preparar / agir / verificar, com valores reais do domínio (centavos, datas).
- Um comportamento por teste. Regra de cálculo nova sem teste não está pronta.

## Checklist antes de entregar
- [ ] Alguém novo entende cada função lendo só ela?
- [ ] Nomes sem abreviação, termos do domínio corretos?
- [ ] Sem duplicação que deveria ser uma função?
- [ ] `dart format` aplicado, análise sem avisos, testes passando?
- [ ] Nada de código morto, `print` ou comentário que repete o código?
