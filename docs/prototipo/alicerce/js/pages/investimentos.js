/* Investimentos: objetivos e carteira */
window.PAGES = window.PAGES || {};
(function () {
  const st = { view: 'tabela' };
  const GOALS = [
    { id: 'livre', label: 'Não alocado' },
    { id: 'reserva', label: 'Reserva de emergência' },
    { id: 'curto', label: 'Projetos · curto prazo' },
    { id: 'medio', label: 'Projetos · médio prazo' },
    { id: 'longo', label: 'Projetos · longo prazo' },
    { id: 'independencia', label: 'Independência financeira' }
  ];
  const CLASSES = ['CDB', 'LCI/LCA', 'Título público', 'Fundo', 'Ações', 'FII', 'ETF', 'Previdência', 'Cripto', 'Poupança', 'Outro'];
  const CATS = ['Renda fixa', 'Renda variável', 'Multimercado', 'Internacional', 'Previdência', 'Outros'];
  const LIQ = ['Diária', 'D+1', 'D+30', 'No vencimento', '—'];

  function goalBar(label, sub, value, target, color) {
    const pct = target > 0 ? value / target : (value > 0 ? 1 : 0);
    return `<div class="goal-bar">
      <div class="gb-head"><span>${label}${sub ? ` <small>${sub}</small>` : ''}</span><span class="top-v num">${U.money(value)} <small>de ${U.money(target)}</small></span></div>
      <div class="track"><div class="fill" style="width:${U.clamp(pct, 0, 1) * 100}%;--c:${color}"></div></div>
      <span class="pct">${U.pct(Math.min(pct, 9.99), 0)} alocado</span>
    </div>`;
  }

  PAGES.investimentos = {
    render(view, params, fresh) {
      const s = S.state;
      const total = S.totalInvestments();
      const free = S.allocatedTo('livre');
      const reserveT = S.emergencyTarget();
      const projAct = s.projects.filter((p) => p.active && S.monthsUntil(p.date) >= 0);
      const hz = (fn) => U.sum(projAct.filter((p) => fn(S.monthsUntil(p.date))), (p) => Math.max(0, p.target - p.allocated));
      const shortT = hz((m) => m <= 24), midT = hz((m) => m > 24 && m <= 48), longT = hz((m) => m > 48);
      const sim = S.retirementSim();
      const ym = U.ym(S.TODAY);
      const invMonth = -U.sum(S.monthTx(ym).filter((t) => (S.cat(t.categoryId) || {}).group === 'invest'), (t) => t.amount);

      view.innerHTML = `
        <div class="grid grid-main-side" style="align-items:center;margin-bottom:18px">
          <div class="kpis">
            <div class="kpi"><small>Investimentos totais</small><div class="v">${UI.amt(total)}</div></div>
            <div class="kpi"><small>Meta de investimento mensal</small><div class="v">${UI.amt(s.investGoal)}</div><button class="link-btn muted" data-act="goal" style="font-size:12.5px">${s.investGoal ? 'Alterar meta' : 'Definir meta'}</button></div>
          </div>
          <div class="callout feature">
            <span class="bubble" style="--c:var(--pos)">${icon('moneyBag')}</span>
            ${s.investGoal ? `<div style="flex:1"><p>Investido em ${U.MONTHS[+ym.slice(5) - 1].toLowerCase()}: <b>${U.money(invMonth)}</b> de ${U.money(s.investGoal)}</p><div style="margin-top:8px">${UI.progress(invMonth, s.investGoal, { color: 'var(--pos)' })}</div><small class="muted">Lançamentos na categoria “Aplicação em investimentos”.</small></div>`
              : `<p>Vocês ainda não têm uma meta de investimentos. Sugestão pelo plano de aposentadoria: <b>${U.money(sim.requiredPMT)}</b>/mês.</p><button class="link-btn" data-act="goal">Criar meta</button>`}
          </div>
        </div>

        ${free > 0 ? `<div class="notice info" style="margin-bottom:18px">${icon('info')} Ainda falta alocar <b style="color:var(--blue)">${U.money(free)}</b> do saldo de investimentos nos objetivos abaixo. Use a coluna “Objetivo” da carteira.</div>` : ''}

        <div class="grid grid-2">
          <div class="card goal-card">
            <span class="bubble" style="--c:#1f6150">${icon('piggy')}</span>
            <h3 style="margin:10px 0 2px;font-size:15px">Reserva de emergência</h3>
            <div class="num">${U.money(reserveT)}</div>
            <div class="bars">${goalBar('Liquidez diária', '', S.allocatedTo('reserva'), reserveT, '#1f6150')}</div>
            <div class="meta-lines">
              <div class="acc-line"><span>Meta (${s.emergencyMonths} meses)</span><b class="num">${U.money(reserveT)}</b></div>
              <div class="acc-line"><span>Valor alocado</span><b class="num">${U.money(S.allocatedTo('reserva'))}</b></div>
            </div>
          </div>
          <div class="card goal-card">
            <span class="bubble" style="--c:#5aa469">${icon('star')}</span>
            <h3 style="margin:10px 0 2px;font-size:15px">Projetos de vida</h3>
            <div class="num">${U.money(shortT + midT + longT)} <small class="muted">a acumular</small></div>
            <div class="bars">
              ${goalBar('Curto prazo', '1–2 anos', S.allocatedTo('curto'), shortT, '#a7d93c')}
              ${goalBar('Médio prazo', '3–4 anos', S.allocatedTo('medio'), midT, '#a7d93c')}
              ${goalBar('Longo prazo', '+5 anos', S.allocatedTo('longo'), longT, '#a7d93c')}
            </div>
            <div class="meta-lines">
              <div class="acc-line"><span>Projetos ativos</span><b class="num">${projAct.length}</b></div>
              <div class="acc-line"><span>Valor alocado</span><b class="num">${U.money(S.allocatedTo('curto') + S.allocatedTo('medio') + S.allocatedTo('longo'))}</b></div>
            </div>
          </div>
        </div>
        <div class="card goal-card" style="margin-top:18px">
          <div class="row"><span class="bubble" style="--c:var(--pos)">${icon('umbrella')}</span><div class="grow" style="flex:1"><h3 style="margin:0;font-size:15px">Independência financeira</h3><div class="num">${U.money(sim.needed)}</div></div><a class="link-btn" href="#/futuro">Ajustar no Futuro</a></div>
          <div style="margin:16px 0 8px">${UI.progress(S.allocatedTo('independencia'), sim.needed, { color: 'var(--pos)' })}</div>
          <div class="acc-line"><span class="muted">Valor alocado</span><b class="num">${U.money(S.allocatedTo('independencia'))} (${U.pct(S.allocatedTo('independencia') / (sim.needed || 1), 2)})</b></div>
        </div>

        <div class="section-title">
          <h2>Carteira</h2>
          <span class="muted" style="font-size:13px">Visualizar:</span>
          <div class="seg"><button class="${st.view === 'tabela' ? 'active' : ''}" data-view="tabela">Tabela</button><button class="${st.view === 'resumo' ? 'active' : ''}" data-view="resumo">Resumo</button></div>
          <button class="btn btn-primary btn-sm" data-act="new">${icon('plus')} Novo ativo</button>
        </div>
        ${st.view === 'tabela' ? table(total) : summary(total)}`;

      view.onclick = (e) => {
        const v = e.target.closest('[data-view]'); if (v) { st.view = v.dataset.view; return PAGES.investimentos.render(view); }
        const b = e.target.closest('[data-act]'); if (!b) return;
        const tr = b.closest('[data-inv]');
        if (b.dataset.act === 'new') invForm(null);
        if (b.dataset.act === 'edit') invForm(S.state.investments.find((i) => i.id === tr.dataset.inv));
        if (b.dataset.act === 'move') moveForm(S.state.investments.find((i) => i.id === tr.dataset.inv));
        if (b.dataset.act === 'goal') UI.formModal({
          title: 'Meta de investimento mensal', size: 'sm',
          fields: [{ name: 'v', label: 'Quanto investir por mês?', type: 'money', value: s.investGoal, hint: 'Sugestão do plano de aposentadoria: ' + U.money(sim.requiredPMT) }],
          onSubmit: (x) => { s.investGoal = x.v; S.save(); UI.toast('Meta salva'); }
        });
      };
      view.onchange = (e) => {
        if (e.target.matches('[data-goal-select]')) {
          const inv = S.state.investments.find((i) => i.id === e.target.closest('[data-inv]').dataset.inv);
          inv.goal = e.target.value; S.save();
        }
      };
      if (fresh && params && params.new) invForm(null);
    }
  };

  /** Aporte ou resgate: atualiza o saldo do ativo e, se quiser, lança no extrato e na conta */
  function moveForm(inv) {
    const acc = S.account(inv.accountId);
    UI.formModal({
      title: 'Movimentar · ' + inv.product, size: 'sm',
      fields: [
        { name: 'kind', label: 'Tipo', type: 'select', value: 'aporte', half: true, options: [{ value: 'aporte', label: 'Aporte (aplicar)' }, { value: 'resgate', label: 'Resgate (retirar)' }, { value: 'rend', label: 'Atualizar rendimento' }] },
        { name: 'date', label: 'Data', type: 'date', value: S.TODAY, half: true, required: true },
        { name: 'amount', label: 'Valor', type: 'money', value: 0, hint: 'Saldo atual do ativo: ' + U.money(inv.balance) + '. Em "Atualizar rendimento", informe o novo saldo total.' },
        { name: 'account', label: 'Conta de origem / destino', type: 'select', value: inv.accountId, options: S.state.accounts.map((a) => ({ value: a.id, label: a.bank + ' – ' + a.owner + ' (' + U.money(a.checking) + ')' })) },
        { name: 'register', label: 'Lançar no extrato e ajustar o saldo da conta', type: 'checkbox', value: true }
      ],
      submitText: 'Registrar',
      onSubmit(v) {
        if (!v.amount) { UI.toast('Informe o valor', 'err'); return false; }
        if (v.kind === 'rend') {
          const diff = v.amount - inv.balance;
          inv.balance = v.amount;
          if (acc) acc.updatedAt = S.TODAY;
          S.save(); UI.toast('Saldo atualizado (' + U.signed(diff) + ')');
          return;
        }
        if (v.kind === 'resgate' && v.amount > inv.balance + 0.005) { UI.toast('O resgate é maior que o saldo do ativo', 'err'); return false; }
        const sign = v.kind === 'aporte' ? 1 : -1;
        inv.balance = Math.round((inv.balance + sign * v.amount) * 100) / 100;
        const a = S.account(v.account);
        if (v.register && a) {
          S.state.transactions.push({ id: U.uid(), date: v.date, categoryId: v.kind === 'aporte' ? 'aplicacao' : 'resgate', merchant: acc ? acc.bank : '', description: (v.kind === 'aporte' ? 'Aplicação · ' : 'Resgate · ') + inv.product, payment: a.id, tag: '', amount: -sign * v.amount });
          a.checking = Math.round((a.checking - sign * v.amount) * 100) / 100;
          a.updatedAt = S.TODAY;
        }
        if (acc) acc.updatedAt = S.TODAY;
        S.save(); UI.toast(v.kind === 'aporte' ? 'Aporte registrado' : 'Resgate registrado');
      }
    });
  }

  function table(total) {
    const list = S.state.investments.slice().sort((a, b) => b.balance - a.balance);
    if (!list.length) return `<div class="card">${UI.emptyState('bars', 'Nenhum ativo na carteira.')}</div>`;
    return `<div class="card flush"><div class="table-wrap"><table class="tbl">
      <thead><tr><th>Produto</th><th>Classe</th><th>Categoria</th><th>Liquidez</th><th>Instituição</th><th class="r">Saldo</th><th class="r">% da carteira</th><th>Objetivo</th><th></th></tr></thead>
      <tbody>${list.map((i) => { const a = S.account(i.accountId); return `
        <tr data-inv="${i.id}">
          <td><b style="font-weight:500">${U.esc(i.product)}</b></td>
          <td>${U.esc(i.assetClass)}</td><td>${U.esc(i.category)}</td><td>${U.esc(i.liquidity)}</td>
          <td>${a ? `<span class="pay">${UI.bankBadge(a.color, a.initials, 'sm')}<span>${U.esc(a.bank)}</span></span>` : '—'}</td>
          <td class="r num">${U.money(i.balance)}</td>
          <td class="r num">${U.pct(total ? i.balance / total : 0, 2)}</td>
          <td><select class="input" style="height:32px;width:auto;font-size:13px" data-goal-select>${GOALS.map((g) => `<option value="${g.id}" ${i.goal === g.id ? 'selected' : ''}>${g.label}</option>`).join('')}</select></td>
          <td><div class="row-actions" style="opacity:1"><button class="btn btn-outline btn-sm" data-act="move" title="Registrar aporte ou resgate">${icon('swap')} Movimentar</button><button class="icon-btn" data-act="edit" aria-label="Editar">${icon('edit')}</button></div></td>
        </tr>`; }).join('')}</tbody></table></div></div>`;
  }

  function summary(total) {
    const palette = ['#1f6150', '#a7d93c', '#2a9d8f', '#e2ad16', '#5b63c9', '#e2833a', '#c2577a', '#9aa39e'];
    const block = (title, key) => {
      const g = U.groupBy(S.state.investments, (i) => i[key]);
      const items = Object.entries(g).map(([k, arr], idx) => ({ label: key === 'goal' ? GOALS.find((x) => x.id === k).label : k, value: U.sum(arr, (i) => i.balance), color: palette[idx % palette.length] })).sort((a, b) => b.value - a.value);
      return `<div class="card"><div class="card-head"><h3>${title}</h3></div><div style="display:flex;justify-content:center">${UI.donut(items, { size: 160, thickness: 26 })}</div>
        <div class="dist-list" style="margin-top:14px">${items.map((i) => `<div class="li"><i style="background:${i.color}"></i><span class="truncate">${U.esc(i.label)}</span><b class="num">${U.money(i.value)}</b><span class="p">${U.pct(total ? i.value / total : 0)}</span></div>`).join('')}</div></div>`;
    };
    return `<div class="grid grid-3">${block('Por categoria', 'category')}${block('Por classe', 'assetClass')}${block('Por objetivo', 'goal')}</div>`;
  }

  function invForm(inv) {
    const isNew = !inv;
    const d = inv || { product: '', assetClass: 'CDB', category: 'Renda fixa', liquidity: 'Diária', accountId: S.state.accounts[0]?.id, balance: 0, goal: 'livre' };
    const m = UI.formModal({
      title: isNew ? 'Novo ativo' : 'Editar ativo',
      fields: [
        { name: 'product', label: 'Produto', value: d.product, required: true, placeholder: 'Ex.: CDB 110% CDI' },
        { name: 'assetClass', label: 'Classe', type: 'select', value: d.assetClass, half: true, options: CLASSES.map((x) => ({ value: x, label: x })) },
        { name: 'category', label: 'Categoria', type: 'select', value: d.category, half: true, options: CATS.map((x) => ({ value: x, label: x })) },
        { name: 'liquidity', label: 'Liquidez', type: 'select', value: d.liquidity, half: true, options: LIQ.map((x) => ({ value: x, label: x })) },
        { name: 'accountId', label: 'Instituição', type: 'select', value: d.accountId, half: true, options: S.state.accounts.map((a) => ({ value: a.id, label: a.bank + ' – ' + a.owner })) },
        { name: 'balance', label: 'Saldo atual', type: 'money', value: d.balance, half: true },
        { name: 'goal', label: 'Objetivo', type: 'select', value: d.goal, half: true, options: GOALS.map((g) => ({ value: g.id, label: g.label })) }
      ],
      extraFooter: isNew ? '' : `<button class="btn btn-ghost" data-del type="button" style="color:var(--neg)">${icon('trash')} Excluir</button>`,
      onSubmit(v) {
        if (isNew) S.state.investments.push({ id: U.uid(), ...v }); else Object.assign(inv, v);
        const acc = S.account(v.accountId); if (acc) acc.updatedAt = S.TODAY;
        S.save(); UI.toast('Ativo salvo');
      }
    });
    if (!isNew) m.el.querySelector('[data-del]').addEventListener('click', async () => {
      if (await UI.confirmDialog(`Excluir <b>${U.esc(inv.product)}</b> da carteira?`)) { S.state.investments = S.state.investments.filter((x) => x !== inv); m.close(); S.save(); }
    });
  }
})();
