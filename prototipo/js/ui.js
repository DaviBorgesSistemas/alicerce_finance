/* Componentes de interface reutilizáveis */
(function () {
  const $ = (sel, root = document) => root.querySelector(sel);
  const $$ = (sel, root = document) => Array.from(root.querySelectorAll(sel));

  /* ---------- Modal ---------- */
  const stack = [];
  function openModal({ title, body, footer, size = 'md', onMount, onClose }) {
    const root = $('#modal-root');
    const wrap = document.createElement('div');
    wrap.className = 'modal-backdrop';
    wrap.innerHTML = `
      <div class="modal modal-${size}" role="dialog" aria-modal="true" aria-label="${U.esc(title)}">
        <div class="modal-head">
          <h2>${U.esc(title)}</h2>
          <button class="icon-btn" data-close aria-label="Fechar">${icon('x')}</button>
        </div>
        <div class="modal-body">${body}</div>
        ${footer ? `<div class="modal-foot">${footer}</div>` : ''}
      </div>`;
    root.appendChild(wrap);
    const api = {
      el: wrap.querySelector('.modal'),
      close() {
        wrap.classList.add('closing');
        setTimeout(() => wrap.remove(), 140);
        const i = stack.indexOf(api); if (i >= 0) stack.splice(i, 1);
        onClose && onClose();
      }
    };
    stack.push(api);
    wrap.addEventListener('mousedown', (e) => { if (e.target === wrap) api.close(); });
    wrap.addEventListener('click', (e) => { if (e.target.closest('[data-close]')) api.close(); });
    requestAnimationFrame(() => wrap.classList.add('open'));
    onMount && onMount(api.el, api);
    const first = api.el.querySelector('input:not([type=checkbox]), select, textarea');
    if (first) setTimeout(() => first.focus(), 50);
    return api;
  }
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape' && stack.length) stack[stack.length - 1].close(); });

  function confirmDialog(message, { okText = 'Excluir', danger = true } = {}) {
    return new Promise((resolve) => {
      let done = false;
      const m = openModal({
        title: 'Confirmar', size: 'sm',
        body: `<p class="confirm-text">${message}</p>`,
        footer: `<button class="btn btn-ghost" data-close>Cancelar</button><button class="btn ${danger ? 'btn-danger' : 'btn-primary'}" data-ok>${okText}</button>`,
        onMount: (el, api) => el.querySelector('[data-ok]').addEventListener('click', () => { done = true; resolve(true); api.close(); }),
        onClose: () => { if (!done) resolve(false); }
      });
      return m;
    });
  }

  /* ---------- Toast ---------- */
  function toast(msg, kind = 'ok') {
    const t = document.createElement('div');
    t.className = 'toast toast-' + kind;
    t.innerHTML = icon(kind === 'ok' ? 'check' : 'alert') + '<span>' + U.esc(msg) + '</span>';
    $('#toast-root').appendChild(t);
    requestAnimationFrame(() => t.classList.add('show'));
    setTimeout(() => { t.classList.remove('show'); setTimeout(() => t.remove(), 250); }, 2600);
  }

  /* ---------- Peças visuais ---------- */
  function catBubble(catId, size = '') {
    const c = S.cat(catId);
    if (!c) return `<span class="bubble bubble-empty ${size}" title="Sem categoria">${icon('plus')}</span>`;
    const g = S.group(c.group);
    return `<span class="bubble ${size}" style="--c:${g.color}" title="${U.esc(c.name)}">${icon(c.icon)}</span>`;
  }

  function bankBadge(color, initials, size = '') {
    return `<span class="bank ${size}" style="background:${color}">${U.esc(initials)}</span>`;
  }

  function payBadge(paymentId) {
    const p = S.paymentLabel(paymentId);
    const mark = p.kind === 'card'
      ? `<span class="card-chip" style="background:${p.color}"></span>`
      : bankBadge(p.color, p.initials, 'sm');
    return `<span class="pay">${mark}<span class="truncate">${U.esc(p.label)}</span></span>`;
  }

  /** Barra de progresso com marcador de meta opcional */
  function progress(value, max, { color = 'var(--accent)', marker = null, over = false } = {}) {
    const pct = max > 0 ? U.clamp(value / max, 0, 1) * 100 : (value > 0 ? 100 : 0);
    const m = marker != null && max > 0 ? `<span class="pbar-marker" style="left:${U.clamp(marker / max, 0, 1) * 100}%"></span>` : '';
    return `<div class="pbar ${over ? 'over' : ''}"><span class="pbar-fill" style="width:${pct}%;background:${color}"></span>${m}</div>`;
  }

  /** Velocímetro semicircular com 5 faixas */
  function gauge(score) {
    const cx = 160, cy = 160, r = 130, w = 22;
    const bands = [['var(--neg)', 0, 25], ['var(--orange)', 25, 45], ['var(--amber)', 45, 65], ['var(--pos)', 65, 85], ['var(--blue)', 85, 100]];
    const pt = (v, rad) => { const a = Math.PI * (1 - v / 100); return [cx + rad * Math.cos(a), cy - rad * Math.sin(a)]; };
    const arcs = bands.map(([col, a, b]) => {
      const [x1, y1] = pt(a + 0.6, r), [x2, y2] = pt(b - 0.6, r);
      return `<path d="M${x1} ${y1} A${r} ${r} 0 0 1 ${x2} ${y2}" stroke="${col}" stroke-width="${w}" fill="none" stroke-linecap="butt"/>`;
    }).join('');
    const [nx, ny] = pt(score, r);
    const z = S.zone(score);
    return `<svg class="gauge" viewBox="0 0 320 190" role="img" aria-label="Nota ${score} de 100, ${z.label}">
      ${arcs}
      <circle cx="${nx}" cy="${ny}" r="13" fill="var(--surface)" stroke="var(--ink)" stroke-width="3"/>
      <text x="160" y="140" text-anchor="middle" class="gauge-num">${score}</text>
      <text x="160" y="176" text-anchor="middle" class="gauge-label">${z.label}</text>
    </svg>`;
  }

  /** Anel pequeno com nota (0–100) */
  function ring(score, color) {
    const r = 34, c = Math.PI * r * 1.5; // 270°
    const off = c * (1 - score / 100);
    return `<svg class="ring" viewBox="0 0 90 90" role="img" aria-label="${score} de 100">
      <g transform="rotate(135 45 45)">
        <circle cx="45" cy="45" r="${r}" fill="none" stroke="var(--line)" stroke-width="7" stroke-dasharray="${c} 999" stroke-linecap="round"/>
        <circle cx="45" cy="45" r="${r}" fill="none" stroke="${color}" stroke-width="7" stroke-dasharray="${c} 999" stroke-dashoffset="${off}" stroke-linecap="round"/>
      </g>
      <text x="45" y="47" text-anchor="middle" class="ring-num">${score}</text>
      <text x="45" y="64" text-anchor="middle" class="ring-sub">de 100</text>
    </svg>`;
  }

  /** Rosca (donut) */
  function donut(items, { size = 200, thickness = 34, center = '' } = {}) {
    const total = U.sum(items, (i) => i.value);
    const r = (size - thickness) / 2, cx = size / 2, C = 2 * Math.PI * r;
    let acc = 0;
    const segs = total ? items.map((it) => {
      const len = (it.value / total) * C;
      const s = `<circle cx="${cx}" cy="${cx}" r="${r}" fill="none" stroke="${it.color}" stroke-width="${thickness}" stroke-dasharray="${Math.max(0, len - 1.5)} ${C}" stroke-dashoffset="${-acc}"><title>${U.esc(it.label)}: ${U.money(it.value)}</title></circle>`;
      acc += len; return s;
    }).join('') : `<circle cx="${cx}" cy="${cx}" r="${r}" fill="none" stroke="var(--line)" stroke-width="${thickness}"/>`;
    return `<svg class="donut" viewBox="0 0 ${size} ${size}" width="${size}" height="${size}"><g transform="rotate(-90 ${cx} ${cx})">${segs}</g>${center}</svg>`;
  }

  /* ---------- Seletor de categoria ---------- */
  function pickCategory({ current = null, onPick, allowNone = true }) {
    const groups = S.state.groups;
    let active = current ? (S.cat(current) || {}).group : groups[0].id;
    let query = '';
    const m = openModal({
      title: 'Selecione uma categoria', size: 'md',
      body: `
        <label class="search-field">${icon('search')}<input type="search" placeholder="Digite o nome da categoria" data-q></label>
        <div class="chips" data-groups>${groups.map((g) => `<button class="chip" data-g="${g.id}"><i style="background:${g.color}"></i>${U.esc(g.name)}</button>`).join('')}</div>
        <div class="cat-list" data-list></div>`,
      onMount(el, api) {
        const list = el.querySelector('[data-list]');
        const render = () => {
          el.querySelectorAll('[data-g]').forEach((b) => b.classList.toggle('active', !query && b.dataset.g === active));
          const q = query.trim().toLowerCase();
          let cats = S.state.categories.filter((c) => q ? (c.name + ' ' + c.desc).toLowerCase().includes(q) : c.group === active);
          list.innerHTML = cats.map((c) => `
            <button class="cat-item ${c.id === current ? 'selected' : ''}" data-id="${c.id}">
              ${catBubble(c.id)}
              <span><b>${U.esc(c.name)}</b>${c.desc ? `<small>${U.esc(c.desc)}</small>` : ''}${q ? `<small class="muted">${U.esc(S.group(c.group).name)}</small>` : ''}</span>
            </button>`).join('') +
            (allowNone && !q ? `<button class="cat-item" data-id=""><span class="bubble bubble-empty">${icon('plus')}</span><span><b>Sem classificação</b></span></button>` : '') +
            (!cats.length ? '<p class="empty-inline">Nenhuma categoria encontrada.</p>' : '');
        };
        el.querySelector('[data-groups]').addEventListener('click', (e) => { const b = e.target.closest('[data-g]'); if (b) { active = b.dataset.g; query = ''; el.querySelector('[data-q]').value = ''; render(); } });
        el.querySelector('[data-q]').addEventListener('input', (e) => { query = e.target.value; render(); });
        list.addEventListener('click', (e) => { const b = e.target.closest('[data-id]'); if (b) { onPick(b.dataset.id || null); api.close(); } });
        render();
      }
    });
    return m;
  }

  /* ---------- Formulário genérico ---------- */
  /** fields: [{name,label,type:'text'|'money'|'number'|'date'|'select'|'textarea', options:[{value,label}], value, required, half}] */
  function formModal({ title, fields, submitText = 'Salvar', onSubmit, extraFooter = '', size = 'md' }) {
    const body = `<form class="form-grid" data-form novalidate>${fields.map(fieldHTML).join('')}</form>`;
    return openModal({
      title, size, body,
      footer: `${extraFooter}<span class="spacer"></span><button class="btn btn-ghost" data-close type="button">Cancelar</button><button class="btn btn-primary" data-submit type="button">${submitText}</button>`,
      onMount(el, api) {
        el.querySelectorAll('input[data-money]').forEach((i) => U.maskMoney(i));
        const form = el.querySelector('[data-form]');
        const submit = () => {
          const values = {};
          let ok = true;
          fields.forEach((f) => {
            const input = form.elements[f.name];
            let v = input.type === 'checkbox' ? input.checked : input.value;
            if (f.type === 'money') v = U.parse(v);
            if (f.type === 'number') v = Number(v);
            const empty = f.type === 'money' ? false : (v === '' || v == null);
            input.closest('.field').classList.toggle('invalid', !!(f.required && empty));
            if (f.required && empty) ok = false;
            values[f.name] = v;
          });
          if (!ok) return;
          if (onSubmit(values, api) !== false) api.close();
        };
        el.querySelector('[data-submit]').addEventListener('click', submit);
        form.addEventListener('submit', (e) => { e.preventDefault(); submit(); });
        form.addEventListener('keydown', (e) => { if (e.key === 'Enter' && e.target.tagName !== 'TEXTAREA') { e.preventDefault(); submit(); } });
      }
    });
  }

  function fieldHTML(f) {
    const id = 'f_' + f.name + '_' + U.uid();
    const v = f.value ?? '';
    let control;
    if (f.type === 'select') {
      control = `<select id="${id}" name="${f.name}">${f.options.map((o) => `<option value="${U.esc(o.value)}" ${String(o.value) === String(v) ? 'selected' : ''}>${U.esc(o.label)}</option>`).join('')}</select>`;
    } else if (f.type === 'textarea') {
      control = `<textarea id="${id}" name="${f.name}" rows="3">${U.esc(v)}</textarea>`;
    } else if (f.type === 'money') {
      control = `<input id="${id}" name="${f.name}" data-money inputmode="numeric" value="${U.moneyInputValue(v)}">`;
    } else if (f.type === 'checkbox') {
      control = `<label class="switch"><input type="checkbox" id="${id}" name="${f.name}" ${v ? 'checked' : ''}><span></span></label>`;
    } else {
      control = `<input id="${id}" name="${f.name}" type="${f.type || 'text'}" value="${U.esc(v)}" ${f.min != null ? `min="${f.min}"` : ''} ${f.max != null ? `max="${f.max}"` : ''} ${f.step ? `step="${f.step}"` : ''} placeholder="${U.esc(f.placeholder || '')}">`;
    }
    return `<div class="field ${f.half ? 'half' : ''}"><label for="${id}">${U.esc(f.label)}${f.required ? ' <i class="req">*</i>' : ''}</label>${control}${f.hint ? `<small class="hint">${U.esc(f.hint)}</small>` : ''}<small class="err">Campo obrigatório</small></div>`;
  }

  function emptyState(iconName, text, actionHTML = '') {
    return `<div class="empty">${icon(iconName)}<p>${text}</p>${actionHTML}</div>`;
  }

  window.UI = { $, $$, openModal, confirmDialog, toast, catBubble, bankBadge, payBadge, progress, gauge, ring, donut, pickCategory, formModal, emptyState };
})();
