/* Lançamentos: extrato mensal, categorização, filtros, importação */
window.PAGES = window.PAGES || {};
(function () {
  const st = {
    month: U.ym(S.TODAY),
    sort: { key: 'date', dir: 1 },
    showFilters: false,
    f: { q: '', group: '', cat: '', payment: '', type: '', uncat: false },
    selected: new Set(),
    showExpected: true
  };

  function filtered() {
    const q = st.f.q.trim().toLowerCase();
    let list = S.monthTx(st.month).filter((t) => {
      if (st.f.uncat && t.categoryId) return false;
      if (st.f.group) { const c = S.cat(t.categoryId); if (!c || c.group !== st.f.group) return false; }
      if (st.f.cat && t.categoryId !== st.f.cat) return false;
      if (st.f.payment && t.payment !== st.f.payment) return false;
      if (st.f.type === 'in' && t.amount < 0) return false;
      if (st.f.type === 'out' && t.amount >= 0) return false;
      if (q) {
        const c = S.cat(t.categoryId);
        const hay = [t.merchant, t.description, t.tag, c && c.name].join(' ').toLowerCase();
        if (!hay.includes(q)) return false;
      }
      return true;
    });
    const k = st.sort.key, d = st.sort.dir;
    list.sort((a, b) => {
      let va, vb;
      if (k === 'amount') { va = a.amount; vb = b.amount; }
      else if (k === 'merchant') { va = (a.merchant || '').toLowerCase(); vb = (b.merchant || '').toLowerCase(); }
      else if (k === 'category') { va = (S.cat(a.categoryId) || { name: 'zzz' }).name; vb = (S.cat(b.categoryId) || { name: 'zzz' }).name; }
      else { va = a.date; vb = b.date; }
      return (va < vb ? -1 : va > vb ? 1 : 0) * d || a.id.localeCompare(b.id);
    });
    return list;
  }

  const sortTh = (key, label, cls = '') => {
    const on = st.sort.key === key;
    return `<th class="sortable ${cls}" data-sort="${key}">${on ? icon(st.sort.dir > 0 ? 'chevU' : 'chevD') : ''} ${label}</th>`;
  };

  PAGES.lancamentos = {
    render(view, params, fresh) {
      if (fresh && params) {
        const clear = () => { st.f = { q: '', group: '', cat: '', payment: '', type: '', uncat: false }; };
        if (params.semcat) { clear(); st.f.uncat = true; st.showFilters = true; st.month = U.ym(S.TODAY); }
        if (params.cat) { clear(); st.f.cat = params.cat; st.showFilters = true; }
        if (params.pay) { clear(); st.f.payment = params.pay; st.showFilters = true; }
        if (params.month && /^\d{4}-\d{2}$/.test(params.month)) st.month = params.month;
      }
      const sum = S.monthSummary(st.month);
      const prevSum = S.monthSummary(U.ymShift(st.month, -1));
      const list = filtered();
      const uncat = S.monthTx(st.month).filter((t) => !t.categoryId).length;
      // Remove seleções que não existem mais
      st.selected.forEach((id) => { if (!S.state.transactions.some((t) => t.id === id)) st.selected.delete(id); });
      const allChecked = list.length && list.every((t) => st.selected.has(t.id));
      const invGoal = S.state.investGoal;
      const invMonth = -U.sum(S.monthTx(st.month).filter((t) => (S.cat(t.categoryId) || {}).group === 'invest'), (t) => t.amount);

      view.innerHTML = `
        <div class="grid grid-main-side" style="align-items:center;margin-bottom:18px">
          <div class="kpis">
            <div class="kpi"><small>Entradas</small><div class="v pos">${UI.amt(sum.inc)}</div>${UI.delta(sum.inc, prevSum.inc, 'up')}</div>
            <div class="kpi"><small>Saídas</small><div class="v neg">${UI.amt(sum.out)}</div>${UI.delta(sum.out, prevSum.out, 'down')}</div>
            <div class="kpi-sep"></div>
            <div class="kpi"><small>Saldo disponível nas contas</small><div class="v">${UI.amt(S.availableBalance())}</div></div>
          </div>
          <div class="callout feature">
            <span class="bubble" style="--c:var(--pos)">${icon('moneyBag')}</span>
            ${invGoal > 0
              ? `<div style="flex:1"><p>Investido no mês: <b>${U.money(invMonth)}</b> de ${U.money(invGoal)}</p><div style="margin-top:8px">${UI.progress(invMonth, invGoal, { color: 'var(--pos)' })}</div></div>`
              : `<p>Vocês ainda não têm uma meta mensal de investimentos.</p><a class="link-btn" href="#/investimentos">Criar meta</a>`}
          </div>
        </div>

        <div class="card flush">
          <div class="toolbar">
            <div class="month-nav">
              <button class="icon-btn" data-act="prev" aria-label="Mês anterior">${icon('chevL')}</button>
              <h3>${U.ymLabel(st.month)}</h3>
              <button class="icon-btn" data-act="next" aria-label="Próximo mês">${icon('chevR')}</button>
            </div>
            <span class="spacer"></span>
            <button class="icon-btn" data-act="dist" title="Distribuição por categoria">${icon('pie')}</button>
            <button class="icon-btn" data-act="export" title="Exportar lançamentos exibidos (CSV)">${icon('download')}</button>
            <button class="icon-btn" data-act="import" title="Importar extrato CSV">${icon('upload')}</button>
            <button class="icon-btn ${st.showFilters ? 'active' : ''}" data-act="filters" title="Filtros" style="${st.showFilters ? 'background:var(--accent-soft);color:var(--accent)' : ''}">${icon('filter')}</button>
            <button class="btn btn-primary btn-sm" data-act="new">${icon('plus')} Novo lançamento</button>
            ${uncat ? `<div class="notice" style="margin-left:8px">${icon('alert')} ${uncat} lançamento${uncat > 1 ? 's' : ''} sem categoria em ${U.MONTHS[+st.month.slice(5) - 1].toLowerCase()}. <button class="link-btn" style="color:inherit" data-act="only-uncat">${st.f.uncat ? 'Ver todos' : 'Filtrar'}</button></div>` : ''}
          </div>

          ${st.showFilters ? `
          <div class="filters">
            <label class="search-field">${icon('search')}<input type="search" placeholder="Buscar estabelecimento, descrição, tag…" data-f="q" value="${U.esc(st.f.q)}"></label>
            <select data-f="group"><option value="">Todas as classificações</option>${S.state.groups.map((g) => `<option value="${g.id}" ${st.f.group === g.id ? 'selected' : ''}>${U.esc(g.name)}</option>`).join('')}</select>
            <select data-f="cat"><option value="">Todas as categorias</option>${S.state.groups.map((g) => `<optgroup label="${U.esc(g.name)}">${S.state.categories.filter((c) => c.group === g.id).map((c) => `<option value="${c.id}" ${st.f.cat === c.id ? 'selected' : ''}>${U.esc(c.name)}</option>`).join('')}</optgroup>`).join('')}</select>
            <select data-f="payment"><option value="">Todos os meios</option>${S.paymentOptions().map((o) => `<option value="${o.id}" ${st.f.payment === o.id ? 'selected' : ''}>${U.esc(o.label)}</option>`).join('')}</select>
            <select data-f="type"><option value="">Entradas e saídas</option><option value="in" ${st.f.type === 'in' ? 'selected' : ''}>Só entradas</option><option value="out" ${st.f.type === 'out' ? 'selected' : ''}>Só saídas</option></select>
            <label class="row" style="gap:6px"><input type="checkbox" data-f="uncat" ${st.f.uncat ? 'checked' : ''}> Sem categoria</label>
            <button class="btn btn-ghost btn-sm" data-act="clear-filters">Limpar</button>
          </div>` : ''}

          ${st.selected.size ? `
          <div class="bulkbar">
            <b>${st.selected.size} selecionado${st.selected.size > 1 ? 's' : ''}</b>
            <button class="btn btn-outline btn-sm" data-act="bulk-cat">${icon('tags')} Categorizar</button>
            <button class="btn btn-outline btn-sm" data-act="bulk-tag">Adicionar tag</button>
            <button class="btn btn-outline btn-sm" data-act="bulk-del" style="color:var(--neg)">${icon('trash')} Excluir</button>
            <span class="spacer"></span>
            <button class="link-btn muted" data-act="bulk-clear">Limpar seleção</button>
          </div>` : ''}

          <div class="table-wrap">
            ${list.length ? `
            <table class="tbl tbl-cards">
              <thead><tr>
                <th class="w-check"><input type="checkbox" data-act="check-all" ${allChecked ? 'checked' : ''} aria-label="Selecionar todos"></th>
                ${sortTh('category', 'Categoria')}
                ${sortTh('date', 'Data')}
                ${sortTh('merchant', 'Estabelecimento')}
                <th>Descrição</th>
                <th>Meio de pagamento</th>
                <th>Tag</th>
                ${sortTh('amount', 'Valor', 'r')}
                <th></th>
              </tr></thead>
              <tbody>
                ${list.map((t) => `
                <tr data-id="${t.id}" class="${st.selected.has(t.id) ? 'selected' : ''}">
                  <td><input type="checkbox" data-act="check" ${st.selected.has(t.id) ? 'checked' : ''} aria-label="Selecionar"></td>
                  <td><div class="cell-cat"><button data-act="cat" title="${U.esc((S.cat(t.categoryId) || { name: 'Escolher categoria' }).name)}">${UI.catBubble(t.categoryId)}${icon('chevD', 'caret')}</button></div></td>
                  <td class="num">${U.dateBR(t.date)}</td>
                  <td class="desc truncate">${U.esc(t.merchant) || '<span class="muted">—</span>'}</td>
                  <td class="desc truncate">${U.esc(t.description)}</td>
                  <td style="max-width:200px">${UI.payBadge(t.payment)}</td>
                  <td>${t.tag ? `<button class="tag" data-act="tag">${U.esc(t.tag)}</button>` : `<button class="tag-add" data-act="tag" aria-label="Adicionar tag">${icon('plus')}</button>`}</td>
                  <td class="r num ${t.amount < 0 ? 'neg' : 'pos'}" style="white-space:nowrap">${U.signed(t.amount)}</td>
                  <td><div class="row-actions"><button class="icon-btn" data-act="dup" aria-label="Duplicar" title="Duplicar">${icon('copy')}</button><button class="icon-btn" data-act="edit" aria-label="Editar">${icon('edit')}</button><button class="icon-btn" data-act="del" aria-label="Excluir">${icon('trash')}</button></div></td>
                </tr>`).join('')}
              </tbody>
            </table>` : UI.emptyState('arrows', st.f.uncat || st.f.q || st.f.group || st.f.cat || st.f.payment || st.f.type ? 'Nenhum lançamento corresponde aos filtros.' : 'Nenhum lançamento neste mês.', '<button class="btn btn-primary" data-act="new">' + icon('plus') + ' Novo lançamento</button>')}
          </div>
          ${list.length ? `<div class="row-between" style="padding:12px 18px;border-top:1px solid var(--line);font-size:13px;color:var(--muted)">
            <span>${list.length} lançamento${list.length > 1 ? 's' : ''}</span>
            <span>Total exibido: <b class="num ${U.sum(list, (t) => t.amount) < 0 ? 'neg' : 'pos'}">${U.signed(U.sum(list, (t) => t.amount))}</b></span>
          </div>` : ''}
        </div>
        ${expectedHTML()}`;

      bind(view);

      if (fresh && params) {
        if (params.new) txForm(null, params.date ? { date: params.date } : null);
        if (params.import) importCSV();
        if (params.open) { const t = S.state.transactions.find((x) => x.id === params.open); if (t) txForm(t); }
      }
    },
    newTx: () => txForm(null)
  };

  /** Recorrências que ainda não entraram no mês exibido (só mês atual e futuros) */
  function expectedHTML() {
    if (st.month < U.ym(S.TODAY)) return '';
    const exp = S.expectedRecurring(st.month);
    if (!exp.length) return '';
    const total = U.sum(exp, (t) => t.amount);
    return `<div class="card flush" style="margin-top:16px">
      <div class="toolbar" style="padding-bottom:${st.showExpected ? 4 : 14}px">
        <span class="bubble sm" style="--c:var(--blue)">${icon('clock')}</span>
        <h3 style="margin:0;font-size:15px">Previstos para ${U.MONTHS[+st.month.slice(5) - 1].toLowerCase()}</h3>
        <small class="muted">${exp.length} recorrência${exp.length > 1 ? 's' : ''} dos meses anteriores ainda não lançada${exp.length > 1 ? 's' : ''} · <b class="num">${U.signed(total)}</b></small>
        <span class="spacer"></span>
        ${st.showExpected ? `<button class="btn btn-outline btn-sm" data-act="exp-all">${icon('check')} Lançar todos</button>` : ''}
        <button class="link-btn muted" data-act="exp-toggle">${st.showExpected ? 'Ocultar' : 'Mostrar'}</button>
      </div>
      ${st.showExpected ? `<div class="table-wrap"><table class="tbl expected"><tbody>
        ${exp.map((t) => `<tr data-exp="${t.id}">
          <td style="width:60px">${UI.catBubble(t.categoryId, 'sm')}</td>
          <td class="num" style="width:90px">${U.dateBR(t.date)} <small class="muted">${U.weekday(t.date)}</small></td>
          <td class="desc truncate">${U.esc(t.description || t.merchant)}<small>${U.esc(t.merchant)}</small></td>
          <td style="max-width:200px">${UI.payBadge(t.payment)}</td>
          <td class="r num ${t.amount < 0 ? 'neg' : 'pos'}" style="white-space:nowrap">${U.signed(t.amount)} <small class="muted">(média)</small></td>
          <td style="width:120px;text-align:right"><button class="btn btn-outline btn-sm" data-act="exp-add">Lançar</button></td>
        </tr>`).join('')}
      </tbody></table></div>` : ''}
    </div>`;
  }

  function materialize(t) {
    const { expected, ...rest } = t;
    S.state.transactions.push({ ...rest, id: U.uid() });
  }

  function rerender() { const v = document.getElementById('view'); v.onclick = v.onchange = null; PAGES.lancamentos.render(v, {}, false); }

  function bind(view) {
    view.querySelectorAll('[data-sort]').forEach((th) => th.addEventListener('click', () => {
      const k = th.dataset.sort;
      st.sort = { key: k, dir: st.sort.key === k ? -st.sort.dir : (k === 'amount' ? 1 : 1) };
      rerender();
    }));

    view.querySelectorAll('[data-f]').forEach((el) => {
      const handler = () => {
        const k = el.dataset.f;
        st.f[k] = el.type === 'checkbox' ? el.checked : el.value;
        if (k === 'q') { const pos = el.selectionStart; rerender(); const n = view.querySelector('[data-f="q"]'); n.focus(); n.setSelectionRange(pos, pos); }
        else rerender();
      };
      el.addEventListener(el.type === 'search' ? 'input' : 'change', el.type === 'search' ? U.debounce(handler, 180) : handler);
    });

    view.onclick = onClick;
    view.onchange = (e) => {
      const act = e.target.dataset.act;
      if (act === 'check') {
        const id = e.target.closest('tr').dataset.id;
        e.target.checked ? st.selected.add(id) : st.selected.delete(id);
        rerender();
      } else if (act === 'check-all') {
        const list = filtered();
        if (e.target.checked) list.forEach((t) => st.selected.add(t.id)); else st.selected.clear();
        rerender();
      }
    };
  }

  async function onClick(e) {
    const b = e.target.closest('[data-act]');
    if (!b || b.type === 'checkbox') return;
    const act = b.dataset.act;
    const expRow = b.closest('tr[data-exp]');
    if (act === 'exp-toggle') { st.showExpected = !st.showExpected; return rerender(); }
    if (act === 'exp-all') { const exp = S.expectedRecurring(st.month); exp.forEach(materialize); S.save(); return UI.toast(exp.length + ' lançamentos previstos adicionados'); }
    if (act === 'exp-add' && expRow) {
      const t = S.expectedRecurring(st.month).find((x) => x.id === expRow.dataset.exp);
      if (t) { const { expected, id, ...rest } = t; txForm(null, rest); }
      return;
    }
    const tr = b.closest('tr[data-id]');
    const tx = tr ? S.state.transactions.find((t) => t.id === tr.dataset.id) : null;

    switch (act) {
      case 'prev': st.month = U.ymShift(st.month, -1); st.selected.clear(); rerender(); break;
      case 'next': st.month = U.ymShift(st.month, 1); st.selected.clear(); rerender(); break;
      case 'filters': st.showFilters = !st.showFilters; rerender(); break;
      case 'clear-filters': st.f = { q: '', group: '', cat: '', payment: '', type: '', uncat: false }; rerender(); break;
      case 'only-uncat': st.f.uncat = !st.f.uncat; rerender(); break;
      case 'new': txForm(null); break;
      case 'edit': txForm(tx); break;
      case 'dup': { const { id, ...rest } = tx; txForm(null, { ...rest, date: S.TODAY > rest.date && U.ym(S.TODAY) === st.month ? S.TODAY : rest.date }); break; }
      case 'export': {
        const rows = [['Data', 'Descrição', 'Estabelecimento', 'Categoria', 'Classificação', 'Meio de pagamento', 'Tag', 'Valor']];
        filtered().forEach((t) => { const c = S.cat(t.categoryId); rows.push([U.dateBR(t.date), t.description, t.merchant, c ? c.name : '', c ? S.group(c.group).name : '', S.paymentLabel(t.payment).label, t.tag, U.csvNum(t.amount)]); });
        U.downloadCSV('lancamentos-' + st.month + '.csv', rows);
        UI.toast((rows.length - 1) + ' lançamentos exportados');
        break;
      }
      case 'dist': distribution(); break;
      case 'import': importCSV(); break;
      case 'cat':
        UI.pickCategory({
          current: tx.categoryId,
          onPick: (id) => {
            tx.categoryId = id;
            const same = S.state.transactions.filter((t) => t.id !== tx.id && !t.categoryId && sameKey(t, tx));
            S.save();
            if (id && same.length) offerApplySame(same, id);
          }
        });
        break;
      case 'tag': {
        UI.formModal({
          title: 'Tag do lançamento', size: 'sm',
          fields: [{ name: 'tag', label: 'Tag', value: tx.tag, placeholder: 'Ex.: Férias, Reembolso, Elisa', hint: 'Deixe vazio para remover' }],
          onSubmit: (v) => { tx.tag = v.tag.trim(); S.save(); }
        });
        break;
      }
      case 'del':
        if (await UI.confirmDialog(`Excluir o lançamento <b>${U.esc(tx.description || tx.merchant)}</b> de ${U.money(Math.abs(tx.amount))}?`)) {
          S.state.transactions = S.state.transactions.filter((t) => t !== tx); S.save(); UI.toast('Lançamento excluído');
        }
        break;
      case 'bulk-clear': st.selected.clear(); rerender(); break;
      case 'bulk-cat':
        UI.pickCategory({ onPick: (id) => { S.state.transactions.forEach((t) => { if (st.selected.has(t.id)) t.categoryId = id; }); const n = st.selected.size; st.selected.clear(); S.save(); UI.toast(n + ' lançamentos categorizados'); } });
        break;
      case 'bulk-tag':
        UI.formModal({
          title: 'Adicionar tag', size: 'sm', fields: [{ name: 'tag', label: 'Tag', required: true }],
          onSubmit: (v) => { S.state.transactions.forEach((t) => { if (st.selected.has(t.id)) t.tag = v.tag.trim(); }); st.selected.clear(); S.save(); }
        });
        break;
      case 'bulk-del':
        if (await UI.confirmDialog(`Excluir ${st.selected.size} lançamentos selecionados?`)) {
          S.state.transactions = S.state.transactions.filter((t) => !st.selected.has(t.id)); st.selected.clear(); S.save(); UI.toast('Lançamentos excluídos');
        }
        break;
    }
  }

  const norm = (s) => (s || '').toLowerCase().replace(/\s+/g, ' ').trim();
  const sameKey = (a, b) => (norm(a.merchant) && norm(a.merchant) === norm(b.merchant)) || (!norm(a.merchant) && !norm(b.merchant) && norm(a.description) === norm(b.description) && !/^pix|transfer/.test(norm(a.description)));

  function offerApplySame(list, catId) {
    const c = S.cat(catId);
    UI.openModal({
      title: 'Aplicar aos semelhantes?', size: 'sm',
      body: `<p class="confirm-text">Existem mais <b>${list.length}</b> lançamentos sem categoria parecidos com este. Classificar todos como <b>${U.esc(c.name)}</b>?</p>`,
      footer: '<button class="btn btn-ghost" data-close>Não</button><button class="btn btn-primary" data-ok>Aplicar</button>',
      onMount: (el, api) => el.querySelector('[data-ok]').addEventListener('click', () => { list.forEach((t) => { t.categoryId = catId; }); S.save(); api.close(); UI.toast(list.length + ' lançamentos categorizados'); })
    });
  }

  /* ---------- Formulário de lançamento ---------- */
  function txForm(tx, prefill) {
    const isNew = !tx;
    const d = tx ? { ...tx } : Object.assign({ date: st.month === U.ym(S.TODAY) ? S.TODAY : st.month + '-01', categoryId: null, merchant: '', description: '', payment: S.state.accounts[0]?.id, tag: '', amount: -0 }, prefill || {});
    let type = d.amount > 0 ? 'in' : 'out';
    let catId = d.categoryId;

    const catFieldHTML = () => {
      const c = S.cat(catId);
      return `${UI.catBubble(catId)}<span style="flex:1">${c ? `<b style="font-weight:500">${U.esc(c.name)}</b> <small class="muted">· ${U.esc(S.group(c.group).name)}</small>` : '<span class="muted">Escolher categoria</span>'}</span>${icon('chevD')}`;
    };

    UI.openModal({
      title: isNew ? 'Novo lançamento' : 'Editar lançamento',
      body: `
        <form class="form-grid" data-form>
          <div class="type-toggle ${isNew ? 'three' : ''}"><button type="button" class="out ${type === 'out' ? 'active' : ''}" data-type="out">Saída</button><button type="button" class="in ${type === 'in' ? 'active' : ''}" data-type="in">Entrada</button>${isNew ? '<button type="button" class="tr" data-transfer>Transferência</button>' : ''}</div>
          <div class="field half"><label>Valor <i class="req">*</i></label><input name="amount" data-money inputmode="numeric" value="${U.moneyInputValue(d.amount)}"><small class="err">Informe um valor</small></div>
          <div class="field half"><label>Data <i class="req">*</i></label><input name="date" type="date" value="${d.date}"><small class="err">Informe a data</small></div>
          <div class="field"><label>Categoria</label><button type="button" class="cat-field" data-cat>${catFieldHTML()}</button></div>
          <div class="field half"><label>Estabelecimento</label><input name="merchant" value="${U.esc(d.merchant)}" placeholder="Ex.: Supermercado"></div>
          <div class="field half"><label>Descrição</label><input name="description" value="${U.esc(d.description)}" placeholder="Ex.: Compra do mês"></div>
          <div class="field half"><label>Meio de pagamento</label><select name="payment">${S.paymentOptions().map((o) => `<option value="${o.id}" ${o.id === d.payment ? 'selected' : ''}>${U.esc(o.label)}</option>`).join('')}</select></div>
          <div class="field half"><label>Tag</label><input name="tag" value="${U.esc(d.tag)}" placeholder="Opcional"></div>
          ${isNew ? `<div class="field half"><label>Repetir</label><select name="repeat"><option value="1">Não repetir</option>${[2, 3, 4, 5, 6, 10, 12].map((n) => `<option value="${n}">${n}x (mensal)</option>`).join('')}</select><small class="hint">Cria parcelas/recorrências nos meses seguintes</small></div>` : ''}
        </form>`,
      footer: `${!isNew ? `<button class="btn btn-ghost" data-del style="color:var(--neg)">${icon('trash')} Excluir</button><button class="btn btn-ghost" data-dup>${icon('copy')} Duplicar</button>` : ''}<span class="spacer"></span><button class="btn btn-ghost" data-close>Cancelar</button><button class="btn btn-primary" data-save>${isNew ? 'Adicionar' : 'Salvar'}</button>`,
      onMount(el, api) {
        const form = el.querySelector('[data-form]');
        U.maskMoney(form.elements.amount);
        el.querySelectorAll('[data-type]').forEach((b) => b.addEventListener('click', () => {
          type = b.dataset.type;
          el.querySelectorAll('[data-type]').forEach((x) => x.classList.toggle('active', x === b));
        }));
        el.querySelector('[data-cat]').addEventListener('click', () => UI.pickCategory({
          current: catId,
          onPick: (id) => {
            catId = id; el.querySelector('[data-cat]').innerHTML = catFieldHTML();
            const g = S.catGroup(id); if (g) { type = g.kind === 'income' ? 'in' : (g.kind === 'expense' || g.kind === 'invest') ? 'out' : type; el.querySelectorAll('[data-type]').forEach((x) => x.classList.toggle('active', x.dataset.type === type)); }
          }
        }));
        el.querySelector('[data-transfer]')?.addEventListener('click', () => { api.close(); setTimeout(() => PAGES.contas.transfer({ amount: U.parse(form.elements.amount.value), date: form.elements.date.value }), 60); });
        el.querySelector('[data-dup]')?.addEventListener('click', () => { const { id, ...rest } = tx; api.close(); setTimeout(() => txForm(null, rest), 60); });
        el.querySelector('[data-del]')?.addEventListener('click', async () => {
          if (await UI.confirmDialog('Excluir este lançamento?')) { S.state.transactions = S.state.transactions.filter((t) => t.id !== tx.id); api.close(); S.save(); UI.toast('Lançamento excluído'); }
        });
        const save = () => {
          const amt = U.parse(form.elements.amount.value);
          const date = form.elements.date.value;
          form.elements.amount.closest('.field').classList.toggle('invalid', !amt);
          form.elements.date.closest('.field').classList.toggle('invalid', !date);
          if (!amt || !date) return;
          const base = {
            date, categoryId: catId,
            merchant: form.elements.merchant.value.trim(),
            description: form.elements.description.value.trim(),
            payment: form.elements.payment.value,
            tag: form.elements.tag.value.trim(),
            amount: type === 'out' ? -Math.abs(amt) : Math.abs(amt)
          };
          if (isNew) {
            const n = Number(form.elements.repeat.value) || 1;
            for (let i = 0; i < n; i++) {
              const ym = U.ymShift(U.ym(date), i);
              const day = Math.min(+date.slice(8), new Date(+ym.slice(0, 4), +ym.slice(5), 0).getDate());
              S.state.transactions.push({ ...base, id: U.uid(), date: ym + '-' + String(day).padStart(2, '0'), description: n > 1 ? `${base.description || base.merchant} (${i + 1}/${n})` : base.description });
            }
            st.month = U.ym(date);
          } else {
            Object.assign(tx, base);
          }
          api.close(); S.save(); UI.toast(isNew ? 'Lançamento adicionado' : 'Lançamento atualizado');
        };
        el.querySelector('[data-save]').addEventListener('click', save);
        form.addEventListener('keydown', (e) => { if (e.key === 'Enter') { e.preventDefault(); save(); } });
      }
    });
  }

  /* ---------- Distribuição por categoria ---------- */
  function distribution() {
    let mode = 'cat';
    const build = () => {
      const by = {};
      S.monthTx(st.month).forEach((t) => {
        if (t.amount >= 0) return;
        const c = S.cat(t.categoryId); const g = c ? S.group(c.group) : null;
        if (g && g.kind === 'neutral') return;
        const key = mode === 'cat' ? (c ? c.id : '_none') : (g ? g.id : '_none');
        const label = mode === 'cat' ? (c ? c.name : 'Sem categoria') : (g ? g.name : 'Sem categoria');
        const color = g ? g.color : '#c9c6bf';
        by[key] = by[key] || { label, color, value: 0 };
        by[key].value += -t.amount;
      });
      let items = Object.values(by).sort((a, b) => b.value - a.value);
      if (mode === 'cat') {
        // Variação de tom dentro da mesma classificação
        const seen = {};
        items = items.map((it) => { seen[it.color] = (seen[it.color] || 0) + 1; const k = seen[it.color] - 1; return { ...it, color: k ? `color-mix(in srgb, ${it.color} ${Math.max(35, 100 - k * 16)}%, white)` : it.color }; });
      }
      const total = U.sum(items, (i) => i.value);
      const center = `<text x="100" y="98" text-anchor="middle" class="donut-center-v">${U.money0(total)}</text><text x="100" y="116" text-anchor="middle" class="donut-center-l">em saídas</text>`;
      return `
        <div class="seg" style="margin-bottom:18px;justify-content:center;display:flex">
          <button class="${mode === 'cat' ? 'active' : ''}" data-mode="cat">Por categoria</button>
          <button class="${mode === 'group' ? 'active' : ''}" data-mode="group">Por classificação</button>
        </div>
        ${items.length ? `<div class="dist">${UI.donut(items, { center })}
          <div class="dist-list">${items.map((i) => `<div class="li"><i style="background:${i.color}"></i><span class="truncate">${U.esc(i.label)}</span><b class="num">${U.money(i.value)}</b><span class="p">${U.pct(i.value / total)}</span></div>`).join('')}</div>
        </div>` : UI.emptyState('pie', 'Sem saídas neste mês.')}`;
    };
    UI.openModal({
      title: 'Distribuição das saídas · ' + U.ymLabel(st.month), size: 'lg', body: '<div data-dist></div>',
      onMount(el) {
        const box = el.querySelector('[data-dist]');
        const draw = () => { box.innerHTML = build(); box.querySelectorAll('[data-mode]').forEach((b) => b.addEventListener('click', () => { mode = b.dataset.mode; draw(); })); };
        draw();
      }
    });
  }

  /* ---------- Importação CSV ---------- */
  function importCSV() {
    let rows = [];
    UI.openModal({
      title: 'Importar extrato (CSV)', size: 'md',
      body: `
        <p class="muted" style="margin-top:0">Aceita arquivos com colunas <b>data</b>, <b>descrição</b> e <b>valor</b> (separados por vírgula ou ponto e vírgula). Datas em dd/mm/aaaa ou aaaa-mm-dd; saídas com valor negativo.</p>
        <div class="form-grid">
          <div class="field"><label>Arquivo</label><input type="file" accept=".csv,text/csv" data-file></div>
          <div class="field"><label>Conta ou cartão</label><select data-pay>${S.paymentOptions().map((o) => `<option value="${o.id}">${U.esc(o.label)}</option>`).join('')}</select></div>
          <div class="field"><label class="row" style="gap:8px;font-weight:500"><input type="checkbox" data-auto checked> Categorizar automaticamente com base em lançamentos anteriores</label></div>
        </div>
        <div data-preview style="margin-top:14px"></div>`,
      footer: '<button class="btn btn-ghost" data-close>Cancelar</button><button class="btn btn-primary" data-go disabled>Importar</button>',
      onMount(el, api) {
        const prev = el.querySelector('[data-preview]');
        const go = el.querySelector('[data-go]');
        el.querySelector('[data-file]').addEventListener('change', async (e) => {
          const text = await e.target.files[0].text();
          rows = parseCSV(text);
          go.disabled = !rows.length;
          prev.innerHTML = rows.length
            ? `<div class="notice info">${icon('info')} ${rows.length} lançamentos encontrados (${U.dateBR(rows[0].date)} a ${U.dateBR(rows[rows.length - 1].date)}).</div>`
            : `<div class="notice">${icon('alert')} Não encontrei linhas válidas no arquivo.</div>`;
        });
        go.addEventListener('click', () => {
          const pay = el.querySelector('[data-pay]').value;
          const auto = el.querySelector('[data-auto]').checked;
          rows.forEach((r) => {
            const t = { id: U.uid(), date: r.date, merchant: '', description: r.description, payment: pay, tag: '', amount: r.amount, categoryId: null };
            if (auto) { const m = S.state.transactions.find((x) => x.categoryId && norm(x.description) === norm(r.description)); if (m) t.categoryId = m.categoryId; }
            S.state.transactions.push(t);
          });
          rows.sort((a, b) => a.date.localeCompare(b.date));
          st.month = U.ym(rows[rows.length - 1].date);
          api.close(); S.save(); UI.toast(rows.length + ' lançamentos importados');
        });
      }
    });
  }

  function parseCSV(text) {
    const lines = text.split(/\r?\n/).filter((l) => l.trim());
    const sep = (lines[0].match(/;/g) || []).length >= (lines[0].match(/,/g) || []).length ? ';' : ',';
    const out = [];
    lines.forEach((line) => {
      const cols = line.split(sep).map((c) => c.trim().replace(/^"|"$/g, ''));
      const di = cols.findIndex((c) => /^\d{2}\/\d{2}\/\d{4}$/.test(c) || /^\d{4}-\d{2}-\d{2}$/.test(c));
      if (di < 0) return;
      let date = cols[di];
      if (date.includes('/')) { const [d, m, y] = date.split('/'); date = `${y}-${m}-${d}`; }
      const rest = cols.filter((_, i) => i !== di);
      let ai = -1;
      for (let i = rest.length - 1; i >= 0; i--) if (/^-?\s*(R\$)?\s*-?[\d.]+(,\d{1,2})?$|^-?[\d]+(\.\d{1,2})?$/.test(rest[i].replace(/\s/g, ''))) { ai = i; break; }
      if (ai < 0) return;
      const raw = rest[ai].replace(/\s/g, '');
      const amount = /^-?\d+(\.\d{1,2})?$/.test(raw) ? parseFloat(raw) : U.parse(raw);
      const description = rest.filter((_, i) => i !== ai).join(' ').trim() || 'Importado';
      if (amount) out.push({ date, description, amount: Math.round(amount * 100) / 100 });
    });
    return out.sort((a, b) => a.date.localeCompare(b.date));
  }
})();
