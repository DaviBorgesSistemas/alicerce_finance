# ADR 0015: Notificações locais: sino no app e aviso do Windows, sem servidor

- **Status:** Aceito
- **Data:** 2026-12-16
- **Decidido por:** Davi

## Contexto
O roadmap pede notificações locais (fatura vencendo, meta estourada, lançamentos sem categoria), sem servidor. O protótipo já tem um sino de alertas na barra superior. O app só roda com a janela aberta: não há serviço em segundo plano, então um aviso só pode sair enquanto o app estiver aberto.

## Decisão
1. **Dois lugares, uma só lista.** O **sino** da barra superior (contagem e lista com a ação de cada alerta) e o **Centro de Notificações do Windows** (toast) mostram os mesmos alertas, calculados em `buildAppAlerts` (core).
2. **Alertas** (do mais urgente ao menos): meta de gasto do mês estourada; fatura atrasada; cartão com mais de 80% do limite; lançamentos do mês sem categoria; fatura fechada vencendo em até 7 dias; parcela de financiamento ou dívida vencendo em até 7 dias; renovação de apólice em até 7 dias; contas com saldo desatualizado (mais de 30 dias). Fatura ainda aberta não avisa, porque o valor ainda muda. Investimento acima da meta não é "meta estourada".
3. **O que vai para o Windows:** tudo, menos os saldos desatualizados e o que ainda está longe do prazo (fatura e parcela só a partir de 3 dias antes). Cada alerta tem uma **chave** (`AppAlert.key`) e o Windows é avisado **uma vez por chave**: meta estourada uma vez por categoria e mês, cartão no limite uma vez por mês, lançamentos sem categoria e fatura atrasada uma vez por dia, fatura e parcela uma vez por vencimento. Mais de 3 alertas novos de uma vez viram **um aviso só** com o total.
4. **Quando:** ao abrir o app (depois da senha) e a cada mudança dos dados; o app confere a virada do dia a cada 30 minutos. Clicar no aviso traz a janela para a frente e abre a tela do problema.
5. **Sem valores no aviso do Windows.** O Centro de Notificações guarda o histórico e aparece para quem está perto da tela; o aviso diz "Fatura Nubank vence em 2 dias", sem R$. O sino, dentro do app protegido por senha, mostra os valores.
6. **Desligável:** "Avisar também pelo Windows" no menu do sino. O sino funciona sempre. A preferência e as chaves já avisadas ficam em `settings`, chave `notifications` (local, fora da sincronização e do backup); as chaves com mais de 60 dias são apagadas.
7. **Biblioteca:** `local_notifier` (mesmo autor do `window_manager`), atrás da interface `SystemNotifier`, para trocar por outra no celular (Fase 5) e para os testes não abrirem avisos de verdade.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Só o sino e avisos dentro do app | Quem não abre a tela Início não ficaria sabendo; o toast é barato e desligável |
| App na bandeja, avisando com a janela fechada | Muda o comportamento de fechar a janela e exige mais código e testes; pode vir depois |
| `flutter_local_notifications` | Mais recursos (agendamento), mas mais pesado; o app só avisa com a janela aberta, então agendar não ajuda |
| Aviso com valores | Valor financeiro no histórico do Windows, visível a quem passa pela tela |

## Consequências
- Positivas: a família vê vencimentos, metas e pendências sem abrir a tela certa; nada sai do computador.
- Negativas e custos: só avisa com o app aberto; na primeira execução o `local_notifier` cria um atalho "Alicerce" na raiz do menu Iniciar (o Windows exige um atalho com identificação do app para mostrar o aviso), ao lado do atalho do instalador.
- O que precisa acontecer a partir de agora: no celular (Fase 5), implementar `SystemNotifier` com o mecanismo do sistema; o push da Fase 8 reaproveita os textos e as chaves.
