/* Proteção: necessidade de cobertura e apólices */
window.PAGES = window.PAGES || {};
(function () {
  let tab = 'familia';
  const TYPES = ['Vida', 'Saúde', 'Auto', 'Residencial', 'Viagem', 'Outro'];

  const cov = (person) => {
    const c = S.state.protection.coverage[person] || (S.state.protection.coverage[person] = {});
    return Object.assign({ education: 0, lifestyleMonthly: 0, lifestyleYears: 0, succession: 0 }, c);
  };
  const need = (c) => ({ education: c.education, lifestyle: c.lifestyleMonthly * 12 * c.lifestyleYears, succession: c.succession });
  const lifeCover = (person) => U.sum(S.state.protection.policies.filter((p) => p.type === 'Vida' && (!person || p.person === person)), (p) => p.coverage);

  PAGES.protecao = {
    render(view) {
      const members = S.state.profile.members;
      if (tab !== 'familia' && !members.includes(tab)) tab = 'familia';
      const people = tab === 'familia' ? members : [tab];
      const n = people.reduce((acc, p) => { const x = need(cov(p)); acc.education += x.education; acc.lifestyle += x.lifestyle; acc.succession += x.succession; return acc; }, { education: 0, lifestyle: 0, succession: 0 });
      const totalNeed = n.education + n.lifestyle + n.succession;
      const current = tab === 'familia' ? lifeCover() : lifeCover(tab);
      const gap = Math.max(0, totalNeed - current);
      const policies = S.state.protection.policies.filter((p) => tab === 'familia' || p.person === tab);

      const block = (iconName, color, title, value, key, desc) => `
        <div>
          <span class="bubble" style="--c:${color}">${icon(iconName)}</span>
          <h4>${title}</h4>
          <small class="muted">${desc}</small>
          <div class="num" style="font-size:18px;font-weight:600">${U.money(value)}</div>
          ${tab !== 'familia' ? `<button class="link-btn muted" style="align-self:flex-start" data-config="${key}">Configurar cobertura</button>` : ''}
        </div>`;

      view.innerHTML = `
        <div class="seg" style="margin-bottom:18px">
          <button class="${tab === 'familia' ? 'active' : ''}" data-tab="familia">Família</button>
          ${members.map((m) => `<button class="${tab === m ? 'active' : ''}" data-tab="${U.esc(m)}">${U.esc(m)}</button>`).join('')}
        </div>
        <div class="grid grid-main-side" style="align-items:start">
          <div class="stack">
            <div class="card">
              <span class="bubble" style="--c:#6a4cc0">${icon('shield')}</span>
              <h3 style="margin:10px 0 12px;font-size:16px">Proteção de vida ${tab === 'familia' ? 'total' : '· ' + U.esc(tab)}</h3>
              <small class="muted">Cobertura necessária</small>
              <div class="num" style="font-size:24px;font-weight:600;margin-bottom:14px">${U.money(totalNeed)}</div>
              <div class="row-between" style="font-size:13px"><span class="muted">Cobertura atual</span><span class="muted">Descoberto</span></div>
              <div class="row-between" style="margin-bottom:8px"><b style="color:#6a4cc0" class="num">${U.money(current)} (${U.pct(totalNeed ? Math.min(1, current / totalNeed) : 0, 0)})</b><b class="num ${gap ? 'neg' : 'pos'}">${U.money(gap)}</b></div>
              ${UI.progress(current, totalNeed, { color: '#6a4cc0' })}
              ${tab === 'familia' ? `<p class="muted" style="margin:14px 0 0;font-size:13px">Selecione um titular acima para configurar a necessidade de cobertura de cada pessoa.</p>` : ''}
            </div>
            <div class="card">
              <div class="cover-grid">
                ${block('grad', '#2a9d8f', 'Educação e dependentes', n.education, 'education', 'Custo para formar os dependentes')}
                ${block('money', '#3aa76d', 'Padrão de vida', n.lifestyle, 'lifestyle', 'Renda mensal × anos de reposição')}
                ${block('landmark', '#d06a2a', 'Sucessão patrimonial', n.succession, 'succession', 'ITCMD, inventário, honorários')}
              </div>
            </div>
          </div>
          <div class="card">
            <div class="card-head"><h3>Apólices</h3>${policies.length ? `<button class="btn btn-outline btn-sm" data-act="add">${icon('plus')} Adicionar</button>` : ''}</div>
            ${policies.length ? policies.map((p) => `
              <div class="list-row" data-pol="${p.id}">
                <span class="bubble sm" style="--c:#6a4cc0">${icon(p.type === 'Vida' ? 'heart' : p.type === 'Auto' ? 'car' : p.type === 'Residencial' ? 'house' : 'shield')}</span>
                <div class="grow"><b style="font-weight:500">${U.esc(p.insurer)} · ${U.esc(p.type)}</b><small>${U.esc(p.person)} · ${U.money(p.premium)}/mês${p.renewal ? ' · renova ' + U.dateBR(p.renewal) : ''}</small></div>
                <b class="num">${U.money(p.coverage)}</b>
                <button class="icon-btn" data-act="edit" aria-label="Editar">${icon('edit')}</button>
              </div>`).join('') + `<div class="row-between" style="padding-top:12px"><span class="muted">Prêmios mensais</span><b class="num">${U.money(U.sum(policies, (p) => p.premium))}</b></div>`
              : UI.emptyState('folder', 'Vocês ainda não têm apólices cadastradas.', `<button class="btn btn-primary" data-act="add">Adicionar</button>`)}
          </div>
        </div>`;

      view.onclick = (e) => {
        const t = e.target.closest('[data-tab]'); if (t) { tab = t.dataset.tab; return PAGES.protecao.render(view); }
        const cfg = e.target.closest('[data-config]'); if (cfg) return configure(tab, cfg.dataset.config);
        const b = e.target.closest('[data-act]'); if (!b) return;
        if (b.dataset.act === 'add') policyForm(null);
        if (b.dataset.act === 'edit') policyForm(S.state.protection.policies.find((p) => p.id === b.closest('[data-pol]').dataset.pol));
      };
    }
  };

  function configure(person, key) {
    const c = cov(person);
    const save = (v) => { S.state.protection.coverage[person] = Object.assign(cov(person), v); S.save(); UI.toast('Cobertura configurada'); };
    if (key === 'education') UI.formModal({ title: 'Educação e dependentes · ' + person, size: 'sm', fields: [{ name: 'education', label: 'Valor para custear a educação dos dependentes', type: 'money', value: c.education, hint: 'Ex.: mensalidade × meses restantes até a formatura' }], onSubmit: save });
    if (key === 'lifestyle') UI.formModal({
      title: 'Padrão de vida · ' + person, size: 'sm',
      fields: [
        { name: 'lifestyleMonthly', label: 'Renda mensal a repor', type: 'money', value: c.lifestyleMonthly, half: true },
        { name: 'lifestyleYears', label: 'Por quantos anos', type: 'number', value: c.lifestyleYears, half: true, min: 0, max: 40 }
      ], onSubmit: save
    });
    if (key === 'succession') {
      const sug = S.assetsTotal() * 0.15 / Math.max(1, S.state.profile.members.length);
      UI.formModal({ title: 'Sucessão patrimonial · ' + person, size: 'sm', fields: [{ name: 'succession', label: 'Custos de sucessão', type: 'money', value: c.succession || Math.round(sug), hint: 'Sugestão: ~15% da parte do patrimônio (' + U.money(sug) + ')' }], onSubmit: save });
    }
  }

  function policyForm(p) {
    const isNew = !p;
    const d = p || { insurer: '', type: 'Vida', person: S.state.profile.members[0], coverage: 0, premium: 0, renewal: '' };
    const m = UI.formModal({
      title: isNew ? 'Nova apólice' : 'Editar apólice',
      fields: [
        { name: 'insurer', label: 'Seguradora', value: d.insurer, required: true, half: true },
        { name: 'type', label: 'Tipo', type: 'select', value: d.type, half: true, options: TYPES.map((x) => ({ value: x, label: x })) },
        { name: 'person', label: 'Segurado', type: 'select', value: d.person, half: true, options: S.state.profile.members.map((x) => ({ value: x, label: x })) },
        { name: 'renewal', label: 'Renovação', type: 'date', value: d.renewal, half: true },
        { name: 'coverage', label: 'Capital segurado', type: 'money', value: d.coverage, half: true },
        { name: 'premium', label: 'Prêmio mensal', type: 'money', value: d.premium, half: true }
      ],
      extraFooter: isNew ? '' : `<button class="btn btn-ghost" data-del type="button" style="color:var(--neg)">${icon('trash')} Excluir</button>`,
      onSubmit(v) { if (isNew) S.state.protection.policies.push({ id: U.uid(), ...v }); else Object.assign(p, v); S.save(); UI.toast('Apólice salva'); }
    });
    if (!isNew) m.el.querySelector('[data-del]').addEventListener('click', async () => {
      if (await UI.confirmDialog('Excluir esta apólice?')) { S.state.protection.policies = S.state.protection.policies.filter((x) => x !== p); m.close(); S.save(); }
    });
  }
})();
