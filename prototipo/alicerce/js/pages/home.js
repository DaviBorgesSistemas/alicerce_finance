/* Início: nota de saúde financeira */
window.PAGES = window.PAGES || {};
(function () {
  const PILLARS = [
    { key: 'org', label: 'Controle do mês', icon: 'arrows', color: 'var(--orange)' },
    { key: 'pat', label: 'Solidez patrimonial', icon: 'bank', color: 'var(--blue)' },
    { key: 'lib', label: 'Rumo à independência', icon: 'umbrella', color: 'var(--amber)' },
    { key: 'ges', label: 'Reservas e objetivos', icon: 'piggy', color: 'var(--neg)' }
  ];
  let active = 'org';

  PAGES.home = {
    render(view) {
      const sc = S.scores();
      const ym = U.ym(S.TODAY);
      const sum = S.monthSummary(ym);
      const prev = S.monthSummary(U.ymShift(ym, -1));
      const p = PILLARS.find((x) => x.key === active);
      const ps = sc[active];
      const z = S.zone(ps.score);
      const mes = U.MONTHS[+ym.slice(5) - 1].toLowerCase();

      const upcoming = S.upcoming(S.TODAY, 15).filter((e) => e.kind !== 'closing').slice(0, 5);
      const recent = S.state.transactions.slice().sort((x, y) => y.date.localeCompare(x.date) || y.id.localeCompare(x.id)).slice(0, 5);
      const spent = S.spentByCategory(ym);
      const goals = S.state.categories.map((c) => ({ c, g: S.group(c.group), goal: S.planFor(c.id).goal, s: spent[c.id] || 0 }))
        .filter((x) => x.g && x.g.kind === 'expense' && x.goal > 0 && x.s > 0)
        .sort((x, y) => y.s / y.goal - x.s / x.goal).slice(0, 5);
      const msgIcon = { good: ['check', 'var(--pos)'], warn: ['alert', 'var(--amber)'], bad: ['alert', 'var(--neg)'] };

      view.innerHTML = `
        <div class="card health">
          <div class="health-gauge">${UI.gauge(sc.total)}</div>
          <div class="health-body">
            <div class="pillar-tabs" role="tablist">
              ${PILLARS.map((x) => {
                const s = sc[x.key].score;
                const alert = sc[x.key].msgs.some((m) => m.level !== 'good');
                return `<button role="tab" aria-selected="${x.key === active}" class="pillar-tab ${x.key === active ? 'active' : ''}" data-p="${x.key}" style="--c:${x.color}">
                  <span class="pt-top"><span class="pt-ico">${icon(x.icon)}</span>${alert ? '<span class="badge-dot" title="Tem alerta"></span>' : ''}</span>
                  <span class="pt-label">${x.label}</span>
                  <span class="pt-score num">${s}<small>/100</small></span>
                  <span class="pt-bar"><i style="width:${s}%"></i></span>
                </button>`;
              }).join('')}
            </div>
            <div class="pillar">
              ${UI.ring(ps.score, p.color)}
              <div>
                <small class="muted">${p.label}</small>
                <h3>${z.label}</h3>
              </div>
            </div>
            <div class="msgs">
              ${ps.msgs.map((m) => `
                <div class="msg msg-${m.level}">
                  <span class="bubble" style="--c:${msgIcon[m.level][1]}">${icon(msgIcon[m.level][0])}</span>
                  <p>${m.text}</p>
                  ${m.action ? `<a href="${m.href}">${m.action} ${icon('chevR')}</a>` : ''}
                </div>`).join('')}
            </div>
          </div>
        </div>

        <div class="quick">
          <div class="card"><div class="q-head"><span class="q-ico">${icon('trendUp')}</span><small>Entradas em ${mes}</small></div><div class="v">${UI.amt(sum.inc)}</div>${UI.delta(sum.inc, prev.inc, 'up')}</div>
          <div class="card"><div class="q-head"><span class="q-ico">${icon('trendDown')}</span><small>Saídas em ${mes}</small></div><div class="v">${UI.amt(sum.out)}</div>${UI.delta(sum.out, prev.out, 'down')}</div>
          <div class="card feature"><div class="q-head"><span class="pill-badge">${icon('wallet')} Hoje</span></div><small>Saldo nas contas</small><div class="v">${UI.amt(S.availableBalance())}</div><a class="link-btn" href="#/contas">Ver contas ${icon('chevR')}</a></div>
          <div class="card"><div class="q-head"><span class="q-ico">${icon('bars')}</span><small>Investimentos</small></div><div class="v">${UI.amt(S.totalInvestments())}</div><a class="link-btn muted" href="#/investimentos">Ver carteira ${icon('chevR')}</a></div>
        </div>

        <div class="grid grid-3 home-lists">
          <div class="card">
            <div class="card-head"><h3>Próximos vencimentos</h3><a class="link-btn" href="#/agenda">Agenda ${icon('chevR')}</a></div>
            ${upcoming.length ? upcoming.map((e) => { const d = U.daysBetween(S.TODAY, e.date); return `
              <a class="list-row ev-row" href="${e.href}">
                <span class="date-chip ${d <= 2 ? 'soon' : ''}"><b>${e.date.slice(8)}</b>${U.MONTHS[+e.date.slice(5, 7) - 1].slice(0, 3)}</span>
                <div class="grow"><b style="font-weight:600" class="truncate">${U.esc(e.title)}</b><small>${d === 0 ? 'hoje' : d === 1 ? 'amanhã' : 'em ' + d + ' dias'}${e.note ? ' · ' + U.esc(e.note) : ''}</small></div>
                ${e.amount != null ? `<b class="num ${e.amount > 0 ? 'pos' : ''}">${U.signed(e.amount)}</b>` : ''}
              </a>`; }).join('') : '<p class="muted" style="margin:0">Nada vence nos próximos 15 dias.</p>'}
          </div>
          <div class="card">
            <div class="card-head"><h3>Últimos lançamentos</h3><a class="link-btn" href="#/lancamentos">Todos ${icon('chevR')}</a></div>
            ${recent.map((t) => `
              <a class="list-row ev-row" href="#/lancamentos?month=${U.ym(t.date)}&open=${t.id}">
                ${UI.catBubble(t.categoryId, 'sm')}
                <div class="grow"><b style="font-weight:600" class="truncate">${U.esc(t.description || t.merchant)}</b><small>${U.dateBR(t.date)} · ${U.esc(S.paymentLabel(t.payment).label)}</small></div>
                <b class="num ${t.amount > 0 ? 'pos' : ''}">${U.signed(t.amount)}</b>
              </a>`).join('') || '<p class="muted" style="margin:0">Nenhum lançamento ainda.</p>'}
            <button class="btn btn-outline btn-sm" style="margin-top:12px;width:100%" data-act="new">${icon('plus')} Novo lançamento</button>
          </div>
          <div class="card">
            <div class="card-head"><h3>Metas do mês</h3><a class="link-btn" href="#/plano">Plano ${icon('chevR')}</a></div>
            ${goals.length ? goals.map((x) => `
              <div class="mini-goal">
                <div class="row-between"><span class="row" style="gap:8px">${UI.catBubble(x.c.id, 'sm')}<b style="font-weight:600">${U.esc(x.c.name)}</b></span><small class="num ${x.s > x.goal ? 'neg' : 'muted'}">${U.money0(x.s)} / ${U.money0(x.goal)}</small></div>
                ${UI.progress(x.s, x.goal, { color: x.s > x.goal ? 'var(--neg)' : x.s / x.goal > 0.85 ? 'var(--amber)' : 'var(--pos)' })}
              </div>`).join('') : '<p class="muted" style="margin:0">Defina metas no Plano para acompanhar aqui.</p>'}
          </div>
        </div>`;

      view.querySelector('[data-act="new"]').addEventListener('click', () => PAGES.lancamentos.newTx());
      view.querySelectorAll('[data-p]').forEach((b) => b.addEventListener('click', () => { active = b.dataset.p; PAGES.home.render(view); }));
    }
  };
})();
