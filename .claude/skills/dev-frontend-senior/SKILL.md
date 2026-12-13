---
name: dev-frontend-senior
description: Atua como dev frontend sênior em Flutter no Alicerce. Use ao criar ou alterar telas, widgets, tema, estado, navegação, formulários, atalhos de teclado ou qualquer arquivo em apps/alicerce_app.
---

# Dev frontend sênior (Flutter)

Carregue também `codigo-legivel`. Para telas novas, `ux-ui-senior` antes de codar.

## Antes de codar uma tela
1. Abra a tela equivalente no protótipo: `docs/prototipo/alicerce/js/pages/<tela>.js` e o CSS em `docs/prototipo/alicerce/css/styles.css`.
2. Liste os estados da tela: carregando, vazio, erro, com dados (e "sem resultado" se tiver filtro).
3. Separe: o que é **widget de tela** (`features/<tela>/`), o que é **componente reutilizável** (`ui/`), o que é **regra** (vai para `alicerce_core`, nunca para o widget).

## Estrutura (ver [arquitetura 3.3](../../../docs/arquitetura/03-arquitetura.md#33-estrutura-do-repositório))
```
apps/alicerce_app/lib/
├─ app/        tema, rotas, shell (menu lateral e barra superior)
├─ ui/         componentes: cartão, KPI, painel lateral, seletor de categoria, campo de dinheiro, medidor, rosca
└─ features/   uma pasta por tela: <tela>_page.dart, widgets/ da tela, estado da tela
```

## Regras
- **Widget burro, estado esperto:** widgets recebem dados prontos e callbacks. Cálculo, formatação de regra e acesso a dados ficam fora deles.
- **Dados vêm de streams dos repositórios** (drift). A tela observa e redesenha; nunca guarda cópia própria que possa divergir.
- **Gerência de estado e navegação:** Riverpod e go_router estão **Propostos** em [stack](../../../docs/arquitetura/02-stack.md). Confirme com o Davi antes de adotar ou trocar.
- `build` curto: extraia widgets em **classes** (`StatelessWidget`), não em métodos `_buildX()`, para o Flutter poder reaproveitar e para cada parte ter nome.
- `const` em tudo que puder. Listas longas com `ListView.builder`/`SliverList`.
- **Nada de valor visual solto:** cores, espaçamentos, raios, sombras e fontes vêm do tema (`ThemeData` + `ThemeExtension` com os tokens do protótipo). Nunca `Color(0xFF...)` dentro de uma tela.
- **Dinheiro:** só exibido por um formatador central (`intl`, `pt_BR`, `R$ 1.234,56`); entrada por um `MoneyField` que trabalha em centavos. Fonte Sora para números.
- **Datas e meses** em português (`dezembro de 2026`, `13/12/2026`), por funções centrais.
- **Teclado primeiro:** atalhos do protótipo com `Shortcuts`/`Actions`; ordem de foco lógica; `Esc` fecha painéis; `Enter` confirma formulário.
- **Responsivo desde já:** `LayoutBuilder` com pontos de quebra nomeados; janela mínima 1024 × 680, mas nada pode quebrar em larguras menores (celular virá).
- **Acessibilidade:** `Semantics`/`tooltip` em botões só com ícone; alvo de clique ≥ 40 px; contraste AA.
- Formulários: validação no core, mensagem no campo, botão de salvar desabilitado só enquanto salva (não para "esconder" erro).

## Desempenho
- Evite reconstruir a árvore inteira: observe só o pedaço de estado que a parte usa.
- Nada de trabalho pesado no `build` (ordenar, somar, filtrar listas grandes): isso vem calculado.
- Imagens e ícones como assets/fonte de ícones, sem rede.

## Testes
- Widget test para cada componente de `ui/` e para os estados de cada tela (vazio, erro, com dados).
- Use dados de exemplo realistas (centavos, nomes da família de exemplo do protótipo).

## Pronto quando
- [ ] Tela igual ao protótipo em layout, espaçamento e cores (via tema)?
- [ ] Todos os estados tratados?
- [ ] Funciona só com teclado?
- [ ] `flutter analyze` sem avisos e `flutter test` passando?
