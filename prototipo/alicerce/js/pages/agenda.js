/* Agenda: calendário do mês com lançamentos, vencimentos e recorrências previstas */
window.PAGES = window.PAGES || {};
(function () {
  const st = { month: U.ym(S.TODAY), day: S.TODAY, filter: 'all' };
  const KIND = {
    card: 'Vencimento de fatura', closing: 'Fechamento de fatura', debt: 'Parcela', policy: 'Renovação de seguro',
    project: 'Prazo de projeto', recurring: 'Recorrência prevista'
  };

  function monthData() {
    const first = st.month + '-01';
    const last = U.ymDay(st.month, 31);
    const tx = S.monthTx(st.month);
    const from = first > S.TODAY ? first : U.addDays(S.TODAY, 1);
    const ev = last >= from ? S.upcoming(from, U.daysBetween(from, last)) : [];
    // Hoje: recorrências do próprio dia que ainda não entraram também contam
    if (S.TODAY.startsWith(st.month)) S.upcoming(S.TODAY, 0).forEach((e) => { if (!ev.some((x) => x.title === e.title && x.date === e.date)) ev.push(e); });
    return { first, last, tx, ev };
  }

  PAGES.agenda = {
    render(view) {
      const { first, tx, ev } = monthData();
      const byDay = {};
      const slot = (d) => (byDay[d] = byDay[d] || { inc: 0, out: 0, tx: [], ev: [] });
      tx.forEach((t) => {
        const g = S.catGroup(t.categoryId); const s = slot(t.date); s.tx.push(t);
        if (g && g.kind === 'neutral') return;
        if (t.amount >= 0) s.inc += t.amount; else s.out -= t.amount;
      });
      ev.forEach((e) => slot(e.date).ev.push(e));

      const sum = S.monthSummary(st.month);
      const toPay = -U.sum(ev.filter((e) => e.amount < 0 && e.kind !== 'closing'), (e) => e.amount);
      const toReceive = U.sum(ev.filter((e) => e.amount > 0), (e) => e.amount);
      const isCur = st.month === U.ym(S.TODAY), isFuture = st.month > U.ym(S.TODAY);
      const projected = S.availableBalance() + toReceive - toPay;

      // Grade do calendário (semana começa no domingo)
      const startDow = new Date(+first.slice(0, 4), +first.slice(5, 7) - 1, 1).getDay();
      const nDays = +U.ymDay(st.month, 31).slice(8);
      const cells = [];
      for (let i = 0; i < startDow; i++) cells.push('<div class="cal-cell empty"></div>');
      for (let d = 1; d <= nDays; d++) {
        const iso = U.ymDay(st.month, d); const s = byDay[iso];
        const evs = s ? s.ev.filter((e) => st.filter === 'all' || e.kind !== 'recurring') : [];
        cells.push(`<button class="cal-cell ${iso === S.TODAY ? 'today' : ''} ${iso === st.day ? 'sel' : ''} ${iso < S.TODAY ? 'past' : ''}" data-day="${iso}">
          <span class="cal-d">${d}</span>
          ${s && s.inc ? `<span class="cal-v pos">+${U.money0(s.inc).replace('R$', '').trim()}</span>` : ''}
          ${s && s.out ? `<span class="cal-v">−${U.money0(s.out).replace('R$', '').trim()}</span>` : ''}
          ${evs.length ? `<span class="cal-dots">${evs.slice(0, 4).map((e) => `<i style="background:${e.kind === 'recurring' ? 'var(--faint)' : e.color}" title="${U.esc(e.title)}"></i>`).join('')}${evs.length > 4 ? '<b>+' + (evs.length - 4) + '</b>' : ''}</span>` : ''}
        </button>`);
      }

      const day = byDay[st.day] || { tx: [], ev: [] };
      const nextAll = S.upcoming(S.TODAY, 30).filter((e) => e.kind !== 'closing' && (st.filter === 'all' || e.kind !== 'recurring'));
      const next = st.showAll ? nextAll : nextAll.slice(0, 12);
      let lastDate = '';
      const evRow = (e) => `
        <a class="list-row ev-row" href="${e.href}">
          <span class="bubble sm" style="--c:${e.color}">${icon(e.icon)}</span>
          <div class="grow"><b style="font-weight:600" class="truncate">${U.esc(e.title)}</b><small>${KIND[e.kind]}${e.note ? ' · ' + U.esc(e.note) : ''}</small></div>
          ${e.amount != null ? `<b class="num ${e.amount > 0 ? 'pos' : ''}">${U.signed(e.amount)}</b>` : ''}
        </a>`;

      view.innerHTML = `
        <div class="kpis" style="margin-bottom:18px">
          <div class="kpi"><small>Entradas ${isFuture ? 'lançadas' : 'realizadas'}</small><div class="v pos">${UI.amt(sum.inc)}</div></div>
          <div class="kpi"><small>Saídas ${isFuture ? 'lançadas' : 'realizadas'}</small><div class="v neg">${UI.amt(sum.out)}</div></div>
          <div class="kpi"><small>${isCur ? 'Ainda a pagar até o fim do mês' : 'Previsto a pagar no mês'}</small><div class="v">${UI.amt(toPay)}</div><small>${ev.filter((e) => e.amount < 0).length} compromisso(s)${toReceive ? ' · a receber ' + U.money(toReceive) : ''}</small></div>
          ${isCur || isFuture ? `<div class="kpi feature"><small>Saldo projetado no fim do mês</small><div class="v">${UI.amt(projected)}</div><small>saldo em contas hoje + previstos</small></div>` : ''}
        </div>

        <div class="grid grid-main-side" style="align-items:start">
          <div class="card flush">
            <div class="toolbar">
              <div class="month-nav">
                <button class="icon-btn" data-act="prev" aria-label="Mês anterior">${icon('chevL')}</button>
                <h3>${U.ymLabel(st.month)}</h3>
                <button class="icon-btn" data-act="next" aria-label="Próximo mês">${icon('chevR')}</button>
              </div>
              ${!isCur ? `<button class="btn btn-ghost btn-sm" data-act="today">Hoje</button>` : ''}
              <span class="spacer"></span>
              <div class="seg"><button class="${st.filter === 'all' ? 'active' : ''}" data-filter="all">Tudo</button><button class="${st.filter === 'fixed' ? 'active' : ''}" data-filter="fixed">Só vencimentos</button></div>
            </div>
            <div class="cal">
              ${['dom', 'seg', 'ter', 'qua', 'qui', 'sex', 'sáb'].map((d) => `<div class="cal-h">${d}</div>`).join('')}
              ${cells.join('')}
            </div>
            <div class="chart-legend" style="padding:0 20px 16px;justify-content:flex-start">
              <span><i style="background:var(--pos)"></i>Entradas do dia</span>
              <span><i style="background:var(--ink)"></i>Saídas do dia</span>
              <span><i style="background:#820ad1"></i>Fatura / parcela / seguro</span>
              <span><i style="background:var(--faint)"></i>Recorrência prevista</span>
            </div>
          </div>

          <div class="stack">
            <div class="card">
              <div class="card-head"><h3>${U.weekday(st.day)}, ${U.dateLong(st.day)}</h3><button class="btn btn-outline btn-sm" data-act="new">${icon('plus')} Lançar</button></div>
              ${day.tx.length || day.ev.length ? `
                ${day.tx.map((t) => `<a class="list-row ev-row" href="#/lancamentos?month=${U.ym(t.date)}&open=${t.id}">${UI.catBubble(t.categoryId, 'sm')}<div class="grow"><b style="font-weight:600" class="truncate">${U.esc(t.description || t.merchant)}</b><small>${U.esc(S.paymentLabel(t.payment).label)}</small></div><b class="num ${t.amount > 0 ? 'pos' : ''}">${U.signed(t.amount)}</b></a>`).join('')}
                ${day.ev.map(evRow).join('')}`
              : `<p class="muted" style="margin:0">Nada lançado nem previsto para este dia.</p>`}
            </div>
            <div class="card">
              <div class="card-head"><h3>Próximos 30 dias</h3><small class="muted num" title="Soma dos valores previstos">${U.signed(U.sum(nextAll, (e) => e.amount || 0))}</small></div>
              ${next.length ? next.map((e) => { const head = e.date !== lastDate ? `<div class="ev-date">${U.weekday(e.date)} ${U.dateBR(e.date)}${e.date === S.TODAY ? ' · hoje' : ''}</div>` : ''; lastDate = e.date; return head + evRow(e); }).join('') : '<p class="muted" style="margin:0">Nenhum compromisso nos próximos 30 dias.</p>'}
              ${nextAll.length > 12 ? `<button class="btn btn-ghost btn-sm" style="width:100%;margin-top:8px" data-act="more">${st.showAll ? 'Mostrar menos' : 'Ver todos os ' + nextAll.length}</button>` : ''}
            </div>
          </div>
        </div>`;

      view.onclick = (e) => {
        const d = e.target.closest('[data-day]'); if (d) { st.day = d.dataset.day; return PAGES.agenda.render(view); }
        const f = e.target.closest('[data-filter]'); if (f) { st.filter = f.dataset.filter; return PAGES.agenda.render(view); }
        const b = e.target.closest('[data-act]'); if (!b) return;
        const act = b.dataset.act;
        if (act === 'prev' || act === 'next') { st.month = U.ymShift(st.month, act === 'prev' ? -1 : 1); st.day = st.month === U.ym(S.TODAY) ? S.TODAY : st.month + '-01'; PAGES.agenda.render(view); }
        if (act === 'more') { st.showAll = !st.showAll; PAGES.agenda.render(view); }
        if (act === 'today') { st.month = U.ym(S.TODAY); st.day = S.TODAY; PAGES.agenda.render(view); }
        if (act === 'new') location.hash = '#/lancamentos?month=' + U.ym(st.day) + '&new=1&date=' + st.day;
      };
    }
  };
})();
