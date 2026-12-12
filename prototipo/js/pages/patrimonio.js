/* Patrimônio: bens, investimentos e dívidas */
window.PAGES = window.PAGES || {};
(function () {
  const ASSET_TYPES = { imovel: ['Imóvel', 'house'], veiculo: ['Veículo', 'car'], outro: ['Outro bem', 'box'] };
  const DEBT_TYPES = { financiamento: 'Financiamento', emprestimo: 'Empréstimo / dívida' };

  PAGES.patrimonio = {
    render(view) {
      const s = S.state;
      const invAccounts = s.accounts.filter((a) => S.investByAccount(a.id) > 0);
      const totalInv = S.totalInvestments();
      const cash = S.availableBalance();
      const goods = U.sum(s.assets, (a) => a.value);
      const assets = S.assetsTotal();
      const fin = S.debtsTotal('financiamento'), emp = S.debtsTotal('emprestimo');
      const net = assets - fin - emp;
      const comp = [
        { label: 'Investimentos', value: totalInv, color: '#1f6150' },
        { label: 'Saldo em conta', value: cash, color: '#a7d93c' },
        ...Object.keys(ASSET_TYPES).map((k, i) => ({ label: ASSET_TYPES[k][0], value: U.sum(s.assets.filter((a) => a.type === k), (a) => a.value), color: ['#2a9d8f', '#e2ad16', '#9aa39e'][i] }))
      ].filter((x) => x.value > 0);

      view.innerHTML = `
        <div class="grid grid-main-side" style="align-items:start">
          <div class="stack">
            <div class="card flush">
              <div class="card-head" style="padding:20px 22px 0"><h3>Investimentos por instituição</h3><a class="link-btn" href="#/investimentos">Ver carteira</a></div>
              ${invAccounts.length ? invAccounts.map((a) => `
                <div class="list-row" style="padding:14px 22px">
                  ${UI.bankBadge(a.color, a.initials)}
                  <div class="grow"><b style="font-weight:600">${U.esc(a.bank)} – ${U.esc(a.owner.toUpperCase())}</b><small>Atualização: ${U.dateBR(a.updatedAt)}</small></div>
                  <b class="num">${U.money(S.investByAccount(a.id))}</b>
                </div>`).join('') : UI.emptyState('bars', 'Nenhum investimento cadastrado.')}
              <div class="row-between" style="padding:14px 22px;border-top:1px solid var(--line)"><span class="muted">Total</span><b class="num" style="font-size:17px">${U.money(totalInv)}</b></div>
            </div>

            <div class="card">
              <div class="card-head"><h3>Bens</h3><button class="btn btn-outline btn-sm" data-act="add-asset">${icon('plus')} Adicionar bem</button></div>
              ${s.assets.length ? s.assets.map((a) => `
                <div class="list-row" data-asset="${a.id}">
                  <span class="bubble" style="--c:#5aa469">${icon(ASSET_TYPES[a.type][1])}</span>
                  <div class="grow"><b style="font-weight:500">${U.esc(a.name)}</b><small>${ASSET_TYPES[a.type][0]}${a.owner ? ' · ' + U.esc(a.owner) : ''}</small></div>
                  <b class="num">${U.money(a.value)}</b>
                  <button class="icon-btn" data-act="edit-asset" aria-label="Editar">${icon('edit')}</button>
                </div>`).join('') : `<p class="muted" style="margin:0">Cadastre imóveis, veículos e outros bens para acompanhar o patrimônio completo.</p>`}
            </div>

            <div class="card">
              <div class="card-head"><h3>Financiamentos e dívidas</h3><button class="btn btn-outline btn-sm" data-act="add-debt">${icon('plus')} Adicionar</button></div>
              ${s.debts.length ? s.debts.map((d) => `
                <div class="list-row" data-debt="${d.id}">
                  <span class="bubble" style="--c:${d.type === 'financiamento' ? '#d9a61c' : '#b0609a'}">${icon(d.type === 'financiamento' ? 'car' : 'receipt')}</span>
                  <div class="grow"><b style="font-weight:500">${U.esc(d.name)}</b><small>${DEBT_TYPES[d.type]} · ${U.esc(d.institution || '')} · parcela ${U.money(d.installment)}${d.remaining ? ` · ${d.remaining} restantes` : ''}</small></div>
                  <div style="text-align:right"><b class="num">${U.money(d.balance)}</b><small class="muted" style="display:block;font-size:12px">saldo devedor</small></div>
                  <button class="icon-btn" data-act="edit-debt" aria-label="Editar">${icon('edit')}</button>
                </div>`).join('') : `<p class="muted" style="margin:0">Nenhum financiamento ou dívida registrado.</p>`}
              ${s.debts.some((d) => !d.balance) ? `<div class="notice" style="margin-top:12px">${icon('info')} Informe o saldo devedor dos itens com R$ 0,00 para a nota de patrimônio ficar precisa.</div>` : ''}
            </div>
          </div>

          <div class="stack">
            <div class="card stat-card"><h3>Ativos</h3><p>Os ativos somam</p><span class="big" style="color:var(--blue)">${U.money(assets)}</span>
              <small class="muted">Investimentos ${U.money(totalInv)} · contas ${U.money(cash)} · bens ${U.money(goods)}</small></div>
            <div class="card stat-card"><h3>Financiamentos</h3><p>Saldo devedor dos financiamentos</p><span class="big" style="color:var(--orange)">${U.money(fin)}</span></div>
            <div class="card stat-card"><h3>Empréstimos e dívidas</h3><p>Saldo devedor de empréstimos e dívidas</p><span class="big" style="color:var(--neg)">${U.money(emp)}</span></div>
            <div class="card stat-card feature"><h3>Patrimônio líquido</h3><p>Ativos menos dívidas</p><span class="big">${U.money(net)}</span></div>
            ${comp.length ? `<div class="card"><div class="card-head"><h3>Composição</h3></div><div style="display:flex;justify-content:center">${UI.donut(comp, { size: 170, thickness: 28 })}</div>
              <div class="dist-list" style="margin-top:14px">${comp.map((i) => `<div class="li"><i style="background:${i.color}"></i><span>${i.label}</span><b class="num">${U.money(i.value)}</b><span class="p">${U.pct(i.value / assets)}</span></div>`).join('')}</div></div>` : ''}
          </div>
        </div>`;

      view.onclick = (e) => {
        const b = e.target.closest('[data-act]'); if (!b) return;
        const act = b.dataset.act;
        if (act === 'add-asset') assetForm(null);
        if (act === 'edit-asset') assetForm(S.state.assets.find((a) => a.id === b.closest('[data-asset]').dataset.asset));
        if (act === 'add-debt') debtForm(null);
        if (act === 'edit-debt') debtForm(S.state.debts.find((d) => d.id === b.closest('[data-debt]').dataset.debt));
      };
    }
  };

  function withDelete(modal, label, onDelete) {
    const btn = modal.el.querySelector('[data-del]');
    if (btn) btn.addEventListener('click', async () => { if (await UI.confirmDialog(`Excluir <b>${U.esc(label)}</b>?`)) { onDelete(); modal.close(); S.save(); UI.toast('Excluído'); } });
  }
  const delBtn = `<button class="btn btn-ghost" data-del type="button" style="color:var(--neg)">${icon('trash')} Excluir</button>`;

  function assetForm(a) {
    const isNew = !a;
    const d = a || { type: 'imovel', name: '', value: 0, owner: '' };
    const m = UI.formModal({
      title: isNew ? 'Novo bem' : 'Editar bem',
      fields: [
        { name: 'type', label: 'Tipo', type: 'select', value: d.type, half: true, options: Object.entries(ASSET_TYPES).map(([k, v]) => ({ value: k, label: v[0] })) },
        { name: 'owner', label: 'Titular', type: 'select', value: d.owner, half: true, options: [{ value: '', label: 'Família' }, ...S.state.profile.members.map((x) => ({ value: x, label: x }))] },
        { name: 'name', label: 'Descrição', value: d.name, required: true, placeholder: 'Ex.: Apartamento, Carro' },
        { name: 'value', label: 'Valor estimado', type: 'money', value: d.value }
      ],
      extraFooter: isNew ? '' : delBtn,
      onSubmit(v) { if (isNew) S.state.assets.push({ id: U.uid(), ...v }); else Object.assign(a, v); S.save(); UI.toast('Bem salvo'); }
    });
    if (!isNew) withDelete(m, d.name, () => { S.state.assets = S.state.assets.filter((x) => x !== a); });
  }

  function debtForm(dbt) {
    const isNew = !dbt;
    const d = dbt || { type: 'financiamento', name: '', institution: '', balance: 0, installment: 0, remaining: 0 };
    const m = UI.formModal({
      title: isNew ? 'Novo financiamento ou dívida' : 'Editar',
      fields: [
        { name: 'type', label: 'Tipo', type: 'select', value: d.type, half: true, options: Object.entries(DEBT_TYPES).map(([k, v]) => ({ value: k, label: v })) },
        { name: 'institution', label: 'Instituição / credor', value: d.institution, half: true },
        { name: 'name', label: 'Descrição', value: d.name, required: true },
        { name: 'balance', label: 'Saldo devedor', type: 'money', value: d.balance, half: true },
        { name: 'installment', label: 'Parcela mensal', type: 'money', value: d.installment, half: true },
        { name: 'remaining', label: 'Parcelas restantes', type: 'number', value: d.remaining, half: true, min: 0 }
      ],
      extraFooter: isNew ? '' : delBtn,
      onSubmit(v) { if (isNew) S.state.debts.push({ id: U.uid(), ...v }); else Object.assign(dbt, v); S.save(); UI.toast('Salvo'); }
    });
    if (!isNew) withDelete(m, d.name, () => { S.state.debts = S.state.debts.filter((x) => x !== dbt); });
  }
})();
