/* Relatórios: fluxo de caixa, tendência por categoria, tags */
window.PAGES = window.PAGES || {};
(function () {
  const st = { n: 6, kind: 'expense', sort: 'total' };

  /** Meses do período, começando no primeiro mês que tem lançamentos */
  function months() {
    const cur = U.ym(S.TODAY);
    const firstTx = S.state.transactions.reduce((m, t) => (t.date < m ? t.date : m), S.TODAY);
    return Array.from({ length: st.n }, (_, i) => U.ymShift(cur, i - st.n + 1)).filter((ym) => ym >= U.ym(firstTx));
  }

  /** Barras de entradas x saídas por mês com linha do resultado */
  function flowChart(rows) {
    const W = 720, H = 260, padL = 78, padB = 26, padT = 14, padR = 10;
    const maxV = Math.max(1, ...rows.map((r) => Math.max(r.inc, r.out))) * 1.1;
    const minNet = Math.min(0, ...rows.map((r) => r.net));
    const lo = minNet * 1.1, hi = maxV;
    const Y = (v) => padT + (H - padT - padB) * (1 - (v - lo) / (hi - lo));
    const bw = (W - padL - padR) / rows.length;
    const ticks = [0, 0.25, 0.5, 0.75, 1].map((f) => lo + (hi - lo) * f);
    const cx = (i) => padL + bw * i + bw / 2;
    const line = rows.map((r, i) => (i ? 'L' : 'M') + cx(i).toFixed(1) + ' ' + Y(r.net).toFixed(1)).join(' ');
    return `<svg class="chart-svg" viewBox="0 0 ${W} ${H}" role="img" aria-label="Entradas e saídas por mês">
      ${ticks.map((v) => `<line x1="${padL}" x2="${W - padR}" y1="${Y(v)}" y2="${Y(v)}" stroke="var(--line)"/><text x="${padL - 8}" y="${Y(v) + 4}" text-anchor="end" class="axis-label">${U.money0(v)}</text>`).join('')}
      <line x1="${padL}" x2="${W - padR}" y1="${Y(0)}" y2="${Y(0)}" stroke="var(--line-2)"/>
      ${rows.map((r, i) => {
        const w = Math.min(26, bw * 0.3), x = cx(i);
        return `<rect x="${x - w - 2}" y="${Y(r.inc)}" width="${w}" height="${Math.max(0, Y(0) - Y(r.inc))}" fill="var(--pos)" opacity=".85"><title>${U.ymLabel(r.ym)} · entradas ${U.money(r.inc)}</title></rect>
          <rect x="${x + 2}" y="${Y(r.out)}" width="${w}" height="${Math.max(0, Y(0) - Y(r.out))}" fill="var(--orange)" opacity=".85"><title>${U.ymLabel(r.ym)} · saídas ${U.money(r.out)}</title></rect>
          <text x="${x}" y="${H - 6}" text-anchor="middle" class="axis-label">${U.MONTHS[+r.ym.slice(5) - 1].slice(0, 3)}/${r.ym.slice(2, 4)}</text>`;
      }).join('')}
      <path d="${line}" fill="none" stroke="var(--forest)" stroke-width="2.2"/>
      ${rows.map((r, i) => `<circle cx="${cx(i)}" cy="${Y(r.net)}" r="4" fill="var(--surface)" stroke="var(--forest)" stroke-width="2"><title>Resultado ${U.money(r.net)}</title></circle>`).join('')}
    </svg>
    <div class="chart-legend"><span><i style="background:var(--pos)"></i>Entradas</span><span><i style="background:var(--orange)"></i>Saídas</span><span><i style="background:var(--forest);height:3px"></i>Resultado do mês</span></div>`;
  }

  function spark(vals, color) {
    const W = 90, H = 26, max = Math.max(1, ...vals);
    const X = (i) => (vals.length === 1 ? W / 2 : (W * i) / (vals.length - 1));
    const d = vals.map((v, i) => (i ? 'L' : 'M') + X(i).toFixed(1) + ' ' + (H - 2 - (H - 4) * (v / max)).toFixed(1)).join(' ');
    return `<svg width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" class="spark"><path d="${d}" fill="none" stroke="${color}" stroke-width="1.8" stroke-linejoin="round"/></svg>`;
  }

  PAGES.relatorios = {
    render(view) {
      const ms = months();
      const rows = ms.map((ym) => ({ ym, ...S.monthSummary(ym) }));
      const withData = rows.filter((r) => r.inc || r.out);
      const avgInc = withData.length ? U.sum(withData, (r) => r.inc) / withData.length : 0;
      const avgOut = withData.length ? U.sum(withData, (r) => r.out) / withData.length : 0;
      const totInc = U.sum(rows, (r) => r.inc), totOut = U.sum(rows, (r) => r.out);
      const rate = totInc ? (totInc - totOut) / totInc : 0;
      const best = withData.slice().sort((a, b) => b.net - a.net)[0];

      // Matriz categoria x mês
      const matrix = {};
      ms.forEach((ym, i) => S.monthTx(ym).forEach((t) => {
        const c = S.cat(t.categoryId); const g = c && S.group(c.group);
        if (!c || !g) return;
        if (st.kind === 'expense' && !(g.kind === 'expense' || g.kind === 'invest')) return;
        if (st.kind === 'income' && g.kind !== 'income') return;
        const m = (matrix[c.id] = matrix[c.id] || { cat: c, g, vals: ms.map(() => 0) });
        m.vals[i] += st.kind === 'income' ? t.amount : -t.amount;
      }));
      let cats = Object.values(matrix).map((m) => {
        const total = U.sum(m.vals);
        // Compara o último mês fechado com a média dos fechados anteriores (o mês atual ainda está em andamento)
        const closed = m.vals.slice(0, -1);
        const last = closed[closed.length - 1];
        const prev = closed.slice(0, -1); const prevAvg = prev.length ? U.sum(prev) / prev.length : 0;
        return { ...m, total, avg: total / ms.length, last, change: prevAvg && last != null ? (last - prevAvg) / prevAvg : null };
      }).filter((m) => m.total > 0);
      const sorters = { total: (a, b) => b.total - a.total, change: (a, b) => (b.change ?? -9) - (a.change ?? -9), name: (a, b) => a.cat.name.localeCompare(b.cat.name) };
      cats.sort(sorters[st.sort]);
      const grand = U.sum(cats, (c) => c.total);

      // Tags
      const tags = {};
      ms.forEach((ym) => S.monthTx(ym).forEach((t) => { if (!t.tag) return; const x = (tags[t.tag] = tags[t.tag] || { inc: 0, out: 0, n: 0 }); x.n++; if (t.amount >= 0) x.inc += t.amount; else x.out -= t.amount; }));
      const tagList = Object.entries(tags).sort((a, b) => b[1].out - a[1].out);

      view.innerHTML = `
        <div class="row-between" style="margin-bottom:16px;flex-wrap:wrap">
          <div class="seg">${[[3, '3 meses'], [6, '6 meses'], [12, '12 meses']].map(([n, l]) => `<button class="${st.n === n ? 'active' : ''}" data-n="${n}">${l}</button>`).join('')}</div>
          <button class="btn btn-outline btn-sm" data-act="export">${icon('download')} Exportar CSV</button>
        </div>

        <div class="kpis" style="margin-bottom:18px">
          <div class="kpi"><small>Entrada média mensal</small><div class="v pos">${UI.amt(avgInc)}</div></div>
          <div class="kpi"><small>Saída média mensal</small><div class="v neg">${UI.amt(avgOut)}</div></div>
          <div class="kpi"><small>Taxa de poupança no período</small><div class="v ${rate < 0 ? 'neg-ink' : ''}">${U.pct(rate)}</div><small>${rate >= 0.2 ? 'Ótimo: acima de 20%' : rate >= 0.1 ? 'Bom: entre 10% e 20%' : rate >= 0 ? 'Baixa: abaixo de 10%' : 'Gastos acima da renda'}</small></div>
          <div class="kpi"><small>Melhor mês</small><div class="v sm">${best ? U.ymLabel(best.ym) : '—'}</div><small>${best ? 'resultado ' + U.money(best.net) : ''}</small></div>
        </div>

        <div class="grid grid-main-side" style="align-items:start">
          <div class="card"><div class="card-head"><h3>Fluxo de caixa</h3><small class="muted">Classificação neutra não entra</small></div>${flowChart(rows)}</div>
          <div class="card flush">
            <div class="table-wrap" style="padding-top:12px"><table class="tbl compact">
              <thead><tr><th>Mês</th><th class="r">Entradas</th><th class="r">Saídas</th><th class="r">Resultado</th><th class="r">Poupança</th></tr></thead>
              <tbody>${rows.slice().reverse().map((r) => `<tr>
                <td><a class="link-btn" style="color:var(--ink)" href="#/lancamentos?month=${r.ym}">${U.MONTHS[+r.ym.slice(5) - 1].slice(0, 3)}/${r.ym.slice(2, 4)}</a></td>
                <td class="r num">${U.money0(r.inc)}</td><td class="r num">${U.money0(r.out)}</td>
                <td class="r num ${r.net < 0 ? 'neg-txt' : 'pos'}">${U.money0(r.net)}</td>
                <td class="r num">${r.inc ? U.pct(r.net / r.inc, 0) : '—'}</td></tr>`).join('')}
              ${ms.length < st.n ? `<tr><td colspan="5" class="muted" style="font-size:12px">Sem lançamentos antes de ${U.ymLabel(ms[0])}.</td></tr>` : ''}</tbody>
            </table></div>
          </div>
        </div>

        <div class="section-title">
          <h2>Tendência por categoria</h2>
          <div class="seg"><button class="${st.kind === 'expense' ? 'active' : ''}" data-kind="expense">Saídas</button><button class="${st.kind === 'income' ? 'active' : ''}" data-kind="income">Entradas</button></div>
          <select class="input" style="width:auto;height:36px" data-sort>
            <option value="total" ${st.sort === 'total' ? 'selected' : ''}>Maior total</option>
            <option value="change" ${st.sort === 'change' ? 'selected' : ''}>Maior alta no último mês fechado</option>
            <option value="name" ${st.sort === 'name' ? 'selected' : ''}>Nome (A–Z)</option>
          </select>
        </div>
        <div class="card flush"><div class="table-wrap" style="padding-top:12px">
          ${cats.length ? `<table class="tbl">
            <thead><tr><th></th><th>Categoria</th>${ms.map((ym) => `<th class="r">${U.MONTHS[+ym.slice(5) - 1].slice(0, 3)}</th>`).join('')}<th>Tendência</th><th class="r">Média</th><th class="r">% do total</th><th class="r" title="Último mês fechado comparado à média dos meses anteriores">Últ. mês fechado</th></tr></thead>
            <tbody>${cats.map((m) => `<tr class="click-row" data-cat="${m.cat.id}">
              <td style="width:46px">${UI.catBubble(m.cat.id, 'sm')}</td>
              <td><b style="font-weight:600">${U.esc(m.cat.name)}</b><small class="muted" style="display:block;font-size:11.5px">${U.esc(m.g.name)}</small></td>
              ${m.vals.map((v) => `<td class="r num">${v ? U.money0(v).replace('R$', '').trim() : '<span class="muted">—</span>'}</td>`).join('')}
              <td>${spark(m.vals, m.g.color)}</td>
              <td class="r num">${U.money0(m.avg)}</td>
              <td class="r num">${U.pct(grand ? m.total / grand : 0)}</td>
              <td class="r">${m.change == null ? '<span class="muted">—</span>' : `<span class="delta ${(m.change > 0) === (st.kind === 'expense') ? 'bad' : 'good'}">${icon(m.change > 0 ? 'trendUp' : 'trendDown')}<b>${m.change > 0 ? '+' : '−'}${U.pct(Math.abs(Math.min(m.change, 9.99)), 0)}</b></span>`}</td>
            </tr>`).join('')}</tbody>
            <tfoot><tr><td></td><td><b>Total</b></td>${ms.map((_, i) => `<td class="r num"><b>${U.money0(U.sum(cats, (m) => m.vals[i])).replace('R$', '').trim()}</b></td>`).join('')}<td></td><td class="r num"><b>${U.money0(grand / ms.length)}</b></td><td></td><td></td></tr></tfoot>
          </table>` : UI.emptyState('chartLine', 'Sem lançamentos categorizados no período.')}
        </div></div>

        <div class="grid grid-2" style="margin-top:16px;align-items:start">
          <div class="card">
            <div class="card-head"><h3>Gastos por tag</h3><small class="muted">no período</small></div>
            ${tagList.length ? tagList.map(([tag, x]) => `<div class="list-row"><span class="tag">${U.esc(tag)}</span><div class="grow"><small>${x.n} lançamento${x.n > 1 ? 's' : ''}</small></div>${x.inc ? `<b class="num pos">${U.signed(x.inc)}</b>` : ''}${x.out ? `<b class="num">${U.signed(-x.out)}</b>` : ''}</div>`).join('')
              : '<p class="muted" style="margin:0">Use tags nos lançamentos (ex.: Férias, Reembolso) para ver quanto cada assunto custou.</p>'}
          </div>
          <div class="card">
            <div class="card-head"><h3>Outros relatórios</h3></div>
            <a class="list-row ev-row" href="#/patrimonio"><span class="bubble sm">${icon('bank')}</span><div class="grow"><b style="font-weight:600">Evolução do patrimônio</b><small>Patrimônio líquido mês a mês</small></div>${icon('chevR')}</a>
            <a class="list-row ev-row" href="#/plano"><span class="bubble sm">${icon('target')}</span><div class="grow"><b style="font-weight:600">Metas do plano</b><small>Gasto do mês ou do ano contra a meta de cada categoria</small></div>${icon('chevR')}</a>
            <a class="list-row ev-row" href="#/investimentos"><span class="bubble sm">${icon('pie')}</span><div class="grow"><b style="font-weight:600">Composição da carteira</b><small>Por classe, categoria e objetivo</small></div>${icon('chevR')}</a>
          </div>
        </div>`;

      view.onclick = (e) => {
        const n = e.target.closest('[data-n]'); if (n) { st.n = +n.dataset.n; return PAGES.relatorios.render(view); }
        const k = e.target.closest('[data-kind]'); if (k) { st.kind = k.dataset.kind; return PAGES.relatorios.render(view); }
        const r = e.target.closest('tr[data-cat]'); if (r) { location.hash = '#/lancamentos?cat=' + r.dataset.cat; return; }
        const b = e.target.closest('[data-act="export"]');
        if (b) {
          const out = [['Categoria', 'Classificação', ...ms.map((ym) => U.ymLabel(ym)), 'Média', 'Total']];
          cats.forEach((m) => out.push([m.cat.name, m.g.name, ...m.vals.map(U.csvNum), U.csvNum(m.avg), U.csvNum(m.total)]));
          out.push([]); out.push(['Mês', 'Entradas', 'Saídas', 'Resultado']);
          rows.forEach((r) => out.push([U.ymLabel(r.ym), U.csvNum(r.inc), U.csvNum(r.out), U.csvNum(r.net)]));
          U.downloadCSV('relatorio-' + ms[0] + '-a-' + ms[ms.length - 1] + '.csv', out);
          UI.toast('Relatório exportado');
        }
      };
      view.querySelector('[data-sort]').onchange = (e) => { st.sort = e.target.value; PAGES.relatorios.render(view); };
    }
  };
})();
