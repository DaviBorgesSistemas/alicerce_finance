/* Contas e cartões */
window.PAGES = window.PAGES || {};
(function () {
  PAGES.contas = {
    render(view, params, fresh) {
      const s = S.state;
      const totalCC = S.availableBalance();
      const totalInv = S.totalInvestments();
      const used = U.sum(s.cards, (c) => S.cardUsed(c.id));
      const limit = U.sum(s.cards, (c) => c.limit);

      view.innerHTML = `
        <div class="grid grid-2" style="align-items:start">
          <div>
            <div class="section-title" style="margin-top:0"><h2>Contas</h2><button class="btn btn-outline btn-sm" data-act="transfer" ${s.accounts.length < 2 ? 'disabled' : ''}>${icon('swap')} Transferir</button><button class="icon-btn" data-act="add-acc" title="Adicionar conta">${icon('plusCircle')}</button></div>
            <div class="card flush">
              <div class="summary-lines">
                <div class="acc-line"><span>Total em contas correntes</span><b class="num">${U.money(totalCC)}</b></div>
                <div class="acc-line"><span>Total em investimentos</span><b class="num">${U.money(totalInv)}</b></div>
              </div>
              ${s.accounts.map((a) => `
                <div class="acc" data-acc="${a.id}">
                  <div class="acc-head">${UI.bankBadge(a.color, a.initials)}<h3>${U.esc(a.bank)}</h3>
                    <button class="icon-btn" data-act="edit-acc" aria-label="Editar">${icon('edit')}</button>
                    <button class="icon-btn" data-act="del-acc" aria-label="Excluir" style="color:var(--neg)">${icon('trash')}</button></div>
                  <div class="acc-line"><span>Conta corrente</span><b class="num">${U.money(a.checking)}</b></div>
                  <div class="acc-line"><span>Investimentos</span><b class="num">${U.money(S.investByAccount(a.id))}</b></div>
                  <div class="acc-meta"><span>${U.esc(a.bank)} – ${U.esc(a.owner.toUpperCase())}</span><span class="${U.daysBetween(a.updatedAt || S.TODAY, S.TODAY) > 30 ? 'warn' : ''}">Atualização: ${U.dateBR(a.updatedAt)}</span></div>
                  <div class="acc-actions">
                    <button class="link-btn" data-act="balance">${icon('refresh')} Atualizar saldo</button>
                    <a class="link-btn muted" href="#/lancamentos?pay=${a.id}">${icon('arrows')} Ver extrato</a>
                  </div>
                </div>`).join('') || `<div class="acc">${UI.emptyState('wallet', 'Nenhuma conta cadastrada.')}</div>`}
            </div>
          </div>

          <div>
            <div class="section-title" style="margin-top:0"><h2>Cartões</h2><button class="icon-btn" data-act="add-card" title="Adicionar cartão">${icon('plusCircle')}</button></div>
            <div class="card flush">
              <div class="summary-lines">
                <div class="acc-line"><span>Total das faturas abertas</span><b class="num">${U.money(used)} de ${U.money(limit)}</b></div>
                <div class="acc-line"><span>Limite total disponível</span><b class="num">${U.money(limit - used)}</b></div>
              </div>
              ${s.cards.map((c) => {
                const u = S.cardUsed(c.id); const pct = c.limit ? u / c.limit : 0;
                return `
                <div class="acc" data-card="${c.id}">
                  <div class="acc-head"><span class="card-chip lg" style="background:${c.color}"></span><h3>${U.esc(c.name)} <span class="muted" style="font-weight:400">•••• ${U.esc(c.last4)}</span></h3>
                    <button class="icon-btn" data-act="edit-card" aria-label="Editar">${icon('edit')}</button>
                    <button class="icon-btn" data-act="del-card" aria-label="Excluir" style="color:var(--neg)">${icon('trash')}</button></div>
                  <div class="acc-line"><span class="num">Fatura aberta: ${U.money(u)} (${U.pct(pct)})</span><b class="num">${U.money(c.limit)}</b></div>
                  <div style="margin:8px 0 2px">${UI.progress(u, c.limit, { color: pct > 0.8 ? 'var(--neg)' : pct > 0.5 ? 'var(--amber)' : 'var(--pos)' })}</div>
                  <div class="acc-meta"><span>${U.esc(c.owner.toUpperCase())} · fecha dia ${c.closingDay}, vence dia ${c.dueDay}</span><span>Limite disponível: ${U.money(c.limit - u)}</span></div>
                  <div class="acc-actions">
                    <button class="link-btn" data-act="invoice">${icon('receipt')} Ver fatura</button>
                    <button class="link-btn muted" data-act="pay-invoice">${icon('check')} Registrar pagamento</button>
                  </div>
                </div>`;
              }).join('') || `<div class="acc">${UI.emptyState('card', 'Nenhum cartão cadastrado.')}</div>`}
              <div class="acc"><small class="muted">A fatura aberta soma os lançamentos feitos no cartão desde o último fechamento.</small></div>
            </div>
          </div>
        </div>`;

      view.onclick = async (e) => {
        const b = e.target.closest('[data-act]'); if (!b) return;
        const accEl = b.closest('[data-acc]'), cardEl = b.closest('[data-card]');
        const acc = accEl && S.account(accEl.dataset.acc), card = cardEl && S.card(cardEl.dataset.card);
        switch (b.dataset.act) {
          case 'add-acc': accountForm(null); break;
          case 'transfer': transferForm(); break;
          case 'invoice': invoiceModal(card); break;
          case 'pay-invoice': payInvoice(card, S.cardCycle(card, U.addDays(S.cardCycle(card).start, -1))); break;
          case 'balance': UI.formModal({
            title: 'Atualizar saldo · ' + acc.bank + ' – ' + acc.owner, size: 'sm',
            fields: [{ name: 'checking', label: 'Saldo atual em conta corrente', type: 'money', value: acc.checking, hint: 'Confira no app do banco. Valor negativo: use a edição completa da conta.' }],
            onSubmit: (v) => { acc.checking = v.checking; acc.updatedAt = S.TODAY; S.save(); UI.toast('Saldo atualizado'); }
          }); break;
          case 'edit-acc': accountForm(acc); break;
          case 'add-card': cardForm(null); break;
          case 'edit-card': cardForm(card); break;
          case 'del-acc': {
            const n = S.state.transactions.filter((t) => t.payment === acc.id).length;
            if (await UI.confirmDialog(`Excluir a conta <b>${U.esc(acc.bank)} – ${U.esc(acc.owner)}</b>?${n ? `<br><small class="muted">${n} lançamentos continuarão no histórico, sem meio de pagamento.</small>` : ''}`)) {
              S.state.accounts = S.state.accounts.filter((x) => x !== acc); S.save(); UI.toast('Conta excluída');
            }
            break;
          }
          case 'del-card':
            if (await UI.confirmDialog(`Excluir o cartão <b>${U.esc(card.name)} final ${U.esc(card.last4)}</b>?`)) {
              S.state.cards = S.state.cards.filter((x) => x !== card); S.save(); UI.toast('Cartão excluído');
            }
            break;
        }
      };

      if (fresh && params) {
        if (params.transfer) transferForm();
        if (params.fatura) { const c = S.card(params.fatura); if (c) invoiceModal(c, params.ref); }
      }
    },
    transfer: (prefill) => transferForm(prefill)
  };

  /* ---------- Fatura do cartão por ciclo ---------- */
  function invoiceModal(card, ref) {
    let cyc = S.cardCycle(card, ref || S.TODAY);
    UI.openModal({
      title: 'Fatura · ' + card.name + ' •••• ' + card.last4, size: 'lg', body: '<div data-inv></div>',
      onMount(el, api) {
        const box = el.querySelector('[data-inv]');
        const draw = () => {
          const list = S.cardCycleTx(card.id, cyc).sort((a, b) => b.date.localeCompare(a.date));
          const total = -U.sum(list, (t) => t.amount);
          const open = cyc.end >= S.TODAY;
          const paid = S.invoicePayments(card, cyc);
          const status = open ? ['Aberta', 'var(--blue)'] : paid.length ? ['Paga', 'var(--pos)'] : cyc.due < S.TODAY ? ['Vencida', 'var(--neg)'] : ['Fechada', 'var(--amber)'];
          const byCat = {};
          list.forEach((t) => { if (t.amount >= 0) return; const c = S.cat(t.categoryId); const g = c && S.group(c.group); const k = c ? c.id : '_'; byCat[k] = byCat[k] || { label: c ? c.name : 'Sem categoria', color: g ? g.color : '#c9c6bf', value: 0 }; byCat[k].value += -t.amount; });
          const cats = Object.values(byCat).sort((a, b) => b.value - a.value);
          box.innerHTML = `
            <div class="row-between" style="margin-bottom:16px;flex-wrap:wrap">
              <div class="month-nav">
                <button class="icon-btn" data-nav="-1" aria-label="Fatura anterior">${icon('chevL')}</button>
                <h3>${U.MONTHS[+cyc.due.slice(5, 7) - 1]} de ${cyc.due.slice(0, 4)}</h3>
                <button class="icon-btn" data-nav="1" aria-label="Próxima fatura">${icon('chevR')}</button>
              </div>
              <span class="status-pill" style="--c:${status[1]}">${status[0]}</span>
            </div>
            <div class="kpis" style="margin-bottom:16px">
              <div class="kpi"><small>Total da fatura</small><div class="v">${UI.amt(total)}</div></div>
              <div class="kpi"><small>Fechamento</small><div class="v sm num">${U.dateBR(cyc.end)}</div><small>compras de ${U.dateBR(cyc.start)} a ${U.dateBR(cyc.end)}</small></div>
              <div class="kpi"><small>Vencimento</small><div class="v sm num">${U.dateBR(cyc.due)}</div><small>${(() => { const d = U.daysBetween(S.TODAY, cyc.due); return d > 0 ? 'em ' + d + ' dias' : d === 0 ? 'hoje' : 'há ' + -d + ' dias'; })()}</small></div>
            </div>
            ${paid.length ? `<div class="notice info" style="margin-bottom:14px">${icon('check')} Pagamento registrado: ${paid.map((t) => U.dateBR(t.date) + ' · ' + U.money(-t.amount)).join(', ')}</div>` : ''}
            ${list.length ? `<div class="grid fatura-grid">
              <div class="table-wrap" style="padding:0"><table class="tbl"><thead><tr><th></th><th>Data</th><th>Descrição</th><th class="r">Valor</th></tr></thead><tbody>
                ${list.map((t) => `<tr><td style="width:46px">${UI.catBubble(t.categoryId, 'sm')}</td><td class="num">${U.dateBR(t.date)}</td><td class="desc truncate">${U.esc(t.description || t.merchant)}<small>${U.esc(t.merchant)}</small></td><td class="r num ${t.amount < 0 ? 'neg' : 'pos'}">${U.signed(t.amount)}</td></tr>`).join('')}
              </tbody></table></div>
              <div class="card" style="padding:16px"><div class="card-head"><h3>Por categoria</h3></div><div class="dist-list">${cats.map((i) => `<div class="li"><i style="background:${i.color}"></i><span class="truncate">${U.esc(i.label)}</span><b class="num">${U.money(i.value)}</b><span class="p">${U.pct(total ? i.value / total : 0)}</span></div>`).join('')}</div></div>
            </div>` : UI.emptyState('card', 'Nenhuma compra neste ciclo.')}`;
          box.closest('.modal').querySelector('[data-pay]').disabled = open || !total || !!paid.length;
        };
        el.addEventListener('click', (e) => {
          const n = e.target.closest('[data-nav]');
          if (n) { cyc = S.cardCycle(card, n.dataset.nav === '1' ? U.addDays(cyc.end, 1) : U.addDays(cyc.start, -1)); draw(); }
        });
        el.querySelector('[data-pay]').addEventListener('click', () => { api.close(); setTimeout(() => payInvoice(card, cyc), 60); });
        el.querySelector('[data-goto]').addEventListener('click', () => { api.close(); location.hash = '#/lancamentos?pay=' + card.id + '&month=' + U.ym(cyc.end); });
        draw();
      },
      footer: `<button class="btn btn-ghost" data-goto>${icon('arrows')} Ver em lançamentos</button><span class="spacer"></span><button class="btn btn-ghost" data-close>Fechar</button><button class="btn btn-primary" data-pay>Registrar pagamento</button>`
    });
  }

  /** Lança o pagamento da fatura como saída neutra na conta escolhida */
  function payInvoice(card, cyc) {
    const total = Math.max(0, -U.sum(S.cardCycleTx(card.id, cyc), (t) => t.amount));
    UI.formModal({
      title: 'Pagamento da fatura · ' + card.name, size: 'sm',
      fields: [
        { name: 'amount', label: 'Valor pago', type: 'money', value: total, half: true, hint: 'Total da fatura: ' + U.money(total) },
        { name: 'date', label: 'Data do pagamento', type: 'date', value: S.TODAY < cyc.due ? S.TODAY : cyc.due, half: true, required: true },
        { name: 'account', label: 'Pago com a conta', type: 'select', value: S.state.accounts.find((a) => a.owner === card.owner)?.id, options: S.state.accounts.map((a) => ({ value: a.id, label: a.bank + ' – ' + a.owner + ' (' + U.money(a.checking) + ')' })) },
        { name: 'debit', label: 'Descontar do saldo da conta', type: 'checkbox', value: true }
      ],
      submitText: 'Registrar',
      onSubmit(v) {
        if (!v.amount) { UI.toast('Informe o valor pago', 'err'); return false; }
        S.state.transactions.push({ id: U.uid(), date: v.date, categoryId: 'fatura', merchant: card.name.split(' ')[0], description: 'Fatura ' + card.name + ' final ' + card.last4, payment: v.account, tag: '', amount: -v.amount });
        const acc = S.account(v.account);
        if (v.debit && acc) { acc.checking = Math.round((acc.checking - v.amount) * 100) / 100; acc.updatedAt = S.TODAY; }
        S.save(); UI.toast('Pagamento da fatura registrado');
      }
    });
  }

  /* ---------- Transferência entre contas ---------- */
  function transferForm(prefill) {
    const accs = S.state.accounts;
    if (accs.length < 2) return UI.toast('Cadastre ao menos duas contas para transferir', 'err');
    const p = prefill || {};
    const opts = accs.map((a) => ({ value: a.id, label: a.bank + ' – ' + a.owner + ' (' + U.money(a.checking) + ')' }));
    UI.formModal({
      title: 'Transferência entre contas', size: 'sm',
      fields: [
        { name: 'from', label: 'De', type: 'select', value: accs.slice().sort((a, b) => b.checking - a.checking)[0].id, options: opts },
        { name: 'to', label: 'Para', type: 'select', value: accs.slice().sort((a, b) => a.checking - b.checking)[0].id, options: opts },
        { name: 'amount', label: 'Valor', type: 'money', value: p.amount || 0, half: true },
        { name: 'date', label: 'Data', type: 'date', value: p.date || S.TODAY, half: true, required: true },
        { name: 'description', label: 'Descrição', value: '', placeholder: 'Opcional' },
        { name: 'balances', label: 'Atualizar os saldos das duas contas', type: 'checkbox', value: true }
      ],
      submitText: 'Transferir',
      onSubmit(v) {
        if (v.from === v.to) { UI.toast('Escolha contas diferentes', 'err'); return false; }
        if (!v.amount) { UI.toast('Informe o valor', 'err'); return false; }
        const from = S.account(v.from), to = S.account(v.to);
        const desc = v.description.trim() || 'Transferência';
        const tag = '';
        S.state.transactions.push(
          { id: U.uid(), date: v.date, categoryId: 'transf', merchant: to.bank + ' – ' + to.owner, description: desc + ' (saída)', payment: from.id, tag, amount: -v.amount },
          { id: U.uid(), date: v.date, categoryId: 'transf', merchant: from.bank + ' – ' + from.owner, description: desc + ' (entrada)', payment: to.id, tag, amount: v.amount }
        );
        if (v.balances) {
          from.checking = Math.round((from.checking - v.amount) * 100) / 100;
          to.checking = Math.round((to.checking + v.amount) * 100) / 100;
          from.updatedAt = to.updatedAt = S.TODAY;
        }
        S.save(); UI.toast('Transferência de ' + U.money(v.amount) + ' registrada');
      }
    });
  }

  const ownerOptions = () => S.state.profile.members.map((m) => ({ value: m, label: m }));

  function accountForm(a) {
    const isNew = !a;
    const d = a || { bank: '', owner: S.state.profile.members[0], initials: '', color: '#0e6b5c', checking: 0 };
    UI.formModal({
      title: isNew ? 'Nova conta' : 'Editar conta',
      fields: [
        { name: 'bank', label: 'Banco / instituição', value: d.bank, required: true, half: true, placeholder: 'Ex.: Banco Inter' },
        { name: 'owner', label: 'Titular', type: 'select', value: d.owner, options: ownerOptions(), half: true },
        { name: 'checking', label: 'Saldo em conta corrente', type: 'money', value: d.checking, half: true },
        { name: 'initials', label: 'Sigla (logo)', value: d.initials, half: true, placeholder: 'Ex.: IN', hint: 'Até 3 letras' },
        { name: 'color', label: 'Cor', type: 'color', value: d.color, half: true }
      ],
      onSubmit(v) {
        v.initials = (v.initials || v.bank.slice(0, 2)).toUpperCase().slice(0, 3);
        if (isNew) S.state.accounts.push({ id: U.uid(), ...v, updatedAt: S.TODAY });
        else Object.assign(a, v, { updatedAt: S.TODAY });
        S.save(); UI.toast('Conta salva');
      }
    });
  }

  function cardForm(c) {
    const isNew = !c;
    const d = c || { name: '', last4: '', owner: S.state.profile.members[0], limit: 0, color: '#3a3a3a', closingDay: 1, dueDay: 10 };
    UI.formModal({
      title: isNew ? 'Novo cartão' : 'Editar cartão',
      fields: [
        { name: 'name', label: 'Nome do cartão', value: d.name, required: true, half: true, placeholder: 'Ex.: Inter Black' },
        { name: 'last4', label: 'Final', value: d.last4, required: true, half: true, placeholder: '1234' },
        { name: 'owner', label: 'Titular', type: 'select', value: d.owner, options: ownerOptions(), half: true },
        { name: 'limit', label: 'Limite', type: 'money', value: d.limit, half: true },
        { name: 'closingDay', label: 'Dia de fechamento', type: 'number', value: d.closingDay, min: 1, max: 31, half: true },
        { name: 'dueDay', label: 'Dia de vencimento', type: 'number', value: d.dueDay, min: 1, max: 31, half: true },
        { name: 'color', label: 'Cor', type: 'color', value: d.color, half: true }
      ],
      onSubmit(v) {
        v.last4 = String(v.last4).replace(/\D/g, '').slice(-4);
        if (isNew) S.state.cards.push({ id: U.uid(), ...v }); else Object.assign(c, v);
        S.save(); UI.toast('Cartão salvo');
      }
    });
  }
})();
