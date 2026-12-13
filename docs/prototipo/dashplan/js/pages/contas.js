/* Contas e cartões */
window.PAGES = window.PAGES || {};
(function () {
  PAGES.contas = {
    render(view) {
      const s = S.state;
      const totalCC = S.availableBalance();
      const totalInv = S.totalInvestments();
      const used = U.sum(s.cards, (c) => S.cardUsed(c.id));
      const limit = U.sum(s.cards, (c) => c.limit);

      view.innerHTML = `
        <div class="grid grid-2" style="align-items:start">
          <div>
            <div class="section-title" style="margin-top:0"><h2>Contas</h2><button class="icon-btn" data-act="add-acc" title="Adicionar conta">${icon('plusCircle')}</button></div>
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
                  <div class="acc-meta"><span>${U.esc(a.bank)} – ${U.esc(a.owner.toUpperCase())}</span><span>Atualização: ${U.dateBR(a.updatedAt)}</span></div>
                </div>`).join('') || `<div class="acc">${UI.emptyState('wallet', 'Nenhuma conta cadastrada.')}</div>`}
            </div>
          </div>

          <div>
            <div class="section-title" style="margin-top:0"><h2>Cartões</h2><button class="icon-btn" data-act="add-card" title="Adicionar cartão">${icon('plusCircle')}</button></div>
            <div class="card flush">
              <div class="summary-lines">
                <div class="acc-line"><span>Total utilizado em cartões</span><b class="num">${U.money(used)} de ${U.money(limit)}</b></div>
                <div class="acc-line"><span>Limite total disponível</span><b class="num">${U.money(limit - used)}</b></div>
              </div>
              ${s.cards.map((c) => {
                const u = S.cardUsed(c.id); const pct = c.limit ? u / c.limit : 0;
                return `
                <div class="acc" data-card="${c.id}">
                  <div class="acc-head"><span class="card-chip lg" style="background:${c.color}"></span><h3>${U.esc(c.name)} <span class="muted" style="font-weight:400">•••• ${U.esc(c.last4)}</span></h3>
                    <button class="icon-btn" data-act="edit-card" aria-label="Editar">${icon('edit')}</button>
                    <button class="icon-btn" data-act="del-card" aria-label="Excluir" style="color:var(--neg)">${icon('trash')}</button></div>
                  <div class="acc-line"><span class="num">${U.money(u)} (${U.pct(pct)})</span><b class="num">${U.money(c.limit)}</b></div>
                  <div style="margin:8px 0 2px">${UI.progress(u, c.limit, { color: pct > 0.8 ? 'var(--neg)' : pct > 0.5 ? 'var(--amber)' : 'var(--pos)' })}</div>
                  <div class="acc-meta"><span>${U.esc(c.owner.toUpperCase())} · fecha dia ${c.closingDay}, vence dia ${c.dueDay}</span><span>Limite disponível: ${U.money(c.limit - u)}</span></div>
                </div>`;
              }).join('') || `<div class="acc">${UI.emptyState('card', 'Nenhum cartão cadastrado.')}</div>`}
              <div class="acc"><small class="muted">O valor utilizado considera os lançamentos do mês atual feitos em cada cartão.</small></div>
            </div>
          </div>
        </div>`;

      view.onclick = async (e) => {
        const b = e.target.closest('[data-act]'); if (!b) return;
        const accEl = b.closest('[data-acc]'), cardEl = b.closest('[data-card]');
        const acc = accEl && S.account(accEl.dataset.acc), card = cardEl && S.card(cardEl.dataset.card);
        switch (b.dataset.act) {
          case 'add-acc': accountForm(null); break;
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
    }
  };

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
