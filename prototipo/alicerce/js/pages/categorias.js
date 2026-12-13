/* Categorias: gerenciamento de classificações e categorias */
window.PAGES = window.PAGES || {};
(function () {
  const ICON_CHOICES = ['money', 'moneyBag', 'house', 'beach', 'car', 'cart', 'utensils', 'burger', 'shirt', 'gift', 'tv', 'dumbbell', 'masks', 'plane', 'heart', 'stethoscope', 'scissors', 'paw', 'users', 'baby', 'grad', 'scale', 'hanger', 'briefcase', 'userTie', 'shieldCheck', 'landmark', 'card', 'receipt', 'monitor', 'building', 'paperclip', 'megaphone', 'laptop', 'walk', 'church', 'handHeart', 'trending', 'transfer', 'handCoin', 'box', 'star', 'calendar', 'sparkles'];
  const KIND_LABEL = { income: 'Entrada', expense: 'Saída', neutral: 'Neutra (não conta)', invest: 'Investimento' };

  PAGES.categorias = {
    render(view) {
      const counts = {};
      S.state.transactions.forEach((t) => { if (t.categoryId) counts[t.categoryId] = (counts[t.categoryId] || 0) + 1; });

      view.innerHTML = `
        <p class="muted" style="margin:0 0 16px;max-width:720px">As classificações agrupam categorias no plano e nos relatórios. Lançamentos em <b>Classificação neutra</b> (faturas, transferências entre contas, resgates) não entram em entradas e saídas.</p>
        <div class="grid grid-2" style="align-items:start">
          ${S.state.groups.map((g) => {
            const cats = S.state.categories.filter((c) => c.group === g.id);
            return `<div class="card">
              <div class="card-head"><span class="bubble sm" style="--c:${g.color}">${icon('tags')}</span><h3>${U.esc(g.name)} <small class="muted" style="font-weight:400">· ${KIND_LABEL[g.kind]}</small></h3>
                <button class="icon-btn" data-group="${g.id}" title="Editar classificação" aria-label="Editar classificação">${icon('edit')}</button><button class="btn btn-outline btn-sm" data-add="${g.id}">${icon('plus')} Categoria</button></div>
              ${cats.map((c) => `
                <div class="list-row" data-cat="${c.id}" style="padding:9px 0">
                  ${UI.catBubble(c.id, 'sm')}
                  <div class="grow"><b style="font-weight:500">${U.esc(c.name)}</b>${c.desc ? `<small class="truncate">${U.esc(c.desc)}</small>` : ''}</div>
                  <small class="muted">${counts[c.id] || 0} lanç.</small>
                  <button class="icon-btn" data-act="edit" aria-label="Editar">${icon('edit')}</button>
                </div>`).join('') || '<p class="muted" style="margin:0">Nenhuma categoria.</p>'}
            </div>`;
          }).join('')}
        </div>`;

      view.onclick = (e) => {
        const add = e.target.closest('[data-add]'); if (add) return catForm(null, add.dataset.add);
        const gr = e.target.closest('[data-group]'); if (gr) return groupForm(S.group(gr.dataset.group));
        const b = e.target.closest('[data-act="edit"]'); if (b) return catForm(S.cat(b.closest('[data-cat]').dataset.cat));
      };
    }
  };

  /** Nome e cor da classificação. O tipo (entrada, saída, neutra) é fixo porque os cálculos dependem dele. */
  function groupForm(g) {
    const def = DATA.GROUPS.find((x) => x.id === g.id);
    UI.formModal({
      title: 'Editar classificação', size: 'sm',
      fields: [
        { name: 'name', label: 'Nome', value: g.name, required: true },
        { name: 'color', label: 'Cor', type: 'color', value: g.color, half: true },
        { name: 'kind', label: 'Tipo (fixo)', type: 'select', value: g.kind, half: true, options: [{ value: g.kind, label: KIND_LABEL[g.kind] }] }
      ],
      extraFooter: def && (def.name !== g.name || def.color !== g.color) ? '<button class="btn btn-ghost" type="button" data-restore>Restaurar padrão</button>' : '',
      onSubmit(v) { g.name = v.name.trim(); g.color = v.color; S.save(); UI.toast('Classificação atualizada'); }
    }).el.querySelector('[data-restore]')?.addEventListener('click', (e) => {
      g.name = def.name; g.color = def.color; S.save(); UI.toast('Classificação restaurada');
      e.target.closest('.modal-backdrop').querySelector('[data-close]').click();
    });
  }

  function catForm(c, groupId) {
    const isNew = !c;
    const d = c || { name: '', desc: '', icon: 'box', group: groupId };
    let chosen = d.icon;
    const used = c ? S.state.transactions.filter((t) => t.categoryId === c.id).length : 0;
    const m = UI.openModal({
      title: isNew ? 'Nova categoria' : 'Editar categoria',
      body: `
        <form class="form-grid" data-form>
          <div class="field half"><label>Nome <i class="req">*</i></label><input name="name" value="${U.esc(d.name)}"><small class="err">Informe o nome</small></div>
          <div class="field half"><label>Classificação</label><select name="group">${S.state.groups.map((g) => `<option value="${g.id}" ${g.id === d.group ? 'selected' : ''}>${U.esc(g.name)}</option>`).join('')}</select></div>
          <div class="field"><label>Descrição / subcategorias</label><input name="desc" value="${U.esc(d.desc)}" placeholder="Ex.: Água, energia, internet"></div>
          <div class="field"><label>Ícone</label><div class="chips" data-icons style="margin:0">${ICON_CHOICES.map((n) => `<button type="button" class="chip ${n === chosen ? 'active' : ''}" data-icon="${n}" style="width:42px;padding:0;justify-content:center" aria-label="${n}">${icon(n)}</button>`).join('')}</div></div>
        </form>`,
      footer: `${!isNew ? `<button class="btn btn-ghost" data-del style="color:var(--neg)">${icon('trash')} Excluir</button>` : ''}<span class="spacer"></span><button class="btn btn-ghost" data-close>Cancelar</button><button class="btn btn-primary" data-save>Salvar</button>`,
      onMount(el, api) {
        el.querySelector('[data-icons]').addEventListener('click', (e) => {
          const b = e.target.closest('[data-icon]'); if (!b) return;
          chosen = b.dataset.icon; el.querySelectorAll('[data-icon]').forEach((x) => x.classList.toggle('active', x === b));
        });
        el.querySelector('[data-save]').addEventListener('click', () => {
          const f = el.querySelector('[data-form]').elements;
          const name = f.name.value.trim();
          f.name.closest('.field').classList.toggle('invalid', !name);
          if (!name) return;
          const v = { name, group: f.group.value, desc: f.desc.value.trim(), icon: chosen };
          if (isNew) S.state.categories.push({ id: 'c_' + U.uid(), ...v }); else Object.assign(c, v);
          api.close(); S.save(); UI.toast('Categoria salva');
        });
        el.querySelector('[data-del]')?.addEventListener('click', async () => {
          if (await UI.confirmDialog(`Excluir a categoria <b>${U.esc(c.name)}</b>?${used ? `<br><small class="muted">${used} lançamentos ficarão sem categoria.</small>` : ''}`)) {
            S.state.transactions.forEach((t) => { if (t.categoryId === c.id) t.categoryId = null; });
            delete S.state.plan[c.id];
            S.state.categories = S.state.categories.filter((x) => x !== c);
            api.close(); S.save(); UI.toast('Categoria excluída');
          }
        });
      }
    });
    return m;
  }
})();
