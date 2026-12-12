/* Plano: renda x gastos médios, metas por categoria */
window.PAGES = window.PAGES || {};
(function () {
  const st = { mode: 'atual', month: U.ym(S.TODAY), period: 'mensal', sort: 'avg' };
  const PLAN_GROUPS = ['renda', 'obrig', 'naoobrig', 'dizimo', 'empresa', 'financ', 'dividas', 'projetos', 'invest'];

  function spentInPeriod() {
    if (st.period === 'mensal') return S.spentByCategory(st.month);
    const y = st.month.slice(0, 4); const m = {};
    S.state.transactions.filter((t) => t.date.startsWith(y) && t.categoryId).forEach((t) => { m[t.categoryId] = (m[t.categoryId] || 0) - t.amount; });
    return m;
  }

  /** Gráfico de barras: renda x despesas empilhadas por classificação */
  /** Texto branco em fundos escuros, escuro em fundos claros */
  function labelFill(hex) {
    const n = parseInt(hex.replace('#', ''), 16);
    const l = (0.299 * (n >> 16) + 0.587 * ((n >> 8) & 255) + 0.114 * (n & 255)) / 255;
    return l > 0.6 ? 'rgba(19,32,26,.8)' : '#fff';
  }

  function barChart(t) {
    const incomeColor = (S.group('renda') || { color: '#8cc63f' }).color;
    const goal = st.mode === 'metas';
    const income = goal ? t.incomeGoal : t.income;
    const by = goal ? t.byGroupGoal : t.byGroup;
    const groups = S.state.groups.filter((g) => (g.kind === 'expense' || g.kind === 'invest') && by[g.id] > 0);
    const total = U.sum(groups, (g) => by[g.id]);
    const max = Math.max(income, total, 1) * 1.05;
    const W = 520, H = 300, padL = 70, padB = 10, top = 10;
    const y = (v) => top + (H - top - padB) * (1 - v / max);
    const ticks = [0, 0.25, 0.5, 0.75, 1].map((f) => max / 1.05 * f);
    let acc = 0;
    const stack = groups.map((g) => {
      const v = by[g.id]; const y1 = y(acc + v), y0 = y(acc); acc += v;
      const h = y0 - y1;
      return `<rect x="200" y="${y1}" width="300" height="${Math.max(0, h - 1)}" fill="${g.color}" opacity=".92"><title>${U.esc(g.name)}: ${U.money(v)}</title></rect>
        ${h > 22 ? `<text x="350" y="${y1 + h / 2 + 4}" text-anchor="middle" class="bar-label" style="fill:${labelFill(g.color)}">${U.money0(v)}</text>` : ''}`;
    }).join('');
    return `
      <svg class="chart-svg" viewBox="0 0 ${W} ${H + 20}" role="img" aria-label="Renda ${U.money(income)} e gastos ${U.money(total)}">
        ${ticks.map((v) => `<line x1="${padL}" x2="${W}" y1="${y(v)}" y2="${y(v)}" stroke="var(--line)"/><text x="${padL - 8}" y="${y(v) + 4}" text-anchor="end" class="axis-label">${U.money0(v)}</text>`).join('')}
        <rect x="95" y="${y(income)}" width="80" height="${y(0) - y(income)}" fill="${incomeColor}" opacity=".9"><title>Renda: ${U.money(income)}</title></rect>
        <text x="135" y="${y(income) + (y(0) - y(income)) / 2 + 4}" text-anchor="middle" class="bar-label" style="fill:${labelFill(incomeColor)}">${U.money0(income)}</text>
        ${stack}
        <text x="135" y="${H + 16}" text-anchor="middle" class="axis-label">Renda</text>
        <text x="350" y="${H + 16}" text-anchor="middle" class="axis-label">Gastos</text>
      </svg>
      <div class="chart-legend">
        <span><i style="background:${incomeColor}"></i>Renda</span>
        ${groups.map((g) => `<span><i style="background:${g.color}"></i>${U.esc(g.name)}</span>`).join('')}
      </div>`;
  }

  PAGES.plano = {
    render(view) {
      const t = S.planTotals();
      const balance = t.income - t.expense;
      const spent = spentInPeriod();
      const mult = st.period === 'anual' ? 12 : 1;
      const savings = U.sum(Object.entries(S.state.plan), ([id, p]) => { const g = S.catGroup(id); return g && g.kind === 'expense' && p.goal < p.avg ? p.avg - p.goal : 0; });

      let items = S.state.categories.filter((c) => {
        const g = S.group(c.group); const p = S.state.plan[c.id];
        return g && (g.kind === 'expense' || g.kind === 'invest') && ((p && (p.avg || p.goal)) || spent[c.id] > 0);
      });
      const sorters = {
        avg: (a, b) => S.planFor(b.id).avg - S.planFor(a.id).avg,
        goal: (a, b) => S.planFor(b.id).goal - S.planFor(a.id).goal,
        spent: (a, b) => (spent[b.id] || 0) - (spent[a.id] || 0),
        name: (a, b) => a.name.localeCompare(b.name)
      };
      items.sort(sorters[st.sort]);

      const sortLabel = { avg: 'Maior média', goal: 'Maior meta', spent: 'Maior gasto', name: 'Nome (A–Z)' };

      view.innerHTML = `
        <div class="kpis" style="margin-bottom:18px">
          <div class="kpi"><small>Renda média</small><div class="v pos">${U.money(t.income)}</div></div>
          <div class="kpi"><small>Gastos médios</small><div class="v neg">${U.money(t.expense)}</div></div>
          <div class="kpi"><small>Saldo do plano</small><div class="v ${balance < 0 ? 'neg' : ''}">${balance < 0 ? '−' : ''}${U.money(Math.abs(balance))}</div></div>
        </div>

        <div class="grid grid-main-side" style="align-items:start">
          <div class="stack">
            <div class="card">
              <div class="row-between" style="margin-bottom:14px">
                <div class="seg"><button class="${st.mode === 'atual' ? 'active' : ''}" data-mode="atual">Atual</button><button class="${st.mode === 'metas' ? 'active' : ''}" data-mode="metas">Com metas</button></div>
                <button class="icon-btn" data-act="recalc" title="Recalcular médias pelos últimos 3 meses">${icon('refresh')}</button>
              </div>
              ${barChart(t)}
            </div>

            ${balance < 0 ? `<div class="callout"><span class="bubble" style="--c:var(--neg)">${icon('moneyBag')}</span><p>Vocês gastam <b class="neg">${U.money(-balance)} (${U.pct(-balance / (t.income || 1))})</b> a mais do que ganham. Criem metas para otimizar os gastos e começar a poupar para os objetivos.</p></div>`
              : `<div class="callout"><span class="bubble" style="--c:var(--pos)">${icon('moneyBag')}</span><p>O plano sobra <b class="pos">${U.money(balance)}</b> por mês. Direcione esse valor para investimentos e projetos.</p></div>`}
            <div class="callout"><span class="bubble" style="--c:#1f6150">${icon('piggy')}</span><p>De acordo com o estilo de vida atual, a reserva de emergência ideal é de <b style="color:var(--forest-3)">${U.money(S.emergencyTarget())}</b> (${S.state.emergencyMonths} meses de custos essenciais).</p><button class="icon-btn" data-act="emerg" title="Alterar meses">${icon('edit')}</button></div>

            <div class="card">
              <div class="card-head"><h3>Médias por classificação</h3></div>
              ${PLAN_GROUPS.map((gid) => {
                const g = S.group(gid); if (!g) return '';
                const cats = S.state.categories.filter((c) => c.group === gid);
                const avg = U.sum(cats, (c) => S.planFor(c.id).avg), goal = U.sum(cats, (c) => S.planFor(c.id).goal);
                return `<div class="list-row"><span class="bubble sm" style="--c:${g.color}">${icon(gid === 'renda' ? 'money' : 'tags')}</span><div class="grow"><b style="font-weight:500">${U.esc(g.name)}</b><small>Média ${U.money(avg)} · Meta ${U.money(goal)}</small></div><button class="btn btn-outline btn-sm" data-edit-group="${gid}">${icon('edit')} Editar</button></div>`;
              }).join('')}
            </div>
          </div>

          <div class="card flush">
            <div class="callout" style="border:0;border-bottom:1px solid var(--line);border-radius:var(--radius) var(--radius) 0 0">
              <span class="bubble" style="--c:#1f6150">${icon('check')}</span>
              <p>Ao cumprir as metas, vocês economizarão <b style="color:var(--forest-3)">${U.money(savings)}</b> por mês, totalizando <b style="color:var(--forest-3)">${U.money(savings * 12)}</b> no ano.</p>
            </div>
            <div class="toolbar" style="border-bottom:0;padding-bottom:4px">
              <div class="month-nav">
                <button class="icon-btn" data-act="prev">${icon('chevL')}</button>
                <h3 style="min-width:0;font-size:16px">${st.period === 'anual' ? 'Ano de ' + st.month.slice(0, 4) : U.ymLabel(st.month)}</h3>
                <button class="icon-btn" data-act="next">${icon('chevR')}</button>
              </div>
              <div class="toolbar-actions">
              <select class="input" style="width:auto;height:34px;border-radius:99px" data-period><option value="mensal" ${st.period === 'mensal' ? 'selected' : ''}>Mensal</option><option value="anual" ${st.period === 'anual' ? 'selected' : ''}>Anual</option></select>
              <button class="icon-btn" data-act="sort" title="Ordenar: ${sortLabel[st.sort]}">${icon('sort')}</button>
              <button class="icon-btn" data-act="add" title="Adicionar meta">${icon('plusCircle')}</button>
              </div>
            </div>
            <div style="padding:0 22px 12px">
              <small class="muted">Ordenado por: ${sortLabel[st.sort]}</small>
              ${items.length ? items.map((c) => {
                const g = S.group(c.group); const p = S.planFor(c.id);
                const avg = p.avg * mult, goal = p.goal * mult, s = spent[c.id] || 0;
                const over = s > goal;
                const max = Math.max(avg, goal, s, 1);
                return `
                <div class="plan-item">
                  ${UI.catBubble(c.id)}
                  <div>
                    <div class="top">
                      <button class="name ${over ? 'over' : ''}" data-cat="${c.id}">${U.esc(c.name)} ${over ? icon('info') : ''}</button>
                      <span class="avg num" title="Média">${U.money(avg)}</span>
                    </div>
                    ${UI.progress(s, max, { color: g.color, marker: goal })}
                    <div class="bottom">
                      <span>${st.period === 'anual' ? 'Ano' : 'Mês'}: ${U.money(s)} (${over ? 'Resta ' + U.money(0) : 'Restam ' + U.money(goal - s)})</span>
                      <span class="meta">Meta: ${U.money(goal)}</span>
                    </div>
                  </div>
                </div>`;
              }).join('') : UI.emptyState('target', 'Nenhuma meta cadastrada.')}
            </div>
          </div>
        </div>`;

      view.onclick = (e) => onClick(e, view);
      view.querySelector('[data-period]').onchange = (e) => { st.period = e.target.value; PAGES.plano.render(view); };
    }
  };

  function onClick(e, view) {
    const m = e.target.closest('[data-mode]'); if (m) { st.mode = m.dataset.mode; return PAGES.plano.render(view); }
    const eg = e.target.closest('[data-edit-group]'); if (eg) return editGroup(eg.dataset.editGroup);
    const ec = e.target.closest('[data-cat]'); if (ec) return editCat(ec.dataset.cat);
    const b = e.target.closest('[data-act]'); if (!b) return;
    const act = b.dataset.act;
    if (act === 'prev') { st.month = U.ymShift(st.month, st.period === 'anual' ? -12 : -1); PAGES.plano.render(view); }
    if (act === 'next') { st.month = U.ymShift(st.month, st.period === 'anual' ? 12 : 1); PAGES.plano.render(view); }
    if (act === 'sort') { const order = ['avg', 'goal', 'spent', 'name']; st.sort = order[(order.indexOf(st.sort) + 1) % order.length]; PAGES.plano.render(view); }
    if (act === 'add') UI.pickCategory({ allowNone: false, onPick: (id) => id && editCat(id) });
    if (act === 'emerg') UI.formModal({
      title: 'Reserva de emergência', size: 'sm',
      fields: [{ name: 'months', label: 'Quantos meses de custos essenciais?', type: 'number', value: S.state.emergencyMonths, min: 1, max: 24, required: true, hint: 'Custos essenciais: obrigatórias + financiamentos + dívidas + dízimo = ' + U.money(S.essentialMonthly()) + '/mês' }],
      onSubmit: (v) => { S.state.emergencyMonths = Math.max(1, v.months); S.save(); }
    });
    if (act === 'recalc') recalc();
  }

  function editCat(id) {
    const c = S.cat(id); const p = S.planFor(id);
    UI.formModal({
      title: c.name, size: 'sm',
      fields: [
        { name: 'avg', label: 'Valor médio mensal', type: 'money', value: p.avg, half: true },
        { name: 'goal', label: 'Meta mensal', type: 'money', value: p.goal, half: true }
      ],
      onSubmit: (v) => { S.state.plan[id] = { avg: v.avg, goal: v.goal }; S.save(); UI.toast('Meta salva'); }
    });
  }

  /** Modal "Quanto você costuma gastar em …?" */
  function editGroup(gid) {
    const g = S.group(gid);
    const cats = S.state.categories.filter((c) => c.group === gid).sort((a, b) => S.planFor(b.id).avg - S.planFor(a.id).avg);
    let period = 'mensal';
    const maxAvg = Math.max(1, ...cats.map((c) => S.planFor(c.id).avg));
    const verb = g.kind === 'income' ? 'costumam receber em' : 'costumam gastar em';
    UI.openModal({
      title: 'Editar média de ' + (g.kind === 'income' ? 'renda' : 'gastos'), size: 'lg',
      body: `
        <h3 style="font-size:22px;margin:0 0 16px;letter-spacing:-.01em">Quanto vocês ${verb} ${U.esc(g.name)}?</h3>
        <div class="seg" style="margin-bottom:20px"><button class="active" data-per="mensal">Mensal</button><button data-per="anual">Anual</button></div>
        <div class="avg-head"><span></span><span>Categoria</span><span>Valor médio</span><span>Meta</span></div>
        ${cats.map((c) => { const p = S.planFor(c.id); return `
          <div class="avg-row" data-row="${c.id}">
            ${UI.catBubble(c.id)}
            <div><b>${U.esc(c.name)}</b>${c.desc ? `<small>${U.esc(c.desc)}</small>` : '<small>&nbsp;</small>'}${UI.progress(p.avg, maxAvg, { color: g.color })}</div>
            <input class="input" data-avg data-money inputmode="numeric" value="${U.moneyInputValue(p.avg)}" aria-label="Valor médio ${U.esc(c.name)}">
            <input class="input" data-goal data-money inputmode="numeric" value="${U.moneyInputValue(p.goal)}" aria-label="Meta ${U.esc(c.name)}">
          </div>`; }).join('')}`,
      footer: '<button class="btn btn-ghost" data-close>Cancelar</button><button class="btn btn-primary" data-save>Salvar médias</button>',
      onMount(el, api) {
        el.querySelectorAll('[data-money]').forEach((i) => U.maskMoney(i));
        el.querySelectorAll('[data-per]').forEach((b) => b.addEventListener('click', () => {
          if (b.dataset.per === period) return;
          const f = b.dataset.per === 'anual' ? 12 : 1 / 12;
          period = b.dataset.per;
          el.querySelectorAll('[data-per]').forEach((x) => x.classList.toggle('active', x === b));
          el.querySelectorAll('[data-avg],[data-goal]').forEach((i) => { i.value = U.moneyInputValue(U.parse(i.value) * f); });
        }));
        el.querySelector('[data-save]').addEventListener('click', () => {
          const f = period === 'anual' ? 1 / 12 : 1;
          el.querySelectorAll('[data-row]').forEach((r) => {
            const avg = Math.round(U.parse(r.querySelector('[data-avg]').value) * f * 100) / 100;
            const goal = Math.round(U.parse(r.querySelector('[data-goal]').value) * f * 100) / 100;
            if (avg || goal) S.state.plan[r.dataset.row] = { avg, goal }; else delete S.state.plan[r.dataset.row];
          });
          api.close(); S.save(); UI.toast('Médias salvas');
        });
      }
    });
  }

  /** Recalcula as médias com base nos 3 meses fechados anteriores */
  async function recalc() {
    const cur = U.ym(S.TODAY);
    const months = [1, 2, 3].map((i) => U.ymShift(cur, -i));
    const sums = {};
    months.forEach((ym) => { const sp = S.spentByCategory(ym); Object.entries(sp).forEach(([k, v]) => { sums[k] = (sums[k] || 0) + v; }); });
    const has = Object.keys(sums).length;
    if (!has) return UI.toast('Sem lançamentos nos últimos 3 meses', 'err');
    if (!(await UI.confirmDialog(`Recalcular os valores médios usando ${U.ymLabel(months[2])} a ${U.ymLabel(months[0])}? As metas não serão alteradas.`, { okText: 'Recalcular', danger: false }))) return;
    Object.entries(sums).forEach(([id, v]) => {
      const g = S.catGroup(id); if (!g || g.kind === 'neutral') return;
      const avg = Math.round(Math.abs(v) / 3 * 100) / 100;
      S.state.plan[id] = { avg, goal: (S.state.plan[id] || {}).goal ?? avg };
    });
    S.save(); UI.toast('Médias recalculadas');
  }
})();
