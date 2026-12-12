/* Roteador, navegação e menu do usuário */
(function () {
  const NAV = [
    { key: 'home', label: 'Início', icon: 'home', title: () => saudacao() },
    { key: 'lancamentos', label: 'Lançamentos', icon: 'arrows', title: 'Lançamentos' },
    { key: 'plano', label: 'Plano', icon: 'target', title: 'Plano de gastos' },
    { key: 'futuro', label: 'Futuro', icon: 'umbrella', title: 'Futuro' },
    { key: 'patrimonio', label: 'Patrimônio', icon: 'bank', title: 'Patrimônio' },
    { key: 'investimentos', label: 'Investimentos', icon: 'bars', title: 'Investimentos' },
    { key: 'protecao', label: 'Proteção', icon: 'shield', title: 'Proteção' },
    { key: 'contas', label: 'Contas e cartões', icon: 'wallet', title: 'Contas e cartões' }
  ];
  const EXTRA = [{ key: 'categorias', label: 'Categorias', icon: 'tags', title: 'Categorias' }];

  function saudacao() {
    const h = new Date().getHours();
    const s = h < 12 ? 'Bom dia' : h < 18 ? 'Boa tarde' : 'Boa noite';
    return s + ', ' + S.state.profile.household + '!';
  }

  function parseHash() {
    const raw = location.hash.replace(/^#\/?/, '') || 'home';
    const [key, qs] = raw.split('?');
    return { key, params: Object.fromEntries(new URLSearchParams(qs || '')) };
  }

  let current = null;
  /** fresh = true quando veio de navegação (hash), false quando é atualização de dados */
  function render(fresh) {
    fresh = fresh !== false;
    const { key, params } = parseHash();
    const all = NAV.concat(EXTRA);
    const route = all.find((r) => r.key === key) || NAV[0];
    const page = window.PAGES[route.key];
    const view = document.getElementById('view');
    if (current !== route.key) { window.scrollTo(0, 0); current = route.key; }
    document.getElementById('page-title').textContent = typeof route.title === 'function' ? route.title() : route.title;
    document.title = (route.key === 'home' ? 'Início' : route.label) + ' · Alicerce';
    UI.$$('.nav a, .nav-footer a').forEach((a) => a.classList.toggle('active', a.dataset.key === route.key));
    view.onclick = view.onchange = view.oninput = null;
    page.render(view, params, fresh);
    document.getElementById('sidebar').classList.remove('open');
  }

  function renderShell() {
    document.getElementById('nav').innerHTML = '<div class="nav-label">Menu</div>' + NAV.map((n) => `<a href="#/${n.key}" data-key="${n.key}">${icon(n.icon)}<span>${n.label}</span></a>`).join('');
    document.getElementById('nav-footer').innerHTML = `
      <div class="nav-label">Geral</div>
      ${EXTRA.map((n) => `<a href="#/${n.key}" data-key="${n.key}">${icon(n.icon)}<span>${n.label}</span></a>`).join('')}`;
    document.getElementById('menu-toggle').innerHTML = icon('menu');
    document.getElementById('user-avatar').textContent = S.state.profile.user.slice(0, 1).toUpperCase();
    document.getElementById('user-name').textContent = S.state.profile.user;
    document.querySelector('.user-chip .chev').innerHTML = icon('chevD');
    updateBell();
  }

  function updateBell() {
    const n = S.monthTx(U.ym(S.TODAY)).filter((t) => !t.categoryId).length;
    document.getElementById('btn-notif').innerHTML = icon('bell') + (n ? '<span class="badge-dot"></span>' : '');
    document.getElementById('btn-notif').title = n ? n + ' lançamentos sem categoria' : 'Sem alertas';
  }

  /* Menu do usuário */
  function setupUserMenu() {
    const dd = document.getElementById('user-dropdown');
    const chip = document.getElementById('user-chip');
    chip.addEventListener('click', (e) => {
      e.stopPropagation();
      dd.hidden = !dd.hidden;
      if (!dd.hidden) {
        dd.innerHTML = `
          <div class="dd-head"><b>${U.esc(S.state.profile.household)}</b><small>Família · ${S.state.profile.members.length} membros</small></div>
          <hr>
          <button data-act="perfil">${icon('user')} Perfil da família</button>
          <button data-act="export">${icon('download')} Exportar backup (JSON)</button>
          <button data-act="import">${icon('upload')} Importar backup</button>
          <hr>
          <button data-act="reset" class="danger">${icon('reset')} Restaurar dados de exemplo</button>`;
      }
    });
    document.addEventListener('click', () => { dd.hidden = true; });
    dd.addEventListener('click', async (e) => {
      const b = e.target.closest('[data-act]'); if (!b) return;
      dd.hidden = true;
      const act = b.dataset.act;
      if (act === 'export') {
        const blob = new Blob([S.exportJSON()], { type: 'application/json' });
        const a = document.createElement('a');
        a.href = URL.createObjectURL(blob); a.download = 'alicerce-backup-' + S.TODAY + '.json'; a.click();
        URL.revokeObjectURL(a.href);
      } else if (act === 'import') {
        const inp = document.createElement('input'); inp.type = 'file'; inp.accept = 'application/json';
        inp.onchange = async () => {
          try { S.importJSON(await inp.files[0].text()); renderShell(); UI.toast('Backup importado'); }
          catch (err) { UI.toast('Não foi possível importar: ' + err.message, 'err'); }
        };
        inp.click();
      } else if (act === 'reset') {
        if (await UI.confirmDialog('Isso apaga tudo o que foi alterado e volta aos dados de exemplo. Continuar?', { okText: 'Restaurar' })) {
          S.reset(); renderShell(); UI.toast('Dados de exemplo restaurados');
        }
      } else if (act === 'perfil') {
        const p = S.state.profile;
        UI.formModal({
          title: 'Perfil da família',
          fields: [
            { name: 'household', label: 'Como chamar a família (saudação)', value: p.household, required: true },
            { name: 'user', label: 'Seu nome', value: p.user, required: true, half: true },
            { name: 'age', label: 'Sua idade', type: 'number', value: p.age, half: true, min: 18, max: 90 },
            { name: 'members', label: 'Titulares (separados por vírgula)', value: p.members.join(', '), hint: 'Usados em contas, cartões e proteção' },
            { name: 'dependents', label: 'Dependentes (separados por vírgula)', value: (p.dependents || []).join(', ') }
          ],
          onSubmit(v) {
            const split = (s) => s.split(',').map((x) => x.trim()).filter(Boolean);
            Object.assign(p, { household: v.household, user: v.user, age: v.age, members: split(v.members), dependents: split(v.dependents) });
            S.state.retirement.currentAge = v.age;
            p.members.forEach((m) => { S.state.protection.coverage[m] = S.state.protection.coverage[m] || { education: 0, lifestyleYears: 0, succession: 0 }; });
            S.save(); renderShell(); UI.toast('Perfil atualizado');
          }
        });
      }
    });
  }

  document.getElementById('menu-toggle').addEventListener('click', () => document.getElementById('sidebar').classList.toggle('open'));
  document.getElementById('btn-notif').addEventListener('click', () => { location.hash = '#/lancamentos?semcat=1'; });

  window.addEventListener('hashchange', () => render(true));
  S.onChange(() => { updateBell(); render(false); });
  renderShell();
  setupUserMenu();
  render();
})();
