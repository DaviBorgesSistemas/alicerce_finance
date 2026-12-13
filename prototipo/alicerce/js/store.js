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
    if (def && DATA.LEGACY_GROUP_COLORS[g.id] === g.color) g.color = def.color;
  });

  const listeners = new Set();

  const S = {
    TODAY,
    get state() { return state; },
    save() {
      // Fotografia do patrimônio do mês (a última gravação do mês vale como fechamento)
      state.history = state.history || {};
      state.history[U.ym(TODAY)] = { assets: Math.round(S.assetsTotal() * 100) / 100, debts: Math.round(S.debtsTotal() * 100) / 100 };
      localStorage.setItem(KEY, JSON.stringify(state));
      listeners.forEach((fn) => fn());
    },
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
    /** Ciclo da fatura que contém a data ref: { start, end (fechamento), due (vencimento) } */
    cardCycle(card, ref) {
      ref = ref || TODAY;
      const ym = U.ym(ref);
      const closeThis = U.ymDay(ym, card.closingDay);
      const end = ref <= closeThis ? closeThis : U.ymDay(U.ymShift(ym, 1), card.closingDay);
      const start = U.addDays(U.ymDay(U.ymShift(U.ym(end), -1), card.closingDay), 1);
      const dueYm = card.dueDay > card.closingDay ? U.ym(end) : U.ymShift(U.ym(end), 1);
      return { start, end, due: U.ymDay(dueYm, card.dueDay) };
    },
    /** Pagamentos de fatura (categoria "fatura") que citam o cartão, entre o fechamento e 10 dias após o vencimento */
    invoicePayments(card, cyc) {
      const ref = (t) => ((t.description || '') + ' ' + (t.tag || '')).toLowerCase();
      return state.transactions.filter((t) => t.categoryId === 'fatura' && t.date >= cyc.end && t.date <= U.addDays(cyc.due, 10) && (ref(t).includes(card.name.toLowerCase()) || ref(t).includes(card.last4)));
    },
    cardCycleTx: (cardId, cycle) => state.transactions.filter((t) => t.payment === cardId && t.date >= cycle.start && t.date <= cycle.end),
    /** Valor da fatura aberta (compras menos estornos do ciclo atual) */
    cardUsed(cardId) {
      const card = S.card(cardId); if (!card) return 0;
      return Math.max(0, -U.sum(S.cardCycleTx(cardId, S.cardCycle(card)), (t) => t.amount));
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
    netWorth: () => S.assetsTotal() - S.debtsTotal(),
    /**
     * Evolução do patrimônio líquido nos últimos n meses (incluindo o atual).
     * Usa a fotografia gravada no fim de cada mês quando existe; senão reconstrói
     * a partir do saldo do mês seguinte menos o resultado (entradas − saídas) dele.
     */
    netWorthSeries(n) {
      const cur = U.ym(TODAY);
      const hist = state.history || {};
      const out = [{ ym: cur, assets: S.assetsTotal(), debts: S.debtsTotal(), real: true }];
      for (let i = 1; i < n; i++) {
        const ym = U.ymShift(cur, -i);
        const next = out[0];
        if (hist[ym]) { out.unshift({ ym, assets: hist[ym].assets, debts: hist[ym].debts, real: true }); continue; }
        const res = S.monthSummary(U.ymShift(ym, 1)).net;
        out.unshift({ ym, assets: Math.max(0, next.assets - res), debts: next.debts, real: false });
      }
      out.forEach((p) => { p.net = p.assets - p.debts; });
      return out;
    },

    /* ---------- Recorrências e vencimentos ---------- */
    txKey: (t) => [(t.merchant || '').toLowerCase().trim(), (t.description || '').toLowerCase().replace(/\(\d+\/\d+\)/, '').trim(), t.payment].join('|'),
    /** Lançamentos que se repetiram nos 2 meses anteriores e ainda não apareceram em ym */
    expectedRecurring(ym) {
      const prev1 = S.monthTx(U.ymShift(ym, -1)), prev2 = S.monthTx(U.ymShift(ym, -2));
      const k2 = new Set(prev2.map(S.txKey));
      const kNow = new Set(S.monthTx(ym).map(S.txKey));
      const seen = new Set();
      return prev1.filter((t) => {
        const k = S.txKey(t);
        if (!k2.has(k) || kNow.has(k) || seen.has(k) || /^pix|transfer/i.test(t.description || '')) return false;
        seen.add(k); return true;
      }).map((t) => {
        const older = prev2.find((x) => S.txKey(x) === S.txKey(t));
        return { ...t, id: 'exp_' + t.id, date: U.ymDay(ym, +t.date.slice(8)), amount: Math.round((t.amount + older.amount) / 2 * 100) / 100, expected: true };
      });
    },
    /** Eventos futuros (inclusive from) por até `days` dias */
    upcoming(from, days) {
      from = from || TODAY; days = days || 30;
      const to = U.addDays(from, days);
      const ev = [];
      const inRange = (d) => d >= from && d <= to;
      const months = []; for (let ym = U.ym(from); ym <= U.ym(to); ym = U.ymShift(ym, 1)) months.push(ym);
      state.cards.forEach((c) => {
        months.concat(U.ymShift(months[months.length - 1], 1)).forEach((ym) => {
          const cyc = S.cardCycle(c, U.ymDay(ym, c.closingDay));
          const amount = -U.sum(S.cardCycleTx(c.id, cyc), (t) => t.amount);
          if (inRange(cyc.due) && !S.invoicePayments(c, cyc).length && !ev.some((e) => e.key === 'due' + c.id + cyc.due)) ev.push({ key: 'due' + c.id + cyc.due, date: cyc.due, kind: 'card', icon: 'card', color: c.color, title: 'Vencimento ' + c.name + ' •••• ' + c.last4, amount: -Math.max(0, amount), href: '#/contas?fatura=' + c.id + '&ref=' + cyc.end, note: cyc.end >= TODAY ? 'fatura ainda aberta' : 'fatura fechada' });
          if (inRange(cyc.end) && !ev.some((e) => e.key === 'close' + c.id + cyc.end)) ev.push({ key: 'close' + c.id + cyc.end, date: cyc.end, kind: 'closing', icon: 'card', color: c.color, title: 'Fechamento ' + c.name + ' •••• ' + c.last4, amount: null, href: '#/contas?fatura=' + c.id + '&ref=' + cyc.end });
        });
      });
      state.debts.forEach((d) => {
        if (!d.dueDay || !d.installment) return;
        months.forEach((ym) => {
          const date = U.ymDay(ym, d.dueDay);
          const paid = S.monthTx(ym).some((t) => t.amount < 0 && Math.abs(-t.amount - d.installment) <= Math.max(1, d.installment * 0.01));
          if (inRange(date) && !paid) ev.push({ date, kind: 'debt', icon: d.type === 'financiamento' ? 'car' : 'receipt', color: d.type === 'financiamento' ? '#e2ad16' : '#c2577a', title: 'Parcela · ' + d.name, amount: -d.installment, href: '#/patrimonio' });
        });
      });
      const isDebtInstallment = (t) => state.debts.some((d) => d.dueDay && d.installment && Math.abs(-t.amount - d.installment) <= Math.max(1, d.installment * 0.01));
      state.protection.policies.forEach((p) => { if (p.renewal && inRange(p.renewal)) ev.push({ date: p.renewal, kind: 'policy', icon: 'shield', color: '#6a4cc0', title: 'Renovação seguro ' + p.type + ' · ' + p.insurer, amount: null, href: '#/protecao' }); });
      state.projects.forEach((p) => { if (p.active && inRange(p.date)) ev.push({ date: p.date, kind: 'project', icon: 'star', color: '#5aa469', title: 'Projeto: ' + p.name, amount: null, note: U.money(Math.max(0, p.target - p.allocated)) + ' faltando', href: '#/futuro' }); });
      months.forEach((ym) => S.expectedRecurring(ym).forEach((t) => {
        if (!inRange(t.date)) return;
        const c = S.cat(t.categoryId); const g = c && S.group(c.group);
        if (g && g.id === 'neutra') return; // faturas já aparecem como vencimento do cartão
        if (isDebtInstallment(t)) return; // parcela já aparece pela dívida cadastrada
        ev.push({ date: t.date, kind: 'recurring', icon: c ? c.icon : 'refresh', color: g ? g.color : '#9aa39e', title: t.description || t.merchant, amount: t.amount, note: 'recorrente · ' + S.paymentLabel(t.payment).label, href: '#/lancamentos?month=' + ym, tx: t });
      }));
      return ev.sort((a, b) => a.date.localeCompare(b.date) || (a.amount || 0) - (b.amount || 0));
    },

    /** Alertas do sino */
    alerts() {
      const ym = U.ym(TODAY);
      const out = [];
      const uncat = S.monthTx(ym).filter((t) => !t.categoryId).length;
      if (uncat) out.push({ level: 'warn', icon: 'tags', text: `${uncat} lançamento${uncat > 1 ? 's' : ''} sem categoria neste mês`, href: '#/lancamentos?semcat=1' });
      const spent = S.spentByCategory(ym);
      const over = state.categories.filter((c) => { const p = state.plan[c.id]; const g = S.group(c.group); return p && p.goal > 0 && g && g.kind === 'expense' && (spent[c.id] || 0) > p.goal; });
      if (over.length) out.push({ level: 'bad', icon: 'target', text: `${over.length} categoria${over.length > 1 ? 's' : ''} acima da meta: ${over.slice(0, 3).map((c) => c.name).join(', ')}${over.length > 3 ? '…' : ''}`, href: '#/plano' });
      state.cards.forEach((c) => { const u = S.cardUsed(c.id); if (c.limit && u / c.limit > 0.8) out.push({ level: 'bad', icon: 'card', text: `Cartão ${c.name} •••• ${c.last4} usou ${U.pct(u / c.limit, 0)} do limite`, href: '#/contas?fatura=' + c.id }); });
      S.upcoming(TODAY, 7).filter((e) => e.kind === 'card' || e.kind === 'debt' || e.kind === 'policy').forEach((e) => {
        const d = U.daysBetween(TODAY, e.date);
        out.push({ level: 'warn', icon: 'calendar', text: `${e.title} ${d === 0 ? 'hoje' : d === 1 ? 'amanhã' : 'em ' + d + ' dias'}${e.amount ? ' · ' + U.money(-e.amount) : ''}`, href: e.href });
      });
      const stale = state.accounts.filter((a) => a.updatedAt && U.daysBetween(a.updatedAt, TODAY) > 30);
      if (stale.length) out.push({ level: 'warn', icon: 'clock', text: `${stale.length} conta${stale.length > 1 ? 's' : ''} sem atualização de saldo há mais de 30 dias`, href: '#/contas' });
      if (state.debts.some((d) => !d.balance)) out.push({ level: 'info', icon: 'info', text: 'Há dívidas sem saldo devedor informado', href: '#/patrimonio' });
      const free = S.allocatedTo('livre');
      if (free > 0) out.push({ level: 'info', icon: 'bars', text: `${U.money(free)} em investimentos sem objetivo definido`, href: '#/investimentos' });
      return out;
    },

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

      // 1. Controle do mês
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

      // 2. Solidez patrimonial
      const assets = S.assetsTotal();
      const debts = S.debtsTotal();
      const generating = assets > 0 ? U.clamp(S.totalInvestments() / assets, 0, 1) : 0;
      const sNoDebt = assets > 0 ? 1 - lerp(debts / assets, 0, 0.5) : 0;
      const patMsgs = [];
      patMsgs.push(debts <= 0
        ? { level: 'good', text: 'Sensacional! Vocês não possuem saldo devedor registrado no patrimônio.' }
        : { level: 'warn', text: `O saldo devedor é de <b class="warn">${U.money(debts)}</b> (${U.pct(debts / (assets || 1))} dos ativos).`, action: 'Ver dívidas', href: '#/patrimonio' });
      patMsgs.push({ level: generating > 0.6 ? 'good' : 'warn', text: `<b class="${generating > 0.6 ? 'pos' : 'warn'}">${U.pct(generating, 2)}</b> dos ativos estão gerando renda.` });
      out.pat = { score: Math.round((sNoDebt * 0.5 + generating * 0.5) * 100), msgs: patMsgs };

      // 3. Rumo à independência
      const sim = S.retirementSim();
      const freeRatio = sim.needed ? sim.projectedAtRetire / sim.needed : 0;
      const libMsgs = [];
      libMsgs.push({ level: freeRatio >= 1 ? 'good' : 'bad', text: `O patrimônio projetado representa <b class="${freeRatio >= 1 ? 'pos' : 'neg'}">${U.pct(Math.min(freeRatio, 9.99), 2)}</b> do necessário para a independência financeira.`, action: freeRatio >= 1 ? null : 'Ver futuro', href: '#/futuro' });
      if (sim.requiredPMT > 0) libMsgs.push({ level: 'warn', text: `Para chegar lá, invistam cerca de <b class="warn">${U.money(sim.requiredPMT)}/mês</b> até os ${sim.params.retireAge} anos.` });
      out.lib = { score: Math.round(U.clamp(freeRatio, 0, 1) * 100), msgs: libMsgs };

      // 4. Reservas e objetivos
      const reserveTarget = S.emergencyTarget();
      const reserveRatio = reserveTarget ? S.allocatedTo('reserva') / reserveTarget : 1;
      const shortProjects = state.projects.filter((p) => p.active && monthsUntil(p.date) <= 24 && monthsUntil(p.date) >= 0);
      const shortNeed = U.sum(shortProjects, (p) => p.target);
      const shortRatio = shortNeed ? Math.min(1, U.sum(shortProjects, (p) => p.allocated) / shortNeed) : 1;
      const gesMsgs = [];
      gesMsgs.push({ level: reserveRatio >= 1 ? 'good' : 'bad', text: `Vocês possuem <b class="${reserveRatio >= 1 ? 'pos' : 'neg'}">${U.pct(Math.min(reserveRatio, 9.99), 2)}</b> da meta de reserva de emergência alocada.`, action: reserveRatio >= 1 ? null : 'Alocar', href: '#/investimentos' });
      gesMsgs.push({ level: shortRatio >= 1 ? 'good' : 'bad', text: `<b class="${shortRatio >= 1 ? 'pos' : 'neg'}">${U.pct(shortRatio, 2)}</b> alocado para os projetos de curto prazo (até 2 anos).`, action: shortRatio >= 1 ? null : 'Ver projetos', href: '#/futuro' });
      out.ges = { score: Math.round((U.clamp(reserveRatio, 0, 1) * 0.6 + shortRatio * 0.4) * 100), msgs: gesMsgs };

      ['org', 'pat', 'lib', 'ges'].forEach((k) => { out[k].score = U.clamp(out[k].score || 0, 0, 100); });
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
    if (score < 25) return { label: 'Crítico', color: 'var(--neg)' };
    if (score < 45) return { label: 'Em risco', color: 'var(--orange)' };
    if (score < 65) return { label: 'Atenção', color: 'var(--amber)' };
    if (score < 85) return { label: 'Saudável', color: 'var(--pos)' };
    return { label: 'Excelente', color: 'var(--blue)' };
  };

  window.S = S;
})();
