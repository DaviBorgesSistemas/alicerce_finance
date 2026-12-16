# ADR 0016: Dados de exemplo num banco à parte e dicas de primeiro uso por tela

- **Status:** Aceito
- **Data:** 2026-12-16
- **Decidido por:** Davi

## Contexto
O protótipo tem "Restaurar dados de exemplo", que apaga tudo e volta ao estado inicial (DAD-04/05). No Alicerce o banco guarda os dados reais da família: apagar para mostrar um exemplo seria perigoso. O app de referência também tem balões de primeiro uso (GER-06).

## Decisão
1. **Dados de exemplo num banco separado.** O menu da família ganha **Ver dados de exemplo**: abre `alicerce-exemplo.db` (ao lado do banco real, protegido pela mesma senha, recriado a cada vez) com a família do protótipo (3 meses de lançamentos, contas e cartões). O banco real continua aberto e intocado; uma faixa no topo avisa "Você está vendo dados de exemplo" e **Voltar aos meus dados** descarta o banco de exemplo. Bloquear o app também o descarta.
2. **Fonte do exemplo:** `assets/exemplo/familia-exemplo.json`, o estado do protótipo (`DATA.seed` com data de referência 16/12/2026), convertido na abertura pelo `PrototypeBackup` (reais em centavos, ids novos). Só entra o que o conversor já traz: família, pessoas, classificações, categorias, contas, cartões e lançamentos; plano, projetos e investimentos do protótipo não entram.
3. **No modo exemplo** ficam só Perfil da família, Voltar aos meus dados e Bloquear agora: backup, importação e troca de senha ficam ocultos para não misturar os bancos nem mexer na senha pelo banco errado.
4. **Dicas de primeiro uso:** um cartão com uma frase e o botão **Entendi** no alto de cada tela do menu, mostrado uma vez por tela (o id é o nome da tela). As dispensas ficam em `settings`, chave `first_use_tips` (local, fora do backup e da sincronização). **Rever dicas de uso**, no menu da família, as mostra de novo.

## Alternativas consideradas
| Alternativa | Por que não |
|---|---|
| Substituir o banco atual pelo exemplo (como no protótipo) | Risco de apagar os dados reais; exigiria backup automático e confirmação forte |
| Oferecer o exemplo só com o banco vazio | Quem já usa o app não consegue mais mostrar o exemplo a outra pessoa |
| Balões ancorados num elemento de cada tela | Exigem sobreposição e posição por tela; o cartão no topo dá o mesmo aviso com uma peça só |

## Consequências
- Positivas: o exemplo não corre risco de perder dados; uma única moldura mostra todas as dicas.
- Negativas e custos: o exemplo tem datas fixas (out a dez de 2026); dois bancos abertos ao mesmo tempo (o `drift` avisa disso no modo debug, sem efeito, porque são arquivos diferentes).
- O que precisa acontecer a partir de agora: ao criar uma tela nova no menu, escrever a dica dela em `first_use_tip_texts.dart`.
