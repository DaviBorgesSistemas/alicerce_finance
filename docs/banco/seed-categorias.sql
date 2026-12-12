-- =====================================================================
-- Classificações e categorias padrão (as mesmas do protótipo)
-- Uso: chamado pela API ao criar uma família.
--   SELECT create_default_categories('<household_id>');
-- =====================================================================
CREATE OR REPLACE FUNCTION create_default_categories(p_household uuid)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO category_groups (household_id, code, name, kind, color, sort_order) VALUES
    (p_household, 'renda',    'Renda',                     'income',  '#8cc63f', 1),
    (p_household, 'obrig',    'Despesas obrigatórias',     'expense', '#1f6150', 2),
    (p_household, 'naoobrig', 'Despesas não obrigatórias', 'expense', '#e2833a', 3),
    (p_household, 'dizimo',   'Dízimo e ofertas',          'expense', '#9a7b5a', 4),
    (p_household, 'empresa',  'Empresa e autônomo',        'expense', '#5b63c9', 5),
    (p_household, 'financ',   'Financiamentos',            'expense', '#e2ad16', 6),
    (p_household, 'dividas',  'Dívidas',                   'expense', '#c2577a', 7),
    (p_household, 'projetos', 'Projetos',                  'expense', '#5aa469', 8),
    (p_household, 'invest',   'Investimentos',             'invest',  '#2a9d8f', 9),
    (p_household, 'neutra',   'Classificação neutra',      'neutral', '#9aa39e', 10);

  INSERT INTO categories (household_id, group_id, code, name, description, icon, sort_order)
  SELECT p_household, g.id, c.code, c.name, c.descr, c.icon, c.ord
  FROM (VALUES
    -- Renda
    ('renda', 'renda',        'Renda',                       'Salário, VA/VR/VT, comissões, bônus', 'money', 1),
    ('renda', 'renda_conj',   'Renda cônjuge',               'Salário, VA/VR/VT, comissões, bônus', 'money', 2),
    ('renda', 'renda_outras', 'Outras fontes de renda',      'Aluguel, rendimentos, etc', 'moneyBag', 3),
    -- Despesas obrigatórias
    ('obrig', 'alimentacao',  'Alimentação',                 'Dia a dia, marmitas', 'utensils', 1),
    ('obrig', 'casa',         'Casa',                        'Água, energia, gás, internet, TV, telefone, condomínio', 'house', 2),
    ('obrig', 'veraneio',     'Casa de veraneio',            'Água, energia, gás, internet, manutenção', 'beach', 3),
    ('obrig', 'cuidados',     'Cuidados pessoais',           'Estética, salão de beleza, barbeiro', 'scissors', 4),
    ('obrig', 'medicas',      'Despesas médicas',            'Consultas, dentista, plano de saúde, psicólogo', 'stethoscope', 5),
    ('obrig', 'educacao',     'Educação',                    'Cursos, livros, idiomas, conteúdo', 'grad', 6),
    ('obrig', 'filhos',       'Filhos e família',            'Creche, mesada, auxílio, brinquedos', 'users', 7),
    ('obrig', 'impostos',     'Impostos e taxas',            'IPVA, IPTU, IR', 'scale', 8),
    ('obrig', 'mercado',      'Mercado',                     'Padaria, feira, supermercado, açougue', 'cart', 9),
    ('obrig', 'pets',         'Pets',                        'Banho, ração, veterinário', 'paw', 10),
    ('obrig', 'prestadores',  'Prestadores de serviço',      'Diarista, babá', 'hanger', 11),
    ('obrig', 'profissional', 'Profissional',                'Ferramentas de trabalho, CREA, anuidades', 'briefcase', 12),
    ('obrig', 'saude',        'Saúde',                       'Remédios, tratamentos, fisioterapia', 'heart', 13),
    ('obrig', 'seguros',      'Seguros',                     'Auto, vida, residencial', 'shieldCheck', 14),
    ('obrig', 'servfin',      'Serviços financeiros',        'Mentor, planejador, contador', 'userTie', 15),
    ('obrig', 'transporte',   'Transporte',                  'Combustível, metrô, ônibus, aplicativo', 'car', 16),
    -- Despesas não obrigatórias
    ('naoobrig', 'assinaturas',  'Assinaturas e serviços',   'Netflix, Spotify, Amazon Prime', 'tv', 1),
    ('naoobrig', 'compras',      'Compras',                  'Eletrônicos, itens pessoais, compras internet', 'gift', 2),
    ('naoobrig', 'esportes',     'Esportes',                 'Academia, aulas, equipamentos', 'dumbbell', 3),
    ('naoobrig', 'lazer',        'Lazer',                    'Cinema, eventos, shows, hobbies', 'masks', 4),
    ('naoobrig', 'outros_nao',   'Outros',                   '', 'box', 5),
    ('naoobrig', 'presentes',    'Presentes e doações',      '', 'gift', 6),
    ('naoobrig', 'restaurantes', 'Restaurantes',             'Lazer, confraternizações, delivery', 'burger', 7),
    ('naoobrig', 'roupas',       'Roupas e acessórios',      '', 'shirt', 8),
    ('naoobrig', 'tarifas',      'Tarifas bancárias',        'Cesta de serviço, anuidade de cartão', 'landmark', 9),
    ('naoobrig', 'viagens',      'Viagens',                  'Passagem, hospedagem, turismo', 'plane', 10),
    -- Dízimo
    ('dizimo', 'dizimo',  'Dízimo',  'Dízimo mensal', 'church', 1),
    ('dizimo', 'ofertas', 'Ofertas', 'Ofertas e contribuições', 'handHeart', 2),
    -- Empresa e autônomo
    ('empresa', 'emp_colab',   'Colaboradores',          'Salário, vale transporte, etc', 'users', 1),
    ('empresa', 'emp_ferr',    'Ferramentas',            'Office, PDV, ERP, CRM', 'monitor', 2),
    ('empresa', 'emp_infra',   'Infraestrutura',         'Aluguel, equipamentos, frota', 'building', 3),
    ('empresa', 'emp_insumos', 'Insumos e outros',       'Materiais de escritório, café, limpeza', 'paperclip', 4),
    ('empresa', 'emp_mkt',     'Marketing',              'Agência, tráfego pago, divulgação', 'megaphone', 5),
    ('empresa', 'emp_pag',     'Meios de pagamento',     'Máquinas de cartão, custos de recebimento', 'receipt', 6),
    ('empresa', 'emp_prest',   'Prestadores de serviço', 'Contabilidade, jurídico, limpeza', 'userTie', 7),
    ('empresa', 'emp_taxas',   'Taxas e impostos',       'DAS, ISS, taxas', 'scale', 8),
    -- Financiamentos e dívidas
    ('financ',  'fin_imovel',  'Financiamento imobiliário', '', 'house', 1),
    ('financ',  'fin_veiculo', 'Financiamento veículo',     '', 'car', 2),
    ('dividas', 'dividas',     'Dívidas e empréstimos',     'Empréstimos, cheque especial, acordos', 'receipt', 1),
    -- Projetos
    ('projetos', 'proj_casa',    'Casa',         '', 'house', 1),
    ('projetos', 'proj_educ',    'Educação',     '', 'grad', 2),
    ('projetos', 'proj_eletr',   'Eletrônicos',  '', 'laptop', 3),
    ('projetos', 'proj_familia', 'Família',      '', 'users', 4),
    ('projetos', 'proj_hobby',   'Hobby',        '', 'walk', 5),
    ('projetos', 'proj_outros',  'Outros',       '', 'box', 6),
    ('projetos', 'proj_prof',    'Profissional', '', 'briefcase', 7),
    ('projetos', 'proj_saude',   'Saúde',        '', 'heart', 8),
    ('projetos', 'proj_veiculo', 'Veículo',      '', 'car', 9),
    ('projetos', 'proj_viagem',  'Viagem',       '', 'plane', 10),
    -- Investimentos
    ('invest', 'aplicacao', 'Aplicação em investimentos', '', 'trending', 1),
    -- Neutra (não conta em entradas e saídas)
    ('neutra', 'reembolsaveis', 'Despesas reembolsáveis',              'Viagens a trabalho, divisões de conta', 'money', 1),
    ('neutra', 'fatura',        'Pagamento fatura de cartão',          'Valor total ou parcial', 'card', 2),
    ('neutra', 'reembolsos',    'Reembolsos',                          'Viagens a trabalho, divisões de conta', 'handCoin', 3),
    ('neutra', 'resgate',       'Resgate de investimentos',            '', 'trending', 4),
    ('neutra', 'transf',        'Transferência de mesma titularidade', 'Entre contas da família', 'transfer', 5)
  ) AS c(group_code, code, name, descr, icon, ord)
  JOIN category_groups g ON g.household_id = p_household AND g.code = c.group_code;
END $$;
