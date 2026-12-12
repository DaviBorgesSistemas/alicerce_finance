/* Início: nota de saúde financeira */
window.PAGES = window.PAGES || {};
(function () {
  const PILLARS = [
    { key: 'org', label: 'Organização financeira', color: 'var(--orange)' },
    { key: 'pat', label: 'Meu patrimônio', color: 'var(--blue)' },
    { key: 'lib', label: 'Liberdade financeira', color: 'var(--amber)' },
    { key: 'ges', label: 'Gestão de ativos', color: 'var(--neg)' }
  ];
  let active = 'org';

  PAGES.home = {
    render(view) {
      const sc = S.scores();
      const ym = U.ym(S.TODAY);
      const sum = S.monthSummary(ym);
      const p = PILLARS.find((x) => x.key === active);
      const ps = sc[active];
      const z = S.zone(ps.score);

      const msgIcon = { good: ['check', 'var(--blue)'], warn: ['alert', 'var(--amber)'], bad: ['alert', 'var(--neg)'] };

      view.innerHTML = `
        <div class="card">
          <div class="home-hero">${UI.gauge(sc.total)}</div>
          <div class="pillar-tabs seg" role="tablist">
            ${PILLARS.map((x) => `<button role="tab" class="${x.key === active ? 'active' : ''} ${sc[x.key].msgs.some((m) => m.level !== 'good') ? 'flag' : ''}" data-p="${x.key}"><span class="dot" style="background:${x.color}"></span>${x.label}</button>`).join('')}
          </div>
          <div class="pillar">
            ${UI.ring(ps.score, p.color)}
            <h3>${z.label}</h3>
          </div>
          <div>
            ${ps.msgs.map((m) => `
              <div class="msg">
                <span class="bubble" style="--c:${msgIcon[m.level][1]}">${icon(msgIcon[m.level][0])}</span>
                <p>${m.text}</p>
                ${m.action ? `<a href="${m.href}">${m.action}</a>` : ''}
              </div>`).join('')}
          </div>
        </div>

        <div class="quick">
          <div class="card"><small>Entradas em ${U.MONTHS[+ym.slice(5) - 1].toLowerCase()}</small><div class="v pos">${U.money(sum.inc)}</div></div>
          <div class="card"><small>Saídas em ${U.MONTHS[+ym.slice(5) - 1].toLowerCase()}</small><div class="v neg">${U.money(sum.out)}</div></div>
          <div class="card feature"><small>Saldo nas contas</small><div class="v">${U.money(S.availableBalance())}</div></div>
          <div class="card"><small>Investimentos</small><div class="v">${U.money(S.totalInvestments())}</div></div>
        </div>`;

      view.querySelectorAll('[data-p]').forEach((b) => b.addEventListener('click', () => { active = b.dataset.p; PAGES.home.render(view); }));
    }
  };
})();
