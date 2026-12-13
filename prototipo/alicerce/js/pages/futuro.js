/* Futuro: independência financeira e projetos de vida */
window.PAGES = window.PAGES || {};
(function () {
  const st = { range: 'max', view: 'prioridade', draft: null };
  const PRI = [
    { id: 'essencial', label: 'Essencial' },
    { id: 'desejo', label: 'Desejo' },
    { id: 'sonho', label: 'Sonho' }
  ];

  function chart(sim) {
    const p = sim.params;
    let pts = sim.points;
    const years = { '2': 2, '5': 5, '10': 10 }[st.range];
    if (years) pts = pts.filter((x) => x.age <= p.currentAge + years);
    const W = 640, H = 300, padL = 92, padB = 28, padT = 12, padR = 10;
    const maxV = Math.max(1, ...pts.map((x) => Math.max(x.projected, x.ideal, x.principal))) * 1.08;
    const minA = pts[0].age, maxA = pts[pts.length - 1].age;
    const X = (a) => padL + (W - padL - padR) * (maxA === minA ? 0 : (a - minA) / (maxA - minA));
    const Y = (v) => padT + (H - padT - padB) * (1 - v / maxV);
    const line = (k) => pts.map((x, i) => (i ? 'L' : 'M') + X(x.age).toFixed(1) + ' ' + Y(x[k]).toFixed(1)).join(' ');
    const area = (k) => line(k) + ` L${X(maxA)} ${Y(0)} L${X(minA)} ${Y(0)} Z`;
    const ticksY = [0, .25, .5, .75, 1].map((f) => maxV / 1.08 * f);
    const step = Math.max(1, Math.ceil((maxA - minA) / 9));
    const ticksX = []; for (let a = minA; a <= maxA; a += step) ticksX.push(a);
    const retire = pts.find((x) => x.age === p.retireAge);
    return `
      <svg class="chart-svg" viewBox="0 0 ${W} ${H}" role="img" aria-label="Projeção de patrimônio por idade">
        ${ticksY.map((v) => `<line x1="${padL}" x2="${W - padR}" y1="${Y(v)}" y2="${Y(v)}" stroke="var(--line)"/><text x="${padL - 8}" y="${Y(v) + 4}" text-anchor="end" class="axis-label">${U.money0(v)}</text>`).join('')}
        ${ticksX.map((a) => `<text x="${X(a)}" y="${H - 8}" text-anchor="middle" class="axis-label">${a}</text>`).join('')}
        <path d="${area('projected')}" fill="#a7d93c" opacity=".45"/>
        <path d="${area('principal')}" fill="#1f6150" opacity=".55"/>
        <path d="${line('ideal')}" fill="none" stroke="var(--orange)" stroke-width="2.2"/>
        ${retire ? `<line x1="${X(retire.age)}" x2="${X(retire.age)}" y1="${padT}" y2="${Y(0)}" stroke="var(--ink)" stroke-dasharray="3 4" opacity=".35"/>
          <circle cx="${X(retire.age)}" cy="${Y(retire.projected)}" r="5" fill="var(--surface)" stroke="var(--ink)" stroke-width="2"><title>Aos ${retire.age}: ${U.money(retire.projected)}</title></circle>
          <text x="${X(retire.age) + 8}" y="${padT + 12}" class="axis-label">Aposentadoria (${retire.age})</text>` : ''}
      </svg>
      <div class="chart-legend">
        <span><i style="background:#a7d93c"></i>Patrimônio total projetado</span>
        <span><i style="background:#1f6150"></i>Principal investido</span>
        <span><i style="background:var(--orange)"></i>Aposentadoria ideal</span>
      </div>`;
  }

  function sliders(r) {
    const sl = (key, label, min, max, step, fmt) => `
      <div class="slider-row">
        <div class="row-between"><span>${label}</span><b data-out="${key}">${fmt(r[key])}</b></div>
        <input type="range" min="${min}" max="${max}" step="${step}" value="${r[key]}" data-sl="${key}" aria-label="${label}">
      </div>`;
    return sl('retireAge', 'Idade de aposentadoria', r.currentAge + 1, 85, 1, (v) => v + ' anos')
      + sl('income', 'Renda desejada (mês)', 0, 60000, 500, U.money)
      + sl('otherIncome', 'Outras fontes de renda (mês)', 0, 30000, 250, U.money)
      + sl('monthly', 'Investimento mensal', 0, 20000, 100, U.money)
      + sl('realRate', 'Rentabilidade real (a.a.)', 0, 10, 0.5, (v) => String(v).replace('.', ',') + '%');
  }

  PAGES.futuro = {
    render(view, params, fresh) {
      const r = st.draft || { ...S.state.retirement };
      const sim = S.retirementSim(r);
      const dirty = st.draft && JSON.stringify(st.draft) !== JSON.stringify(S.state.retirement);
      const projects = S.state.projects;

      view.innerHTML = `
        <div class="grid grid-main-side" style="align-items:start">
          <div class="card">
            <div class="row-between" style="margin-bottom:12px;flex-wrap:wrap">
              <h3 style="margin:0;font-size:16px">Independência financeira</h3>
              <div class="seg">${[['2', '2 anos'], ['5', '5 anos'], ['10', '10 anos'], ['max', 'Máximo']].map(([k, l]) => `<button class="${st.range === k ? 'active' : ''}" data-range="${k}">${l}</button>`).join('')}</div>
            </div>
            <div data-chart>${chart(sim)}</div>
          </div>
          <div class="stack">
            <div class="callout" data-callout>${calloutHTML(sim)}</div>
            <div class="card" style="padding:8px 20px 16px">
              ${sliders(r)}
              <div class="row-between" style="margin-top:10px">
                <small class="muted">Idade atual: ${r.currentAge} · expectativa: ${r.lifeExpectancy}</small>
                <div class="row">
                  <button class="btn btn-ghost btn-sm" data-act="undo" ${dirty ? '' : 'hidden'}>Desfazer</button>
                  <button class="btn btn-primary btn-sm" data-act="save-ret" ${dirty ? '' : 'disabled'}>Salvar meta</button>
                </div>
              </div>
            </div>
          </div>
        </div>

        <div class="section-title">
          <h2>Projetos</h2>
          <span class="muted" style="font-size:13px">Visualizar:</span>
          <div class="seg">${[['prioridade', 'Prioridade'], ['tabela', 'Tabela'], ['resumo', 'Resumo']].map(([k, l]) => `<button class="${st.view === k ? 'active' : ''}" data-view="${k}">${l}</button>`).join('')}</div>
          <button class="btn btn-primary btn-sm" data-act="new-project">${icon('plus')} Novo projeto</button>
        </div>
        ${projects.length ? projectsView(projects) : `<div class="card">${UI.emptyState('star', 'Nenhum projeto cadastrado ainda.')}</div>`}`;

      bind(view);
      if (fresh && params && params.new) projectForm(null);
    }
  };

  function calloutHTML(sim) {
    return `<span class="bubble" style="--c:#1f6150">${icon('umbrella')}</span>
      <p>${sim.requiredPMT > 0
        ? `Vocês precisam investir <b>${U.money(sim.requiredPMT)}/mês</b> para chegar à aposentadoria ideal com <b>${U.money(sim.needed)}</b> acumulados.`
        : `O patrimônio atual já é suficiente para a aposentadoria ideal de <b>${U.money(sim.needed)}</b>. 🎉`}
        ${sim.params.monthly > 0 ? `<br><small class="muted">Com ${U.money(sim.params.monthly)}/mês, vocês chegarão aos ${sim.params.retireAge} com ${U.money(sim.projectedAtRetire)} (${U.pct(sim.projectedAtRetire / (sim.needed || 1))} do ideal).</small>` : ''}</p>`;
  }

  function projectCard(p) {
    const c = S.cat(p.categoryId);
    const pct = p.target ? p.allocated / p.target : 0;
    return `
      <div class="project ${p.active ? '' : 'inactive'}" data-pid="${p.id}">
        <div class="row-between">${UI.catBubble(p.categoryId)}<label class="switch" title="${p.active ? 'Ativo' : 'Inativo'}"><input type="checkbox" data-toggle ${p.active ? 'checked' : ''}><span></span></label></div>
        <span class="date">${U.dateLong(p.date)}${monthsLabel(p.date)}</span>
        <button class="title" data-edit-project>${U.esc(p.name)}</button>
        ${UI.progress(p.allocated, p.target, { color: 'var(--pos)' })}
        <div class="foot"><span>Alocado: ${U.money(p.allocated)} ${p.target ? `(${U.pct(Math.min(pct, 9.99), 0)})` : ''}</span><span>${U.money(p.target)}</span></div>
      </div>`;
  }

  function monthsLabel(date) {
    const m = S.monthsUntil(date);
    if (m < 0) return ' · concluído';
    if (m === 0) return ' · este mês';
    return ` · em ${m} ${m === 1 ? 'mês' : 'meses'}`;
  }

  function projectsView(projects) {
    if (st.view === 'prioridade') {
      return `<div class="kanban">${PRI.map((pr) => {
        const list = projects.filter((p) => p.priority === pr.id).sort((a, b) => a.date.localeCompare(b.date));
        const total = U.sum(list.filter((p) => p.active), (p) => p.target);
        return `<div class="kanban-col">
          <div class="kanban-head"><b>${pr.label}</b><span class="v num">${UI.amt(total)}</span> <small class="muted">· ${list.filter((p) => p.active).length} ativo(s)</small></div>
          ${list.map(projectCard).join('') || '<p class="muted" style="text-align:center;font-size:13px">Sem projetos</p>'}
        </div>`;
      }).join('')}</div>`;
    }
    if (st.view === 'tabela') {
      return `<div class="card flush"><div class="table-wrap"><table class="tbl">
        <thead><tr><th></th><th>Projeto</th><th>Prioridade</th><th>Data</th><th class="r">Meta</th><th class="r">Alocado</th><th class="r">Falta / mês</th><th>Ativo</th></tr></thead>
        <tbody>${projects.slice().sort((a, b) => a.date.localeCompare(b.date)).map((p) => {
          const m = Math.max(1, S.monthsUntil(p.date)); const rest = Math.max(0, p.target - p.allocated);
          return `<tr data-pid="${p.id}"><td style="width:50px">${UI.catBubble(p.categoryId, 'sm')}</td><td><button class="link-btn" style="color:var(--ink);text-decoration:none;font-weight:500" data-edit-project>${U.esc(p.name)}</button></td>
            <td>${PRI.find((x) => x.id === p.priority).label}</td><td class="num">${U.dateBR(p.date)}</td><td class="r num">${U.money(p.target)}</td><td class="r num">${U.money(p.allocated)}</td>
            <td class="r num">${rest && S.monthsUntil(p.date) >= 0 ? U.money(rest / m) : '—'}</td>
            <td><label class="switch"><input type="checkbox" data-toggle ${p.active ? 'checked' : ''}><span></span></label></td></tr>`;
        }).join('')}</tbody></table></div></div>`;
    }
    // Resumo por horizonte
    const hz = [
      { id: 'curto', label: 'Curto prazo', sub: 'até 2 anos', test: (m) => m <= 24 },
      { id: 'medio', label: 'Médio prazo', sub: '3 a 4 anos', test: (m) => m > 24 && m <= 48 },
      { id: 'longo', label: 'Longo prazo', sub: '5 anos ou mais', test: (m) => m > 48 }
    ];
    const act = projects.filter((p) => p.active && S.monthsUntil(p.date) >= 0);
    return `<div class="grid grid-3">${hz.map((h) => {
      const list = act.filter((p) => h.test(S.monthsUntil(p.date)));
      const target = U.sum(list, (p) => p.target), alloc = U.sum(list, (p) => p.allocated);
      const monthly = U.sum(list, (p) => Math.max(0, p.target - p.allocated) / Math.max(1, S.monthsUntil(p.date)));
      return `<div class="card stat-card"><h3>${h.label} <small class="muted" style="font-weight:400">(${h.sub})</small></h3>
        <p>${list.length} projeto(s) ativo(s)</p>
        <span class="big">${UI.amt(target)}</span>
        <div style="margin:12px 0 8px">${UI.progress(alloc, target, { color: 'var(--pos)' })}</div>
        <div class="acc-line"><span class="muted">Alocado</span><b class="num">${U.money(alloc)}</b></div>
        <div class="acc-line"><span class="muted">Guardar por mês</span><b class="num">${U.money(monthly)}</b></div></div>`;
    }).join('')}</div>`;
  }

  function bind(view) {
    const redrawSim = () => {
      const sim = S.retirementSim(st.draft);
      view.querySelector('[data-chart]').innerHTML = chart(sim);
      view.querySelector('[data-callout]').innerHTML = calloutHTML(sim);
      const dirty = JSON.stringify(st.draft) !== JSON.stringify(S.state.retirement);
      view.querySelector('[data-act="save-ret"]').disabled = !dirty;
      view.querySelector('[data-act="undo"]').hidden = !dirty;
    };
    view.querySelectorAll('[data-sl]').forEach((inp) => inp.addEventListener('input', () => {
      st.draft = st.draft || { ...S.state.retirement };
      const k = inp.dataset.sl; st.draft[k] = Number(inp.value);
      const fmt = { retireAge: (v) => v + ' anos', realRate: (v) => String(v).replace('.', ',') + '%' }[k] || U.money;
      view.querySelector(`[data-out="${k}"]`).textContent = fmt(st.draft[k]);
      redrawSim();
    }));

    view.onchange = (e) => {
      if (e.target.matches('[data-toggle]')) {
        const p = S.state.projects.find((x) => x.id === e.target.closest('[data-pid]').dataset.pid);
        p.active = e.target.checked; S.save();
      }
    };

    view.onclick = (e) => {
      const rg = e.target.closest('[data-range]'); if (rg) { st.range = rg.dataset.range; return PAGES.futuro.render(view); }
      const vw = e.target.closest('[data-view]'); if (vw) { st.view = vw.dataset.view; return PAGES.futuro.render(view); }
      const ep = e.target.closest('[data-edit-project]'); if (ep) return projectForm(S.state.projects.find((x) => x.id === ep.closest('[data-pid]').dataset.pid));
      const b = e.target.closest('[data-act]'); if (!b) return;
      if (b.dataset.act === 'save-ret') { Object.assign(S.state.retirement, st.draft); st.draft = null; S.save(); UI.toast('Meta de aposentadoria salva'); }
      if (b.dataset.act === 'undo') { st.draft = null; PAGES.futuro.render(view); }
      if (b.dataset.act === 'new-project') projectForm(null);
    };
  }

  function projectForm(p) {
    const isNew = !p;
    const d = p || { name: '', categoryId: 'proj_outros', date: U.ymShift(U.ym(S.TODAY), 12) + '-01', priority: 'essencial', target: 0, allocated: 0, active: true };
    const modal = UI.formModal({
      title: isNew ? 'Novo projeto' : 'Editar projeto',
      fields: [
        { name: 'name', label: 'Nome do projeto', value: d.name, required: true, placeholder: 'Ex.: Troca do carro' },
        { name: 'categoryId', label: 'Tipo', type: 'select', value: d.categoryId, half: true, options: S.state.categories.filter((c) => c.group === 'projetos').map((c) => ({ value: c.id, label: c.name })) },
        { name: 'priority', label: 'Prioridade', type: 'select', value: d.priority, half: true, options: PRI.map((x) => ({ value: x.id, label: x.label })) },
        { name: 'date', label: 'Data prevista', type: 'date', value: d.date, required: true, half: true },
        { name: 'active', label: 'Projeto ativo', type: 'checkbox', value: d.active, half: true },
        { name: 'target', label: 'Valor necessário', type: 'money', value: d.target, half: true },
        { name: 'allocated', label: 'Já alocado', type: 'money', value: d.allocated, half: true }
      ],
      extraFooter: isNew ? '' : `<button class="btn btn-ghost" data-del-project style="color:var(--neg)" type="button">${icon('trash')} Excluir</button>`,
      onSubmit(v) {
        if (isNew) S.state.projects.push({ id: U.uid(), ...v }); else Object.assign(p, v);
        S.save(); UI.toast(isNew ? 'Projeto criado' : 'Projeto atualizado');
      }
    });
    if (!isNew) {
      modal.el.querySelector('[data-del-project]').addEventListener('click', async () => {
        if (await UI.confirmDialog(`Excluir o projeto <b>${U.esc(p.name)}</b>?`)) {
          S.state.projects = S.state.projects.filter((x) => x !== p);
          modal.close();
          S.save(); UI.toast('Projeto excluído');
        }
      });
    }
  }
})();
