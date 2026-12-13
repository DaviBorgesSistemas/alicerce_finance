/* Estado da aplicação (localStorage) e cálculos derivados */
(function () {
  const KEY = 'alicerce.v1';
  const LEGACY_KEY = 'prumo.v1'; // nome anterior do projeto
  // Data de referência do protótipo: hoje
  const TODAY = U.today();

  // Migra dados salvos com o nome antigo (uma única vez)
  if (!localStorage.getItem(KEY) && localStorage.getItem(LEGACY_KEY)) {
    localStorage.setItem(KEY, localStorage.getItem(LEGACY_KEY));
    localStorage.removeItem(LEGACY_KEY);
  }

  let state;
  try { state = JSON.parse(localStorage.getItem(KEY)); } catch (e) { state = null; }
  if (!state || state.version !== 1) state = DATA.seed(TODAY);
  // Reskin: troca as cores padrão antigas das classificações pelas do tema atual (preserva cores personalizadas)
  state.groups.forEach((g) => {
    const def = DATA.GROUPS.find((x) => x.id === g.id);
    if (def && DATA.LEGACY_GROUP_COLORS.some((m) => m[g.id] === g.color)) g.color = def.color;
  });

  const listeners = new Set();

  const S = {
    TODAY,
    get state() { return state; },
    save() { localStorage.setItem(KEY, JSON.stringify(state)); listeners.forEach((fn) => fn()); },
    onChange(fn) { listeners.add(fn); return () => listeners.delete(fn); },
    reset() { state = DATA.seed(TODAY); S.save(); },
    exportJSON() { return JSON.stringify(state, null, 2); },
    importJSON(text) {
      const obj = JSON.parse(text);
      if (!obj || obj.version !== 1 || !Array.isArray(obj.transactions)) throw new Error('Arquivo inválido');
      state = obj; S.save();
    },

    /* ---------- Consultas ---------- */
    group: (id) => state.groups.find((g) => g.id === id),
    cat: (id) => state.categories.find((c) => c.id === id),
    catGroup: (catId) => { const c = S.cat(catId); return c ? S.group(c.group) : null; },
    account: (id) => state.accounts.find((a) => a.id === id),
    card: (id) => state.cards.find((c) => c.id === id),
    paymentLabel(id) {
      const a = S.account(id); if (a) return { label: a.bank + ' – ' + a.owner.toUpperCase(), color: a.color, initials: a.initials, kind: 'account' };
      const c = S.card(id); if (c) return { label: 'Cartão final ' + c.last4, color: c.color, initials: '', kind: 'card' };
      return { label: '—', color: '#bbb', initials: '?', kind: 'none' };
    },
    paymentOptions() {
      return [
        ...state.accounts.map((a) => ({ id: a.id, label: a.bank + ' – ' + a.owner })),
        ...state.cards.map((c) => ({ id: c.id, label: c.name + ' final ' + c.last4 }))
      ];
    },

    monthTx: (ym) => state.transactions.filter((t) => t.date.startsWith(ym)),

    /** Soma entradas/saídas do mês ignorando a classificação neutra */
    monthSummary(ym) {
      let inc = 0, out = 0;
      S.monthTx(ym).forEach((t) => {
        const g = S.catGroup(t.categoryId);
        if (g && g.kind === 'neutral') return;
        if (t.amount >= 0) inc += t.amount; else out += -t.amount;
      });
      return { inc, out, net: inc - out };
    },

    /** Gasto (positivo) por categoria em um mês */
    spentByCategory(ym) {
      const m = {};
      S.monthTx(ym).forEach((t) => {
        if (!t.categoryId) return;
        m[t.categoryId] = (m[t.categoryId] || 0) - t.amount;
      });
      return m;
    },

    availableBalance: () => U.sum(state.accounts, (a) => a.checking),
    totalInvestments: () => U.sum(state.investments, (i) => i.balance),
    investByAccount: (accId) => U.sum(state.investments.filter((i) => i.accountId === accId), (i) => i.balance),
    cardUsed(cardId) {
      const ym = U.ym(TODAY);
      return Math.max(0, -U.sum(state.transactions.filter((t) => t.payment === cardId && t.date.startsWith(ym)), (t) => t.amount));
    },

    /* ---------- Plano ---------- */
    planFor: (catId) => state.plan[catId] || { avg: 0, goal: 0 },
    planTotals() {
      let income = 0, expense = 0, incomeGoal = 0, expenseGoal = 0;
      const byGroup = {}, byGroupGoal = {};
      state.categories.forEach((c) => {
        const g = S.group(c.group); const p = state.plan[c.id];
        if (!p || !g) return;
        if (g.kind === 'income') { income += p.avg; incomeGoal += p.goal; }
        else if (g.kind === 'expense' || g.kind === 'invest') {
          expense += p.avg; expenseGoal += p.goal;
          byGroup[g.id] = (byGroup[g.id] || 0) + p.avg;
          byGroupGoal[g.id] = (byGroupGoal[g.id] || 0) + p.goal;
        }
      });
      return { income, expense, incomeGoal, expenseGoal, byGroup, byGroupGoal };
    },
    /** Custo mensal essencial (base da reserva de emergência) */
    essentialMonthly() {
      const t = S.planTotals();
      return (t.byGroup.obrig || 0) + (t.byGroup.financ || 0) + (t.byGroup.dividas || 0) + (t.byGroup.dizimo || 0);
    },
    emergencyTarget: () => S.essentialMonthly() * (state.emergencyMonths || 6),
    allocatedTo: (goal) => U.sum(state.investments.filter((i) => i.goal === goal), (i) => i.balance),

    /* ---------- Patrimônio ---------- */
    assetsTotal: () => S.totalInvestments() + S.availableBalance() + U.sum(state.assets, (a) => a.value),
    debtsTotal: (type) => U.sum(state.debts.filter((d) => !type || d.type === type), (d) => d.balance),

    /* ---------- Aposentadoria ---------- */
    retirementSim(overrides) {
      const r = Object.assign({}, state.retirement, overrides || {});
      const mr = Math.pow(1 + r.realRate / 100, 1 / 12) - 1;
      const nAcc = Math.max(0, (r.retireAge - r.currentAge) * 12);
      const nDraw = Math.max(1, (r.lifeExpectancy - r.retireAge) * 12);
      const withdraw = Math.max(0, r.income - r.otherIncome);
      const needed = mr > 0 ? withdraw * (1 - Math.pow(1 + mr, -nDraw)) / mr : withdraw * nDraw;
      const P0 = S.totalInvestments();
      const growth = Math.pow(1 + mr, nAcc);
      const requiredPMT = nAcc > 0 ? Math.max(0, (needed - P0 * growth) * mr / (growth - 1)) : 0;

      const points = [];
      let P = P0, principal = P0, ideal = P0;
      const endAge = Math.max(r.lifeExpectancy + 5, r.retireAge + 10);
      for (let m = 0; m <= (endAge - r.currentAge) * 12; m++) {
        if (m % 12 === 0) points.push({ age: r.currentAge + m / 12, projected: Math.max(0, P), principal: Math.max(0, principal), ideal: Math.max(0, ideal) });
        if (m < nAcc) {
          P = P * (1 + mr) + r.monthly; principal += r.monthly; ideal = ideal * (1 + mr) + requiredPMT;
        } else {
          P = P * (1 + mr) - withdraw; principal -= withdraw; ideal = ideal * (1 + mr) - withdraw;
        }
      }
      const atRetire = points.find((p) => p.age === r.retireAge) || points[points.length - 1];
      return { needed, requiredPMT, points, projectedAtRetire: atRetire.projected, params: r };
    },

    /* ---------- Saúde financeira ---------- */
    scores() {
      const lerp = (v, a, b) => U.clamp((v - a) / (b - a), 0, 1); // 0 em a, 1 em b
      const t = S.planTotals();
      const out = {};

      // 1. Organização financeira
      const spendRatio = t.income ? t.expense / t.income : 2;
      const debtShare = t.expense ? ((t.byGroup.financ || 0) + (t.byGroup.dividas || 0)) / t.expense : 0;
      const sSpend = 1 - lerp(spendRatio, 0.8, 1.4);
      const sDebt = 1 - lerp(debtShare, 0.1, 0.35);
      const orgMsgs = [];
      if (spendRatio > 1) orgMsgs.push({ level: 'bad', text: `Cuidado! Vocês estão gastando <b class="neg">${U.pct(spendRatio - 1, 2)}</b> a mais do que ganham. Revise o orçamento e as metas de gasto.`, action: 'Ajustar plano', href: '#/plano' });
      else orgMsgs.push({ level: 'good', text: `Muito bom! Seus gastos representam <b class="pos">${U.pct(spendRatio, 1)}</b> da renda.` });
      if (debtShare > 0.1) orgMsgs.push({ level: 'warn', text: `Atenção! Dívidas e financiamentos comprometem <b class="warn">${U.pct(debtShare, 2)}</b> das despesas.`, action: 'Ver patrimônio', href: '#/patrimonio' });
      const uncategorized = S.monthTx(U.ym(TODAY)).filter((x) => !x.categoryId).length;
      if (uncategorized) orgMsgs.push({ level: 'warn', text: `Existem <b class="warn">${uncategorized}</b> lançamentos sem categoria neste mês.`, action: 'Categorizar', href: '#/lancamentos?semcat=1' });
      out.org = { score: Math.round((sSpend * 0.7 + sDebt * 0.3) * 100), msgs: orgMsgs };

      // 2. Meu patrimônio
      const assets = S.assetsTotal();
      const debts = S.debtsTotal();
      const generating = assets ? (S.totalInvestments()) / assets : 0;
      const sNoDebt = assets ? 1 - lerp(debts / assets, 0, 0.5) : 0;
      const patMsgs = [];
      patMsgs.push(debts <= 0
        ? { level: 'good', text: 'Sensacional! Vocês não possuem saldo devedor registrado no patrimônio.' }
        : { level: 'warn', text: `O saldo devedor é de <b class="warn">${U.money(debts)}</b> (${U.pct(debts / (assets || 1))} dos ativos).`, action: 'Ver dívidas', href: '#/patrimonio' });
      patMsgs.push({ level: generating > 0.6 ? 'good' : 'warn', text: `<b class="${generating > 0.6 ? 'pos' : 'warn'}">${U.pct(generating, 2)}</b> dos ativos estão gerando renda.` });
      out.pat = { score: Math.round((sNoDebt * 0.5 + generating * 0.5) * 100), msgs: patMsgs };

      // 3. Liberdade financeira
      const sim = S.retirementSim();
      const freeRatio = sim.needed ? sim.projectedAtRetire / sim.needed : 0;
      const libMsgs = [];
      libMsgs.push({ level: freeRatio >= 1 ? 'good' : 'bad', text: `O patrimônio projetado representa <b class="${freeRatio >= 1 ? 'pos' : 'neg'}">${U.pct(Math.min(freeRatio, 9.99), 2)}</b> do necessário para a independência financeira.`, action: freeRatio >= 1 ? null : 'Ver futuro', href: '#/futuro' });
      if (sim.requiredPMT > 0) libMsgs.push({ level: 'warn', text: `Para chegar lá, invistam cerca de <b class="warn">${U.money(sim.requiredPMT)}/mês</b> até os ${sim.params.retireAge} anos.` });
      out.lib = { score: Math.round(U.clamp(freeRatio, 0, 1) * 100), msgs: libMsgs };

      // 4. Gestão de ativos
      const reserveTarget = S.emergencyTarget();
      const reserveRatio = reserveTarget ? S.allocatedTo('reserva') / reserveTarget : 1;
      const shortProjects = state.projects.filter((p) => p.active && monthsUntil(p.date) <= 24 && monthsUntil(p.date) >= 0);
      const shortNeed = U.sum(shortProjects, (p) => p.target);
      const shortRatio = shortNeed ? Math.min(1, U.sum(shortProjects, (p) => p.allocated) / shortNeed) : 1;
      const gesMsgs = [];
      gesMsgs.push({ level: reserveRatio >= 1 ? 'good' : 'bad', text: `Vocês possuem <b class="${reserveRatio >= 1 ? 'pos' : 'neg'}">${U.pct(Math.min(reserveRatio, 9.99), 2)}</b> da meta de reserva de emergência alocada.`, action: reserveRatio >= 1 ? null : 'Alocar', href: '#/investimentos' });
      gesMsgs.push({ level: shortRatio >= 1 ? 'good' : 'bad', text: `<b class="${shortRatio >= 1 ? 'pos' : 'neg'}">${U.pct(shortRatio, 2)}</b> alocado para os projetos de curto prazo (até 2 anos).`, action: shortRatio >= 1 ? null : 'Ver projetos', href: '#/futuro' });
      out.ges = { score: Math.round((U.clamp(reserveRatio, 0, 1) * 0.6 + shortRatio * 0.4) * 100), msgs: gesMsgs };

      out.total = Math.round((out.org.score + out.pat.score + out.lib.score + out.ges.score) / 4);
      return out;
    }
  };

  function monthsUntil(iso) {
    const [y, m] = iso.split('-').map(Number);
    const [ty, tm] = TODAY.split('-').map(Number);
    return (y - ty) * 12 + (m - tm);
  }
  S.monthsUntil = monthsUntil;

  S.zone = (score) => {
    if (score < 25) return { label: 'Na contramão!', color: 'var(--neg)' };
    if (score < 45) return { label: 'Desvio de rota!', color: 'var(--orange)' };
    if (score < 65) return { label: 'Zona de atenção', color: 'var(--amber)' };
    if (score < 85) return { label: 'No caminho certo', color: 'var(--pos)' };
    return { label: 'A todo vapor!', color: 'var(--blue)' };
  };

  window.S = S;
})();
