/* Utilitários gerais */
(function () {
  const brl = new Intl.NumberFormat('pt-BR', { style: 'currency', currency: 'BRL' });
  const brl0 = new Intl.NumberFormat('pt-BR', { style: 'currency', currency: 'BRL', maximumFractionDigits: 0 });
  const num = new Intl.NumberFormat('pt-BR', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
  const MONTHS = ['Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho', 'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro'];

  const U = {
    MONTHS,
    money: (v) => brl.format(Number(v) || 0),
    money0: (v) => brl0.format(Number(v) || 0),
    num: (v) => num.format(Number(v) || 0),
    /** Valor com sinal para extratos: "+ R$ 10,00" / "− R$ 10,00" */
    signed: (v) => (v > 0 ? '+ ' : v < 0 ? '− ' : '') + brl.format(Math.abs(v)),
    pct: (v, d = 1) => (Number.isFinite(v) ? (v * 100).toFixed(d).replace('.', ',') : '0') + '%',
    /** Converte "R$ 1.234,56" ou "1234.56" em número */
    parse: (s) => {
      if (typeof s === 'number') return s;
      if (!s) return 0;
      let t = String(s).replace(/[^\d,.-]/g, '');
      if (t.includes(',')) t = t.replace(/\./g, '').replace(',', '.');
      const n = parseFloat(t);
      return Number.isFinite(n) ? n : 0;
    },
    uid: () => Math.random().toString(36).slice(2, 10),
    esc: (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c])),
    clamp: (v, a, b) => Math.min(b, Math.max(a, v)),
    sum: (arr, f) => arr.reduce((s, x) => s + (f ? f(x) : x), 0),
    groupBy: (arr, f) => arr.reduce((m, x) => { const k = f(x); (m[k] = m[k] || []).push(x); return m; }, {}),

    /* Datas no formato ISO "AAAA-MM-DD" (sem fuso) */
    today: () => {
      const d = new Date();
      return d.getFullYear() + '-' + String(d.getMonth() + 1).padStart(2, '0') + '-' + String(d.getDate()).padStart(2, '0');
    },
    ym: (iso) => iso.slice(0, 7),
    ymLabel: (ym) => { const [y, m] = ym.split('-').map(Number); return MONTHS[m - 1] + ' de ' + y; },
    ymShift: (ym, delta) => {
      let [y, m] = ym.split('-').map(Number);
      m += delta;
      while (m < 1) { m += 12; y--; }
      while (m > 12) { m -= 12; y++; }
      return y + '-' + String(m).padStart(2, '0');
    },
    /** Soma dias a uma data ISO */
    addDays: (iso, n) => {
      const [y, m, d] = iso.split('-').map(Number);
      const dt = new Date(y, m - 1, d + n);
      return dt.getFullYear() + '-' + String(dt.getMonth() + 1).padStart(2, '0') + '-' + String(dt.getDate()).padStart(2, '0');
    },
    /** Dias de a até b (b - a) */
    daysBetween: (a, b) => {
      const p = (s) => { const [y, m, d] = s.split('-').map(Number); return Date.UTC(y, m - 1, d); };
      return Math.round((p(b) - p(a)) / 86400000);
    },
    /** Data ISO num dia do mês, limitada ao último dia */
    ymDay: (ym, day) => {
      const last = new Date(+ym.slice(0, 4), +ym.slice(5, 7), 0).getDate();
      return ym + '-' + String(Math.min(Math.max(1, day), last)).padStart(2, '0');
    },
    weekday: (iso) => ['dom', 'seg', 'ter', 'qua', 'qui', 'sex', 'sáb'][new Date(+iso.slice(0, 4), +iso.slice(5, 7) - 1, +iso.slice(8)).getDay()],
    /** CSV com ponto e vírgula e BOM (abre direto no Excel em pt-BR) */
    downloadCSV: (filename, rows) => {
      const cell = (v) => { const s = String(v ?? ''); return /[;"\n]/.test(s) ? '"' + s.replace(/"/g, '""') + '"' : s; };
      const text = '﻿' + rows.map((r) => r.map(cell).join(';')).join('\r\n');
      const a = document.createElement('a');
      a.href = URL.createObjectURL(new Blob([text], { type: 'text/csv;charset=utf-8' }));
      a.download = filename; a.click();
      setTimeout(() => URL.revokeObjectURL(a.href), 1000);
    },
    csvNum: (v) => (Number(v) || 0).toFixed(2).replace('.', ','),
    dateBR: (iso) => { if (!iso) return '—'; const [y, m, d] = iso.split('-'); return d + '/' + m + '/' + y.slice(2); },
    dateLong: (iso) => { if (!iso) return '—'; const [y, m, d] = iso.split('-'); return d + '.' + m + '.' + y; },

    /** Máscara de moeda para inputs: chame U.maskMoney(inputEl) */
    maskMoney: (input) => {
      const fmt = () => {
        const digits = input.value.replace(/\D/g, '');
        const v = (parseInt(digits || '0', 10) / 100);
        input.value = 'R$ ' + num.format(v);
      };
      input.addEventListener('input', fmt);
      if (input.value !== '') fmt();
    },
    moneyInputValue: (v) => 'R$ ' + num.format(Math.abs(Number(v) || 0)),

    debounce: (fn, ms = 200) => { let t; return (...a) => { clearTimeout(t); t = setTimeout(() => fn(...a), ms); }; }
  };

  window.U = U;
})();
