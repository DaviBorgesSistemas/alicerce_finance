// GERADO por tool/reference_files.dart. Não edite.
// Fonte: docs/banco/categorias-padrao.json

/// Classificações e categorias padrão, no formato de
/// `docs/banco/categorias-padrao.json`.
const defaultCategoriesJson = r'''
{
  "formatVersion": 1,
  "groups": [
    {
      "code": "renda",
      "name": "Renda",
      "kind": "income",
      "color": "#8cc63f",
      "sortOrder": 1,
      "categories": [
        {
          "code": "renda",
          "name": "Renda",
          "description": "Salário, VA/VR/VT, comissões, bônus",
          "icon": "money",
          "sortOrder": 1
        },
        {
          "code": "renda_conj",
          "name": "Renda cônjuge",
          "description": "Salário, VA/VR/VT, comissões, bônus",
          "icon": "money",
          "sortOrder": 2
        },
        {
          "code": "renda_outras",
          "name": "Outras fontes de renda",
          "description": "Aluguel, rendimentos, etc",
          "icon": "moneyBag",
          "sortOrder": 3
        }
      ]
    },
    {
      "code": "obrig",
      "name": "Despesas obrigatórias",
      "kind": "expense",
      "color": "#257de0",
      "sortOrder": 2,
      "categories": [
        {
          "code": "alimentacao",
          "name": "Alimentação",
          "description": "Dia a dia, marmitas",
          "icon": "utensils",
          "sortOrder": 1
        },
        {
          "code": "casa",
          "name": "Casa",
          "description": "Água, energia, gás, internet, TV, telefone, condomínio",
          "icon": "house",
          "sortOrder": 2
        },
        {
          "code": "veraneio",
          "name": "Casa de veraneio",
          "description": "Água, energia, gás, internet, manutenção",
          "icon": "beach",
          "sortOrder": 3
        },
        {
          "code": "cuidados",
          "name": "Cuidados pessoais",
          "description": "Estética, salão de beleza, barbeiro",
          "icon": "scissors",
          "sortOrder": 4
        },
        {
          "code": "medicas",
          "name": "Despesas médicas",
          "description": "Consultas, dentista, plano de saúde, psicólogo",
          "icon": "stethoscope",
          "sortOrder": 5
        },
        {
          "code": "educacao",
          "name": "Educação",
          "description": "Cursos, livros, idiomas, conteúdo",
          "icon": "grad",
          "sortOrder": 6
        },
        {
          "code": "filhos",
          "name": "Filhos e família",
          "description": "Creche, mesada, auxílio, brinquedos",
          "icon": "users",
          "sortOrder": 7
        },
        {
          "code": "impostos",
          "name": "Impostos e taxas",
          "description": "IPVA, IPTU, IR",
          "icon": "scale",
          "sortOrder": 8
        },
        {
          "code": "mercado",
          "name": "Mercado",
          "description": "Padaria, feira, supermercado, açougue",
          "icon": "cart",
          "sortOrder": 9
        },
        {
          "code": "pets",
          "name": "Pets",
          "description": "Banho, ração, veterinário",
          "icon": "paw",
          "sortOrder": 10
        },
        {
          "code": "prestadores",
          "name": "Prestadores de serviço",
          "description": "Diarista, babá",
          "icon": "hanger",
          "sortOrder": 11
        },
        {
          "code": "profissional",
          "name": "Profissional",
          "description": "Ferramentas de trabalho, CREA, anuidades",
          "icon": "briefcase",
          "sortOrder": 12
        },
        {
          "code": "saude",
          "name": "Saúde",
          "description": "Remédios, tratamentos, fisioterapia",
          "icon": "heart",
          "sortOrder": 13
        },
        {
          "code": "seguros",
          "name": "Seguros",
          "description": "Auto, vida, residencial",
          "icon": "shieldCheck",
          "sortOrder": 14
        },
        {
          "code": "servfin",
          "name": "Serviços financeiros",
          "description": "Mentor, planejador, contador",
          "icon": "userTie",
          "sortOrder": 15
        },
        {
          "code": "transporte",
          "name": "Transporte",
          "description": "Combustível, metrô, ônibus, aplicativo",
          "icon": "car",
          "sortOrder": 16
        }
      ]
    },
    {
      "code": "naoobrig",
      "name": "Despesas não obrigatórias",
      "kind": "expense",
      "color": "#f47230",
      "sortOrder": 3,
      "categories": [
        {
          "code": "assinaturas",
          "name": "Assinaturas e serviços",
          "description": "Netflix, Spotify, Amazon Prime",
          "icon": "tv",
          "sortOrder": 1
        },
        {
          "code": "compras",
          "name": "Compras",
          "description": "Eletrônicos, itens pessoais, compras internet",
          "icon": "gift",
          "sortOrder": 2
        },
        {
          "code": "esportes",
          "name": "Esportes",
          "description": "Academia, aulas, equipamentos",
          "icon": "dumbbell",
          "sortOrder": 3
        },
        {
          "code": "lazer",
          "name": "Lazer",
          "description": "Cinema, eventos, shows, hobbies",
          "icon": "masks",
          "sortOrder": 4
        },
        {
          "code": "outros_nao",
          "name": "Outros",
          "description": "",
          "icon": "box",
          "sortOrder": 5
        },
        {
          "code": "presentes",
          "name": "Presentes e doações",
          "description": "",
          "icon": "gift",
          "sortOrder": 6
        },
        {
          "code": "restaurantes",
          "name": "Restaurantes",
          "description": "Lazer, confraternizações, delivery",
          "icon": "burger",
          "sortOrder": 7
        },
        {
          "code": "roupas",
          "name": "Roupas e acessórios",
          "description": "",
          "icon": "shirt",
          "sortOrder": 8
        },
        {
          "code": "tarifas",
          "name": "Tarifas bancárias",
          "description": "Cesta de serviço, anuidade de cartão",
          "icon": "landmark",
          "sortOrder": 9
        },
        {
          "code": "viagens",
          "name": "Viagens",
          "description": "Passagem, hospedagem, turismo",
          "icon": "plane",
          "sortOrder": 10
        }
      ]
    },
    {
      "code": "dizimo",
      "name": "Dízimo e ofertas",
      "kind": "expense",
      "color": "#00b894",
      "sortOrder": 4,
      "categories": [
        {
          "code": "dizimo",
          "name": "Dízimo",
          "description": "Dízimo mensal",
          "icon": "church",
          "sortOrder": 1
        },
        {
          "code": "ofertas",
          "name": "Ofertas",
          "description": "Ofertas e contribuições",
          "icon": "handHeart",
          "sortOrder": 2
        }
      ]
    },
    {
      "code": "empresa",
      "name": "Empresa e autônomo",
      "kind": "expense",
      "color": "#f2a600",
      "sortOrder": 5,
      "categories": [
        {
          "code": "emp_colab",
          "name": "Colaboradores",
          "description": "Salário, vale transporte, etc",
          "icon": "users",
          "sortOrder": 1
        },
        {
          "code": "emp_ferr",
          "name": "Ferramentas",
          "description": "Office, PDV, ERP, CRM",
          "icon": "monitor",
          "sortOrder": 2
        },
        {
          "code": "emp_infra",
          "name": "Infraestrutura",
          "description": "Aluguel, equipamentos, frota",
          "icon": "building",
          "sortOrder": 3
        },
        {
          "code": "emp_insumos",
          "name": "Insumos e outros",
          "description": "Materiais de escritório, café, limpeza",
          "icon": "paperclip",
          "sortOrder": 4
        },
        {
          "code": "emp_mkt",
          "name": "Marketing",
          "description": "Agência, tráfego pago, divulgação",
          "icon": "megaphone",
          "sortOrder": 5
        },
        {
          "code": "emp_pag",
          "name": "Meios de pagamento",
          "description": "Máquinas de cartão, custos de recebimento",
          "icon": "receipt",
          "sortOrder": 6
        },
        {
          "code": "emp_prest",
          "name": "Prestadores de serviço",
          "description": "Contabilidade, jurídico, limpeza",
          "icon": "userTie",
          "sortOrder": 7
        },
        {
          "code": "emp_taxas",
          "name": "Taxas e impostos",
          "description": "DAS, ISS, taxas",
          "icon": "scale",
          "sortOrder": 8
        }
      ]
    },
    {
      "code": "financ",
      "name": "Financiamentos",
      "kind": "expense",
      "color": "#ee7fac",
      "sortOrder": 6,
      "categories": []
    },
    {
      "code": "dividas",
      "name": "Dívidas",
      "kind": "expense",
      "color": "#008a17",
      "sortOrder": 7,
      "categories": [
        {
          "code": "dividas",
          "name": "Dívidas e empréstimos",
          "description": "Empréstimos, cheque especial, acordos",
          "icon": "receipt",
          "sortOrder": 1
        }
      ]
    },
    {
      "code": "projetos",
      "name": "Projetos",
      "kind": "expense",
      "color": "#6a4ce2",
      "sortOrder": 8,
      "categories": [
        {
          "code": "proj_casa",
          "name": "Casa",
          "description": "",
          "icon": "house",
          "sortOrder": 1
        },
        {
          "code": "proj_educ",
          "name": "Educação",
          "description": "",
          "icon": "grad",
          "sortOrder": 2
        },
        {
          "code": "proj_eletr",
          "name": "Eletrônicos",
          "description": "",
          "icon": "laptop",
          "sortOrder": 3
        },
        {
          "code": "proj_familia",
          "name": "Família",
          "description": "",
          "icon": "users",
          "sortOrder": 4
        },
        {
          "code": "proj_hobby",
          "name": "Hobby",
          "description": "",
          "icon": "walk",
          "sortOrder": 5
        },
        {
          "code": "proj_outros",
          "name": "Outros",
          "description": "",
          "icon": "box",
          "sortOrder": 6
        },
        {
          "code": "proj_prof",
          "name": "Profissional",
          "description": "",
          "icon": "briefcase",
          "sortOrder": 7
        },
        {
          "code": "proj_saude",
          "name": "Saúde",
          "description": "",
          "icon": "heart",
          "sortOrder": 8
        },
        {
          "code": "proj_veiculo",
          "name": "Veículo",
          "description": "",
          "icon": "car",
          "sortOrder": 9
        },
        {
          "code": "proj_viagem",
          "name": "Viagem",
          "description": "",
          "icon": "plane",
          "sortOrder": 10
        }
      ]
    },
    {
      "code": "invest",
      "name": "Investimentos",
      "kind": "invest",
      "color": "#ec4647",
      "sortOrder": 9,
      "categories": [
        {
          "code": "aplicacao",
          "name": "Aplicação em investimentos",
          "description": "",
          "icon": "trending",
          "sortOrder": 1
        }
      ]
    },
    {
      "code": "neutra",
      "name": "Classificação neutra",
      "kind": "neutral",
      "color": "#9aa39e",
      "sortOrder": 10,
      "categories": [
        {
          "code": "reembolsaveis",
          "name": "Despesas reembolsáveis",
          "description": "Viagens a trabalho, divisões de conta",
          "icon": "money",
          "sortOrder": 1
        },
        {
          "code": "fatura",
          "name": "Pagamento fatura de cartão",
          "description": "Valor total ou parcial",
          "icon": "card",
          "sortOrder": 2
        },
        {
          "code": "reembolsos",
          "name": "Reembolsos",
          "description": "Viagens a trabalho, divisões de conta",
          "icon": "handCoin",
          "sortOrder": 3
        },
        {
          "code": "resgate",
          "name": "Resgate de investimentos",
          "description": "",
          "icon": "trending",
          "sortOrder": 4
        },
        {
          "code": "transf",
          "name": "Transferência de mesma titularidade",
          "description": "Entre contas da família",
          "icon": "transfer",
          "sortOrder": 5
        }
      ]
    }
  ]
}
''';
