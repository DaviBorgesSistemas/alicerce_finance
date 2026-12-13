/* Classificações, categorias padrão e dados de exemplo */
(function () {
  /** Classificações (grupos). kind: income | expense | neutral | invest */
  const GROUPS = [
    { id: 'renda', name: 'Renda', color: '#3aa76d', kind: 'income' },
    { id: 'obrig', name: 'Despesas obrigatórias', color: '#2f6aa3', kind: 'expense' },
    { id: 'naoobrig', name: 'Despesas não obrigatórias', color: '#c25a1e', kind: 'expense' },
    { id: 'dizimo', name: 'Dízimo e ofertas', color: '#8a6d4f', kind: 'expense' },
    { id: 'empresa', name: 'Empresa e autônomo', color: '#4b2d8f', kind: 'expense' },
    { id: 'financ', name: 'Financiamentos', color: '#e0a526', kind: 'expense' },
    { id: 'dividas', name: 'Dívidas', color: '#b03a5b', kind: 'expense' },
    { id: 'projetos', name: 'Projetos', color: '#7aa84a', kind: 'expense' },
    { id: 'invest', name: 'Investimentos', color: '#2a9d9a', kind: 'invest' },
    { id: 'neutra', name: 'Classificação neutra', color: '#9a9a9a', kind: 'neutral' }
  ];
  // Cores do tema anterior: usadas para atualizar dados já salvos no navegador
  const LEGACY_GROUP_COLORS = [{ renda: '#2f9e6e', obrig: '#3d74c0', naoobrig: '#d06a2a', dizimo: '#8a6d4f', empresa: '#6a4cc0', financ: '#d9a61c', dividas: '#b0609a', projetos: '#7f9a2e', invest: '#25939a', neutra: '#8b918e' }, { renda: '#8cc63f', obrig: '#1f6150', naoobrig: '#e2833a', dizimo: '#9a7b5a', empresa: '#5b63c9', financ: '#e2ad16', dividas: '#c2577a', projetos: '#5aa469', invest: '#2a9d8f', neutra: '#9aa39e' }];

  const c = (id, group, name, icon, desc) => ({ id, group, name, icon, desc: desc || '' });

  const CATEGORIES = [
    // Renda
    c('renda', 'renda', 'Renda', 'money', 'Salário, VA/VR/VT, comissões, bônus'),
    c('renda_conj', 'renda', 'Renda cônjuge', 'money', 'Salário, VA/VR/VT, comissões, bônus'),
    c('renda_outras', 'renda', 'Outras fontes de renda', 'moneyBag', 'Aluguel, rendimentos, etc'),
    // Obrigatórias
    c('alimentacao', 'obrig', 'Alimentação', 'utensils', 'Dia a dia, marmitas'),
    c('casa', 'obrig', 'Casa', 'house', 'Água, energia, gás, internet, TV, telefone, condomínio'),
    c('veraneio', 'obrig', 'Casa de veraneio', 'beach', 'Água, energia, gás, internet, manutenção'),
    c('cuidados', 'obrig', 'Cuidados pessoais', 'scissors', 'Estética, salão de beleza, barbeiro'),
    c('medicas', 'obrig', 'Despesas médicas', 'stethoscope', 'Consultas, dentista, plano de saúde, psicólogo'),
    c('educacao', 'obrig', 'Educação', 'grad', 'Cursos, livros, idiomas, conteúdo'),
    c('filhos', 'obrig', 'Filhos e família', 'users', 'Creche, mesada, auxílio, brinquedos'),
    c('impostos', 'obrig', 'Impostos e taxas', 'scale', 'IPVA, IPTU, IR'),
    c('mercado', 'obrig', 'Mercado', 'cart', 'Padaria, feira, supermercado, açougue'),
    c('pets', 'obrig', 'Pets', 'paw', 'Banho, ração, veterinário'),
    c('prestadores', 'obrig', 'Prestadores de serviço', 'hanger', 'Diarista, babá'),
    c('profissional', 'obrig', 'Profissional', 'briefcase', 'Ferramentas de trabalho, CREA, anuidades'),
    c('saude', 'obrig', 'Saúde', 'heart', 'Remédios, tratamentos, fisioterapia'),
    c('seguros', 'obrig', 'Seguros', 'shieldCheck', 'Auto, vida, residencial'),
    c('servfin', 'obrig', 'Serviços financeiros', 'userTie', 'Mentor, planejador, contador'),
    c('transporte', 'obrig', 'Transporte', 'car', 'Combustível, metrô, ônibus, aplicativo'),
    // Não obrigatórias
    c('assinaturas', 'naoobrig', 'Assinaturas e serviços', 'tv', 'Netflix, Spotify, Amazon Prime'),
    c('compras', 'naoobrig', 'Compras', 'gift', 'Eletrônicos, itens pessoais, compras internet'),
    c('esportes', 'naoobrig', 'Esportes', 'dumbbell', 'Academia, aulas, equipamentos'),
    c('lazer', 'naoobrig', 'Lazer', 'masks', 'Cinema, eventos, shows, hobbies'),
    c('outros_nao', 'naoobrig', 'Outros', 'box', ''),
    c('presentes', 'naoobrig', 'Presentes e doações', 'gift', ''),
    c('restaurantes', 'naoobrig', 'Restaurantes', 'burger', 'Lazer, confraternizações, delivery'),
    c('roupas', 'naoobrig', 'Roupas e acessórios', 'shirt', ''),
    c('tarifas', 'naoobrig', 'Tarifas bancárias', 'landmark', 'Cesta de serviço, anuidade de cartão'),
    c('viagens', 'naoobrig', 'Viagens', 'plane', 'Passagem, hospedagem, turismo'),
    // Dízimo
    c('dizimo', 'dizimo', 'Dízimo', 'church', 'Dízimo mensal'),
    c('ofertas', 'dizimo', 'Ofertas', 'handHeart', 'Ofertas e contribuições'),
    // Empresa
    c('emp_colab', 'empresa', 'Colaboradores', 'users', 'Salário, vale transporte, etc'),
    c('emp_ferr', 'empresa', 'Ferramentas', 'monitor', 'Office, PDV, ERP, CRM'),
    c('emp_infra', 'empresa', 'Infraestrutura', 'building', 'Aluguel, equipamentos, frota'),
    c('emp_insumos', 'empresa', 'Insumos e outros', 'paperclip', 'Materiais de escritório, café, limpeza'),
    c('emp_mkt', 'empresa', 'Marketing', 'megaphone', 'Agência, tráfego pago, divulgação'),
    c('emp_pag', 'empresa', 'Meios de pagamento', 'receipt', 'Máquinas de cartão, custos de recebimento'),
    c('emp_prest', 'empresa', 'Prestadores de serviço', 'userTie', 'Contabilidade, jurídico, limpeza'),
    c('emp_taxas', 'empresa', 'Taxas e impostos', 'scale', 'DAS, ISS, taxas'),
    // Financiamentos
    c('fin_imovel', 'financ', 'Financiamento imobiliário', 'house', ''),
    c('fin_veiculo', 'financ', 'Financiamento veículo', 'car', ''),
    // Dívidas
    c('dividas', 'dividas', 'Dívidas e empréstimos', 'receipt', 'Empréstimos, cheque especial, acordos'),
    // Projetos
    c('proj_casa', 'projetos', 'Casa', 'house', ''),
    c('proj_educ', 'projetos', 'Educação', 'grad', ''),
    c('proj_eletr', 'projetos', 'Eletrônicos', 'laptop', ''),
    c('proj_familia', 'projetos', 'Família', 'users', ''),
    c('proj_hobby', 'projetos', 'Hobby', 'walk', ''),
    c('proj_outros', 'projetos', 'Outros', 'box', ''),
    c('proj_prof', 'projetos', 'Profissional', 'briefcase', ''),
    c('proj_saude', 'projetos', 'Saúde', 'heart', ''),
    c('proj_veiculo', 'projetos', 'Veículo', 'car', ''),
    c('proj_viagem', 'projetos', 'Viagem', 'plane', ''),
    // Investimentos
    c('aplicacao', 'invest', 'Aplicação em investimentos', 'trending', ''),
    // Neutra
    c('reembolsaveis', 'neutra', 'Despesas reembolsáveis', 'money', 'Viagens a trabalho, divisões de conta'),
    c('fatura', 'neutra', 'Pagamento fatura de cartão', 'card', 'Valor total ou parcial'),
    c('reembolsos', 'neutra', 'Reembolsos', 'handCoin', 'Viagens a trabalho, divisões de conta'),
    c('resgate', 'neutra', 'Resgate de investimentos', 'trending', ''),
    c('transf', 'neutra', 'Transferência de mesma titularidade', 'transfer', 'Entre contas da família')
  ];

  /* ---------- Dados de exemplo ---------- */
  const ACCOUNTS = [
    { id: 'nu_davi', bank: 'Nubank', owner: 'Davi', color: '#820ad1', initials: 'NU', checking: 0, updatedAt: '2026-12-10' },
    { id: 'nu_emp', bank: 'Nubank Empresas', owner: 'Davi', color: '#5b0a96', initials: 'NU', checking: 3318.39, updatedAt: '2026-12-10' },
    { id: 'nu_ana', bank: 'Nubank', owner: 'Ana', color: '#820ad1', initials: 'NU', checking: 124.05, updatedAt: '2026-12-10' },
    { id: 'c6_davi', bank: 'C6 Bank', owner: 'Davi', color: '#1f1f1f', initials: 'C6', checking: 0, updatedAt: '2026-12-11' },
    { id: 'sant_ana', bank: 'Santander', owner: 'Ana', color: '#e30613', initials: 'SA', checking: 0.01, updatedAt: '2026-12-10' },
    { id: 'rico_davi', bank: 'Rico Investimentos', owner: 'Davi', color: '#f2600c', initials: 'RI', checking: 0.06, updatedAt: '2026-12-10' }
  ];

  const CARDS = [
    { id: 'card_7772', name: 'Nubank Platinum', last4: '7772', owner: 'Davi', color: '#820ad1', limit: 8850, closingDay: 5, dueDay: 12 },
    { id: 'card_2541', name: 'Nubank Empresas', last4: '2541', owner: 'Davi', color: '#5b0a96', limit: 8800, closingDay: 5, dueDay: 12 },
    { id: 'card_3048', name: 'Nubank Gold', last4: '3048', owner: 'Ana', color: '#9b3fe0', limit: 6750, closingDay: 5, dueDay: 12 },
    { id: 'card_1122', name: 'C6 Platinum', last4: '1122', owner: 'Davi', color: '#2a2a2a', limit: 10000, closingDay: 3, dueDay: 10 }
  ];

  // Lançamentos recorrentes do mês (dia, categoria, estabelecimento, descrição, meio, valor, variação)
  const TEMPLATE = [
    [1, 'renda', 'Empresa', 'Salário Davi', 'nu_davi', 8000, 0],
    [5, 'renda_conj', 'Empregador', 'Salário Ana', 'sant_ana', 4632.95, 0],
    [15, 'renda_outras', 'Cliente PJ', 'Serviço prestado', 'nu_emp', 3500, 0.25],
    [1, 'dizimo', 'Igreja', 'Dízimo Ana', 'nu_ana', -464, 0],
    [2, 'filhos', 'Creche', 'Mensalidade Elisa', 'nu_davi', -2000, 0],
    [3, 'casa', 'TIM', 'Telefone Davi', 'card_7772', -47.99, 0],
    [3, 'casa', 'Saneamento', 'Água', 'nu_davi', -165.66, 0.15],
    [3, 'compras', 'C&A', 'Roupa Elisa', 'card_3048', -129.99, 0.4],
    [5, 'saude', 'Fisio de bebês', 'Fisioterapia Elisa', 'nu_ana', -270, 0],
    [5, 'restaurantes', 'Peixe na Rede', 'Almoço família', 'card_7772', -98.45, 0.4],
    [6, 'transporte', 'Posto Shell', 'Combustível', 'card_1122', -292.4, 0.2],
    [7, 'alimentacao', 'Marmitaria', 'Marmitas Davi', 'nu_davi', -420, 0],
    [8, 'mercado', 'Supermercado Bom Preço', 'Compra do mês', 'card_1122', -412.3, 0.2],
    [10, 'casa', 'Condomínio', 'Condomínio', 'nu_davi', -644.18, 0],
    [10, 'casa', 'Energia', 'Conta de luz', 'nu_davi', -203.56, 0.2],
    [10, 'casa', 'Provedor', 'Internet', 'card_7772', -134.9, 0],
    [11, 'saude', 'Fisio de bebês', 'Fisioterapia Elisa', 'nu_ana', -270, 0],
    [12, 'restaurantes', 'iFood', 'Delivery', 'card_3048', -48.82, 0.5],
    [12, 'fatura', 'Nubank', 'Fatura Nubank Gold', 'nu_ana', -1553.79, 0.2],
    [12, 'fatura', 'C6 Bank', 'Fatura C6', 'c6_davi', -1727.77, 0.2],
    [13, 'dizimo', 'Igreja', 'Dízimo Davi', 'nu_davi', -800, 0],
    [13, 'fatura', 'Nubank', 'Fatura Nubank Platinum', 'nu_davi', -2657.98, 0.2],
    [14, 'cuidados', 'Barbearia Nunes', 'Corte de cabelo', 'card_7772', -50, 0],
    [14, 'cuidados', 'Studio Kelly', 'Sobrancelha', 'card_3048', -60, 0],
    [14, 'pets', 'Pet shop', 'Banho', 'card_3048', -75, 0.3],
    [15, 'assinaturas', 'Netflix', 'Assinatura', 'card_7772', -52, 0],
    [15, 'assinaturas', 'Amazon', 'Prime', 'card_1122', -19.9, 0],
    [16, 'emp_ferr', 'Software', 'Licença ferramenta', 'card_2541', -118.4, 0],
    [18, 'mercado', 'Supermercado Bom Preço', 'Reposição', 'card_1122', -287.1, 0.3],
    [20, 'esportes', 'Academia', 'Mensalidade', 'card_7772', -199.9, 0],
    [22, 'transporte', 'Posto Shell', 'Combustível', 'card_1122', -150, 0.3],
    [24, 'mercado', 'Padaria', 'Pães e frios', 'card_7772', -45.8, 0.4],
    [27, 'seguros', 'Seguradora', 'Seguro auto', 'card_1122', -267, 0],
    [27, 'dividas', 'Empréstimo', 'Parcela empréstimo', 'nu_ana', -200.48, 0],
    [29, 'casa', 'TIM', 'Telefone Ana', 'card_3048', -91.05, 0],
    [30, 'fin_veiculo', 'Banco', 'Parcela do carro', 'nu_davi', -2087.56, 0],
    [30, 'presentes', 'Cacau Show', 'Presente', 'card_3048', -30, 0.5]
  ];

  // Pseudo-aleatório determinístico para variar valores entre meses
  function rand(seed) { const x = Math.sin(seed * 9301 + 49297) * 233280; return x - Math.floor(x); }

  function buildTransactions(todayIso) {
    const months = ['2026-10', '2026-11', '2026-12'];
    const tx = [];
    months.forEach((ym, mi) => {
      const lastDay = new Date(+ym.slice(0, 4), +ym.slice(5, 7), 0).getDate();
      TEMPLATE.forEach((t, i) => {
        const [day, cat, merchant, desc, pay, base, vary] = t;
        const date = ym + '-' + String(Math.min(day, lastDay)).padStart(2, '0');
        if (date > todayIso) return;
        const f = vary ? 1 + (rand(i * 31 + mi * 7) - 0.5) * 2 * vary : 1;
        tx.push({ id: 'seed' + mi + '_' + i, date, categoryId: cat, merchant, description: desc, payment: pay, tag: '', amount: Math.round(base * f * 100) / 100 });
      });
    });
    // Mês especial: novembro teve renovação de CNH e 13º
    tx.push({ id: 'x1', date: '2026-11-04', categoryId: 'outros_nao', merchant: 'Detran', description: 'Renovação CNH Ana', payment: 'nu_ana', tag: '', amount: -265 });
    tx.push({ id: 'x2', date: '2026-11-28', categoryId: 'renda_conj', merchant: 'Empregador', description: '13º salário (1ª parcela)', payment: 'sant_ana', tag: '13º', amount: 2374.04 });
    tx.push({ id: 'x3', date: '2026-10-18', categoryId: 'viagens', merchant: 'Pousada', description: 'Fim de semana', payment: 'card_7772', tag: 'Férias', amount: -680 });
    // Lançamentos ainda sem categoria (mês atual)
    tx.push({ id: 'u1', date: '2026-12-02', categoryId: null, merchant: '', description: 'PIX ENVIADO', payment: 'sant_ana', tag: '', amount: -72 });
    tx.push({ id: 'u2', date: '2026-12-04', categoryId: null, merchant: '', description: 'Transferência recebida', payment: 'nu_ana', tag: '', amount: 456 });
    tx.push({ id: 'u3', date: '2026-12-09', categoryId: null, merchant: 'Amazon', description: 'Compra online', payment: 'card_7772', tag: '', amount: -189.48 });
    tx.push({ id: 'u4', date: '2026-12-11', categoryId: null, merchant: '', description: 'PIX ENVIADO', payment: 'nu_davi', tag: '', amount: -104.04 });
    return tx.filter((t) => t.date <= todayIso);
  }

  // Média de gastos e metas mensais por categoria
  const PLAN = {
    renda: { avg: 8000, goal: 8000 }, renda_conj: { avg: 4200, goal: 4200 },
    filhos: { avg: 2600, goal: 2600 }, fin_veiculo: { avg: 2500, goal: 2500 },
    compras: { avg: 1660.41, goal: 350 }, mercado: { avg: 1200, goal: 1200 },
    presentes: { avg: 1200, goal: 200 }, casa: { avg: 1120, goal: 1120 },
    medicas: { avg: 1080, goal: 0 }, transporte: { avg: 943.66, goal: 600 },
    restaurantes: { avg: 845.93, goal: 250 }, roupas: { avg: 606.46, goal: 250 },
    saude: { avg: 522.45, goal: 600 }, alimentacao: { avg: 420, goal: 420 },
    servfin: { avg: 399.9, goal: 0 }, seguros: { avg: 350, goal: 350 },
    cuidados: { avg: 345, goal: 120 }, pets: { avg: 270, goal: 270 },
    esportes: { avg: 199.9, goal: 199.9 }, assinaturas: { avg: 187.76, goal: 71.9 },
    emp_ferr: { avg: 155, goal: 120 }, emp_taxas: { avg: 83, goal: 83 },
    lazer: { avg: 68, goal: 0 }, tarifas: { avg: 50, goal: 0 },
    dividas: { avg: 200.49, goal: 200.49 }, dizimo: { avg: 1264, goal: 1264 }
  };

  const PROJECTS = [
    { id: 'p1', name: 'Troca do carro (sedã 2026)', categoryId: 'proj_veiculo', date: '2027-03-01', priority: 'essencial', target: 30000, allocated: 0, active: true },
    { id: 'p2', name: 'Chegada da Elisa', categoryId: 'proj_familia', date: '2026-07-03', priority: 'essencial', target: 4000, allocated: 4818.48, active: false },
    { id: 'p3', name: 'Novo aporte em investimentos', categoryId: 'proj_outros', date: '2027-01-01', priority: 'sonho', target: 2000, allocated: 0, active: true },
    { id: 'p4', name: 'Viagem em família', categoryId: 'proj_viagem', date: '2027-07-15', priority: 'desejo', target: 8000, allocated: 0, active: true }
  ];

  const INVESTMENTS = [
    { id: 'i1', product: 'CDB Liquidez diária', assetClass: 'CDB', category: 'Renda fixa', liquidity: 'Diária', accountId: 'nu_davi', balance: 2373.28, goal: 'reserva' },
    { id: 'i2', product: 'Caixinha Nubank', assetClass: 'CDB', category: 'Renda fixa', liquidity: 'Diária', accountId: 'nu_davi', balance: 4818.48, goal: 'livre' },
    { id: 'i3', product: 'Tesouro Selic 2031 (LFT)', assetClass: 'Título público', category: 'Renda fixa', liquidity: 'D+1', accountId: 'rico_davi', balance: 30885.38, goal: 'livre' }
  ];

  const ASSETS = [];
  const DEBTS = [
    { id: 'd1', type: 'financiamento', name: 'Financiamento do carro', institution: 'Banco', balance: 0, installment: 2087.56, remaining: 0 },
    { id: 'd2', type: 'emprestimo', name: 'Empréstimo familiar', institution: 'Particular', balance: 0, installment: 200.48, remaining: 0 }
  ];

  window.DATA = {
    GROUPS, CATEGORIES, LEGACY_GROUP_COLORS,
    seed(todayIso) {
      return {
        version: 1,
        profile: { household: 'Ana, Davi e Elisa', user: 'Davi', members: ['Ana', 'Davi'], dependents: ['Elisa'], age: 38 },
        groups: GROUPS.map((g) => ({ ...g })),
        categories: CATEGORIES.map((x) => ({ ...x })),
        accounts: ACCOUNTS.map((x) => ({ ...x })),
        cards: CARDS.map((x) => ({ ...x })),
        transactions: buildTransactions(todayIso),
        plan: JSON.parse(JSON.stringify(PLAN)),
        projects: PROJECTS.map((x) => ({ ...x })),
        retirement: { currentAge: 38, retireAge: 65, lifeExpectancy: 95, income: 12000, otherIncome: 0, monthly: 0, realRate: 4 },
        investments: INVESTMENTS.map((x) => ({ ...x })),
        investGoal: 0,
        emergencyMonths: 6,
        assets: ASSETS,
        debts: DEBTS.map((x) => ({ ...x })),
        protection: {
          policies: [],
          coverage: {
            Ana: { education: 0, lifestyleYears: 0, succession: 0 },
            Davi: { education: 0, lifestyleYears: 0, succession: 0 }
          }
        }
      };
    }
  };
})();
