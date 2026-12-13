/* Roteador, navegação e menu do usuário */
(function () {
  const NAV = [
    { key: 'home', label: 'Início', icon: 'home', title: () => saudacao(), sub: 'Um retrato da saúde financeira da família hoje' },
    { key: 'lancamentos', label: 'Lançamentos', icon: 'arrows', title: 'Lançamentos', sub: 'Entradas e saídas do mês, por categoria' },
    { key: 'plano', label: 'Plano', icon: 'target', title: 'Plano de gastos', sub: 'Quanto entra, quanto sai e as metas de cada categoria' },
    { key: 'futuro', label: 'Futuro', icon: 'umbrella', title: 'Futuro', sub: 'Aposentadoria e projetos de vida' },
    { key: 'patrimonio', label: 'Patrimônio', icon: 'bank', title: 'Patrimônio', sub: 'Tudo o que a família tem e deve' },
    { key: 'investimentos', label: 'Investimentos', icon: 'bars', title: 'Investimentos', sub: 'Objetivos e carteira de ativos' },
    { key: 'protecao', label: 'Proteção', icon: 'shield', title: 'Proteção', sub: 'Seguros e cobertura para quem depende de vocês' },
    { key: 'contas', label: 'Contas e cartões', icon: 'wallet', title: 'Contas e cartões', sub: 'Saldos, limites, faturas e transferências' },
    { key: 'agenda', label: 'Agenda', icon: 'calendar', title: 'Agenda', sub: 'Vencimentos, recorrências e o que já passou no mês' },
    { key: 'relatorios', label: 'Relatórios', icon: 'chartLine', title: 'Relatórios', sub: 'Fluxo de caixa, tendências por categoria e evolução' }
  ];
  const EXTRA = [{ key: 'categorias', label: 'Categorias', icon: 'tags', title: 'Categorias', sub: 'Como os lançamentos são organizados' }];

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
    document.getElementById('page-sub').textContent = route.sub || '';
    document.title = (route.key === 'home' ? 'Início' : route.label) + ' · Alicerce';
    UI.$$('.nav a, .nav-footer a').forEach((a) => a.classList.toggle('active', a.dataset.key === route.key));
    const inTabbar = TABS.includes(route.key);
    UI.$$('.tabbar [data-key]').forEach((a) => a.classList.toggle('active', a.dataset.key === route.key || (a.dataset.key === 'more' && !inTabbar)));
    view.onclick = view.onchange = view.oninput = null;
    page.render(view, params, fresh);
    // Parâmetros são de uso único (filtro inicial ou ação): limpa para não repetir ao recarregar
    if (fresh && Object.keys(params).length) history.replaceState(null, '', '#/' + route.key);
    setDrawer(false);
  }

  /* Gaveta do menu (mobile) */
  const TABS = ['home', 'lancamentos', 'plano'];
  function setDrawer(open) {
    document.getElementById('sidebar').classList.toggle('open', open);
    document.getElementById('scrim').hidden = !open;
    document.body.classList.toggle('drawer-open', open);
  }

  function renderTabbar() {
    const tab = (key) => { const n = NAV.find((x) => x.key === key); return `<a href="#/${key}" data-key="${key}">${icon(n.icon)}<span>${n.key === 'lancamentos' ? 'Lançam.' : n.label}</span></a>`; };
    document.getElementById('tabbar').innerHTML =
      tab('home') + tab('lancamentos') +
      `<button class="tab-fab" data-act="new" aria-label="Novo lançamento">${icon('plus')}</button>` +
      tab('plano') +
      `<button data-key="more" data-act="more" aria-label="Mais telas">${icon('menu')}<span>Mais</span></button>`;
  }

  function renderShell() {
    const link = (n) => `<a href="#/${n.key}" data-key="${n.key}" title="${n.label}">${icon(n.icon)}<span>${n.label}</span></a>`;
    document.getElementById('nav').innerHTML = '<div class="nav-label">Menu</div>' + NAV.map(link).join('');
    document.getElementById('nav-footer').innerHTML = '<div class="nav-label">Geral</div>' + EXTRA.map(link).join('');
    renderTabbar();
    document.getElementById('menu-toggle').innerHTML = icon('menu');
    document.getElementById('btn-search').innerHTML = icon('search') + '<span>Buscar</span><kbd>Ctrl K</kbd>';
    document.getElementById('user-avatar').textContent = S.state.profile.user.slice(0, 1).toUpperCase();
    document.getElementById('user-name').textContent = S.state.profile.user;
    document.querySelector('.user-chip .chev').innerHTML = icon('chevD');
    updateBell();
  }

  function updateBell() {
    const n = S.alerts().filter((a) => a.level !== 'info').length;
    document.getElementById('btn-notif').innerHTML = icon('bell') + (n ? `<span class="badge-count">${n > 9 ? '9+' : n}</span>` : '');
    document.getElementById('btn-notif').title = n ? n + ' alerta' + (n > 1 ? 's' : '') : 'Sem alertas';
  }

  /* Painel de alertas */
  function setupNotif() {
    const dd = document.getElementById('notif-dropdown');
    const color = { bad: 'var(--neg)', warn: 'var(--amber)', info: 'var(--blue)' };
    document.getElementById('btn-notif').addEventListener('click', (e) => {
      e.stopPropagation();
      document.getElementById('user-dropdown').hidden = true;
      dd.hidden = !dd.hidden;
      if (dd.hidden) return;
      const list = S.alerts();
      const next = S.upcoming(S.TODAY, 7).filter((x) => x.kind !== 'closing').length;
      dd.innerHTML = `
        <div class="dd-head row-between"><b>Alertas</b><small>${list.length ? list.length + ' item' + (list.length > 1 ? 's' : '') : ''}</small></div>
        <hr>
        ${list.length ? list.map((a) => `<a class="notif-item" href="${a.href}"><span class="bubble sm" style="--c:${color[a.level]}">${icon(a.icon)}</span><span>${U.esc(a.text)}</span>${icon('chevR')}</a>`).join('')
          : `<div class="empty-inline" style="text-align:center">${icon('check')}<br>Tudo em dia por aqui.</div>`}
        <hr>
        <a class="notif-foot" href="#/agenda">${icon('calendar')} Ver agenda${next ? ` · ${next} evento${next > 1 ? 's' : ''} nos próximos 7 dias` : ''}</a>`;
    });
    dd.addEventListener('click', (e) => { if (e.target.closest('a')) dd.hidden = true; else e.stopPropagation(); });
    document.addEventListener('click', () => { dd.hidden = true; });
  }

  /* Busca global (Ctrl+K) */
  function openSearch() {
    if (document.querySelector('.modal-palette')) return;
    const all = NAV.concat(EXTRA);
    const actions = [
      { label: 'Novo lançamento', icon: 'plus', run: () => goAndRun('lancamentos', 'new=1') },
      { label: 'Nova transferência entre contas', icon: 'swap', run: () => goAndRun('contas', 'transfer=1') },
      { label: 'Importar extrato CSV', icon: 'upload', run: () => goAndRun('lancamentos', 'import=1') },
      { label: 'Novo projeto', icon: 'star', run: () => goAndRun('futuro', 'new=1') },
      { label: 'Novo ativo na carteira', icon: 'bars', run: () => goAndRun('investimentos', 'new=1') },
      { label: 'Exportar backup (JSON)', icon: 'download', run: exportBackup },
      { label: 'Atalhos de teclado', icon: 'keyboard', run: shortcutsHelp }
    ];
    let sel = 0, results = [];
    const build = (q) => {
      q = q.trim().toLowerCase();
      const has = (s) => (s || '').toLowerCase().includes(q);
      const r = [];
      all.filter((n) => !q || has(n.label) || has(n.sub)).forEach((n) => r.push({ sec: 'Telas', icon: n.icon, label: n.label, sub: n.sub, run: () => { location.hash = '#/' + n.key; } }));
      actions.filter((a) => !q || has(a.label)).forEach((a) => r.push({ sec: 'Ações', icon: a.icon, label: a.label, run: a.run }));
      if (q) {
        S.state.categories.filter((c) => has(c.name) || has(c.desc)).slice(0, 6).forEach((c) => r.push({ sec: 'Categorias', html: UI.catBubble(c.id, 'sm'), label: c.name, sub: 'Ver lançamentos de ' + S.group(c.group).name, run: () => { location.hash = '#/lancamentos?cat=' + c.id; } }));
        S.state.accounts.filter((a) => has(a.bank) || has(a.owner)).forEach((a) => r.push({ sec: 'Contas e cartões', html: UI.bankBadge(a.color, a.initials, 'sm'), label: a.bank + ' – ' + a.owner, sub: 'Saldo ' + U.money(a.checking), run: () => { location.hash = '#/lancamentos?pay=' + a.id; } }));
        S.state.cards.filter((c) => has(c.name) || c.last4.includes(q)).forEach((c) => r.push({ sec: 'Contas e cartões', html: `<span class="card-chip" style="background:${c.color}"></span>`, label: c.name + ' •••• ' + c.last4, sub: 'Fatura aberta ' + U.money(S.cardUsed(c.id)), run: () => { location.hash = '#/contas?fatura=' + c.id; } }));
        S.state.transactions.filter((t) => has(t.merchant) || has(t.description) || has(t.tag) || U.money(Math.abs(t.amount)).includes(q))
          .sort((a, b) => b.date.localeCompare(a.date)).slice(0, 8)
          .forEach((t) => r.push({ sec: 'Lançamentos', html: UI.catBubble(t.categoryId, 'sm'), label: t.description || t.merchant, sub: U.dateBR(t.date) + ' · ' + (t.merchant || S.paymentLabel(t.payment).label), right: `<b class="num ${t.amount < 0 ? '' : 'pos'}">${U.signed(t.amount)}</b>`, run: () => { location.hash = '#/lancamentos?month=' + U.ym(t.date) + '&open=' + t.id; } }));
      }
      return r;
    };
    UI.openModal({
      title: 'Buscar', size: 'palette',
      body: `<label class="search-field">${icon('search')}<input type="search" placeholder="Telas, ações, categorias, contas ou lançamentos…" data-q autocomplete="off"><kbd>Esc</kbd></label><div class="palette-list" data-list></div>`,
      onMount(el, api) {
        const list = el.querySelector('[data-list]'), inp = el.querySelector('[data-q]');
        const draw = () => {
          results = build(inp.value); sel = Math.min(sel, Math.max(0, results.length - 1));
          let last = '';
          list.innerHTML = results.map((x, i) => {
            const head = x.sec !== last ? `<div class="palette-sec">${x.sec}</div>` : ''; last = x.sec;
            return head + `<button class="palette-item ${i === sel ? 'active' : ''}" data-i="${i}">${x.html || `<span class="bubble sm">${icon(x.icon)}</span>`}<span class="grow"><b>${U.esc(x.label)}</b>${x.sub ? `<small>${U.esc(x.sub)}</small>` : ''}</span>${x.right || ''}</button>`;
          }).join('') || '<p class="empty-inline">Nada encontrado.</p>';
          const a = list.querySelector('.active'); if (a) a.scrollIntoView({ block: 'nearest' });
        };
        const go = (i) => { const x = results[i]; if (!x) return; api.close(); setTimeout(x.run, 60); };
        inp.addEventListener('input', () => { sel = 0; draw(); });
        inp.addEventListener('keydown', (e) => {
          if (e.key === 'ArrowDown') { e.preventDefault(); sel = Math.min(results.length - 1, sel + 1); draw(); }
          if (e.key === 'ArrowUp') { e.preventDefault(); sel = Math.max(0, sel - 1); draw(); }
          if (e.key === 'Enter') { e.preventDefault(); go(sel); }
        });
        list.addEventListener('click', (e) => { const b = e.target.closest('[data-i]'); if (b) go(+b.dataset.i); });
        draw();
      }
    });
  }

  /** Navega para uma tela e dispara uma ação dela pela query string */
  function goAndRun(key, qs) {
    const target = '#/' + key + '?' + qs;
    if (location.hash === target) render(true); else location.hash = target;
  }

  function exportBackup() {
    const blob = new Blob([S.exportJSON()], { type: 'application/json' });
    const a = document.createElement('a');
    a.href = URL.createObjectURL(blob); a.download = 'alicerce-backup-' + S.TODAY + '.json'; a.click();
    URL.revokeObjectURL(a.href);
  }

  function shortcutsHelp() {
    const k = (keys, label) => `<div class="acc-line"><span>${label}</span><span>${keys.map((x) => `<kbd>${x}</kbd>`).join(' ')}</span></div>`;
    UI.openModal({
      title: 'Atalhos de teclado', size: 'sm',
      body: k(['Ctrl', 'K'], 'Buscar em tudo') + k(['/'], 'Buscar em tudo') + k(['N'], 'Novo lançamento') + k(['T'], 'Nova transferência') + k(['G', 'depois letra'], 'Ir para tela (I, L, P, F, A, R, C)') + k(['?'], 'Mostrar esta ajuda') + k(['Esc'], 'Fechar painel')
    });
  }

  function setupShortcuts() {
    let gPending = false;
    const GO = { i: 'home', l: 'lancamentos', p: 'plano', f: 'futuro', a: 'agenda', r: 'relatorios', c: 'contas', m: 'patrimonio', v: 'investimentos' };
    document.addEventListener('keydown', (e) => {
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') { e.preventDefault(); openSearch(); return; }
      const typing = /INPUT|TEXTAREA|SELECT/.test(e.target.tagName) || e.target.isContentEditable;
      if (typing || e.ctrlKey || e.metaKey || e.altKey || document.querySelector('.modal-backdrop')) return;
      const key = e.key.toLowerCase();
      if (gPending) { gPending = false; if (GO[key]) { location.hash = '#/' + GO[key]; e.preventDefault(); } return; }
      if (key === 'g') { gPending = true; setTimeout(() => { gPending = false; }, 1200); return; }
      if (e.key === '/') { e.preventDefault(); openSearch(); }
      else if (key === 'n') { e.preventDefault(); goAndRun('lancamentos', 'new=1'); }
      else if (key === 't') { e.preventDefault(); goAndRun('contas', 'transfer=1'); }
      else if (e.key === '?') { e.preventDefault(); shortcutsHelp(); }
    });
  }

  /* Menu do usuário */
  function setupUserMenu() {
    const dd = document.getElementById('user-dropdown');
    const chip = document.getElementById('user-chip');
    chip.addEventListener('click', (e) => {
      e.stopPropagation();
      document.getElementById('notif-dropdown').hidden = true;
      dd.hidden = !dd.hidden;
      if (!dd.hidden) {
        dd.innerHTML = `
          <div class="dd-head"><b>${U.esc(S.state.profile.household)}</b><small>Família · ${S.state.profile.members.length} membros</small></div>
          <hr>
          <button data-act="perfil">${icon('user')} Perfil da família</button>
          <button data-act="export">${icon('download')} Exportar backup (JSON)</button>
          <button data-act="import">${icon('upload')} Importar backup</button>
          <button data-act="csv">${icon('download')} Exportar lançamentos (CSV)</button>
          <hr>
          <button data-act="keys">${icon('keyboard')} Atalhos de teclado</button>
          <hr>
          <button data-act="reset" class="danger">${icon('reset')} Restaurar dados de exemplo</button>`;
      }
    });
    document.addEventListener('click', () => { dd.hidden = true; });
    dd.addEventListener('click', async (e) => {
      const b = e.target.closest('[data-act]'); if (!b) return;
      dd.hidden = true;
      const act = b.dataset.act;
      if (act === 'export') exportBackup();
      else if (act === 'keys') shortcutsHelp();
      else if (act === 'csv') {
        const rows = [['Data', 'Descrição', 'Estabelecimento', 'Categoria', 'Classificação', 'Meio de pagamento', 'Tag', 'Valor']];
        S.state.transactions.slice().sort((a, b) => a.date.localeCompare(b.date)).forEach((t) => {
          const c = S.cat(t.categoryId);
          rows.push([U.dateBR(t.date), t.description, t.merchant, c ? c.name : '', c ? S.group(c.group).name : '', S.paymentLabel(t.payment).label, t.tag, U.csvNum(t.amount)]);
        });
        U.downloadCSV('alicerce-lancamentos-' + S.TODAY + '.csv', rows);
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

  document.getElementById('menu-toggle').addEventListener('click', () => setDrawer(!document.getElementById('sidebar').classList.contains('open')));
  document.getElementById('scrim').addEventListener('click', () => setDrawer(false));
  document.getElementById('tabbar').addEventListener('click', (e) => {
    const b = e.target.closest('[data-act]'); if (!b) return;
    if (b.dataset.act === 'new') goAndRun('lancamentos', 'new=1');
    if (b.dataset.act === 'more') setDrawer(true);
  });
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape') setDrawer(false); });
  document.getElementById('btn-search').addEventListener('click', openSearch);

  window.addEventListener('hashchange', () => render(true));
  S.onChange(() => { updateBell(); render(false); });
  renderShell();
  setupUserMenu();
  setupNotif();
  setupShortcuts();
  render();
})();
