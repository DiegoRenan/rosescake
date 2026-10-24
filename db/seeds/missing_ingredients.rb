# Ingredientes que as receitas incompletas pedem e o cadastro ainda não tinha
# (os "faltam" do `notes` de cada receita, consolidados em um cadastro só).
#
# Entram SEM compra lançada: nenhum preço foi inventado. Cada um aparece em
# Ingredientes como "Sem compras" até a primeira nota ser cadastrada, e as
# receitas continuam incompletas até lá. Também não foram acrescentados como
# itens das receitas: as quantidades estão nas `notes` delas, em medidas caseiras.
#
# Fora da lista, de propósito:
#   • Coco queimado — é coco ralado caramelizado em casa, não um produto; sai do
#     "Coco Ralado" que já existe.
#   • Café pronto/forte — bebida preparada no dia, não item de estoque.
#
# Pesos por unidade (para lançar "1 unidade" em g quando a receita pedir):
#   Ferrero Rocher ≈ 12,5 g · Raffaello ≈ 10 g · Kinder Bueno ≈ 21,5 g por barra.
#
# Idempotente: procurados pelo nome.

puts "Seeding the missing ingredients..."

MISSING_INGREDIENTS = [
  # Laticínios
  { name: "Cream Cheese", category: "Laticínios", base_unit: "kg" },
  { name: "Manteiga sem Sal", category: "Laticínios", base_unit: "kg",
    notes: "As receitas que pedem só \"manteiga\" usam esta; a margarina não é trocada por ela." },
  { name: "Nata", category: "Laticínios", base_unit: "kg" },
  { name: "Mascarpone", category: "Laticínios", base_unit: "kg" },
  { name: "Ricota Fresca", category: "Laticínios", base_unit: "kg" },
  { name: "Iogurte Grego Natural", category: "Laticínios", base_unit: "kg" },
  { name: "Creme de Leite Fresco", category: "Laticínios", base_unit: "l",
    notes: "Não é o \"Creme de Leite\" de caixinha do cadastro: é outro produto, de gordura mais alta." },
  { name: "Leite de Coco", category: "Laticínios", base_unit: "l" },

  # Mercearia
  { name: "Açúcar de Confeiteiro", category: "Mercearia", base_unit: "kg", notes: "Também chamado de glaçúcar." },
  { name: "Gelatina em Pó Sem Sabor", category: "Mercearia", base_unit: "kg", notes: "Sachê de 12 g." },
  { name: "Canela em Pó", category: "Mercearia", base_unit: "kg" },
  { name: "Noz-Moscada em Pó", category: "Mercearia", base_unit: "kg" },
  { name: "Cravo em Pó", category: "Mercearia", base_unit: "kg" },
  { name: "Goiabada", category: "Mercearia", base_unit: "kg" },
  { name: "Damasco Turco", category: "Mercearia", base_unit: "kg" },
  { name: "Amendoim Torrado", category: "Mercearia", base_unit: "kg", notes: "Para as receitas que pedem amendoim torrado, pelado e moído." },
  { name: "Café Solúvel", category: "Mercearia", base_unit: "kg" },
  { name: "Suco em Pó de Morango", category: "Mercearia", base_unit: "unidade", notes: "Contado em sachês." },
  { name: "Biscoito Amanteigado", category: "Mercearia", base_unit: "kg", notes: "Para a receita de Morango com Mascarpone e Biscoito (ou biscoito de chocolate)." },

  # Confeitaria
  { name: "Chocolate Meio Amargo", category: "Confeitaria", base_unit: "kg" },
  { name: "Chocolate ao Leite", category: "Confeitaria", base_unit: "kg" },
  { name: "Chocolate Branco", category: "Confeitaria", base_unit: "kg" },
  { name: "Chocolate Granulado", category: "Confeitaria", base_unit: "kg" },
  { name: "Chocolate Alpino", category: "Confeitaria", base_unit: "kg", notes: "Barra." },
  { name: "Chocolate em Pó Alpino", category: "Confeitaria", base_unit: "kg" },
  { name: "Cacau em Pó Black", category: "Confeitaria", base_unit: "kg" },
  { name: "Corante Vermelho em Gel", category: "Confeitaria", base_unit: "unidade",
    notes: "Para o Pão de Ló Red Velvet; o \"Corante em Gel\" do cadastro não tem cor registrada." },
  { name: "Nutella", category: "Confeitaria", base_unit: "kg", notes: "Receitas que pedem \"creme de avelã\" usam este." },
  { name: "Pasta de Avelã", category: "Confeitaria", base_unit: "kg" },
  { name: "Pasta de Amendoim", category: "Confeitaria", base_unit: "kg" },
  { name: "Pasta de Amêndoas", category: "Confeitaria", base_unit: "kg" },
  { name: "Pasta de Pistache", category: "Confeitaria", base_unit: "kg" },
  { name: "Pistache", category: "Confeitaria", base_unit: "kg", notes: "Sem casca e sem sal." },
  { name: "Nozes", category: "Confeitaria", base_unit: "kg" },
  { name: "Amêndoas", category: "Confeitaria", base_unit: "kg" },
  { name: "Avelãs", category: "Confeitaria", base_unit: "kg" },
  { name: "Geleia de Frutas Vermelhas", category: "Confeitaria", base_unit: "kg", notes: "Serve também para a \"pasta de frutas vermelhas\"." },
  { name: "Ovomaltine", category: "Confeitaria", base_unit: "kg" },
  { name: "Ovomaltine Rocks", category: "Confeitaria", base_unit: "kg" },
  { name: "Ferrero Rocher", category: "Confeitaria", base_unit: "unidade", notes: "Cerca de 12,5 g cada." },
  { name: "Kinder Bueno", category: "Confeitaria", base_unit: "unidade", notes: "Cerca de 21,5 g por barra (pacote de 43 g com duas)." },
  { name: "Raffaello", category: "Confeitaria", base_unit: "unidade", notes: "Cerca de 10 g cada." },
  { name: "Bolacha Oreo", category: "Confeitaria", base_unit: "unidade", notes: "Peso por bolacha não confirmado: conferir a tabela nutricional da embalagem." },
  { name: "Essência de Menta", category: "Confeitaria", base_unit: "l" },

  # Hortifruti
  { name: "Morango", category: "Hortifruti", base_unit: "kg" },
  { name: "Frutas Vermelhas", category: "Hortifruti", base_unit: "kg", notes: "Morango, framboesa e mirtilo; usadas picadas ou congeladas." },
  { name: "Pêssego em Calda", category: "Hortifruti", base_unit: "kg", notes: "Para o purê de pêssego (fresco ou em conserva)." },
  { name: "Polpa de Maracujá", category: "Hortifruti", base_unit: "l", notes: "Para as receitas que pedem suco de maracujá." },
  { name: "Limão Siciliano", category: "Hortifruti", base_unit: "unidade", notes: "Usado em raspas." }
].freeze

MISSING_INGREDIENTS.each do |attrs|
  Ingredient.find_or_create_by!(name: attrs[:name]) do |ingredient|
    ingredient.assign_attributes(attrs.except(:name, :category))
    ingredient.category = IngredientCategory.find_by!(name: attrs[:category])
  end
  puts "  ✓ #{attrs[:name]}"
end

# Compras ESTIMADAS dos ingredientes acima, para que as receitas deixem de custar
# R$ 0,00. Nenhuma nota fiscal existe: cada valor é a MEDIANA dos preços de varejo
# (ou atacado) encontrados na internet em 24/10/2026, conferida em lojas como Pão
# de Açúcar, Magazine Luiza, Mercado Livre e Drogaria Minas Brasil, e tem o
# fornecedor marcado como estimativa. Substitua pela nota real na primeira compra.
#
# Ingredientes sem preço encontrado ficam de fora, sem compra (continuam "Sem
# compras"): mascarpone, ricota, iogurte grego, goiabada, nata, Kinder Bueno,
# Oreo (peso por bolacha desconhecido), Alpino em pó, Ovomaltine e Rocks, cacau
# black, canela, noz-moscada, cravo, nozes, amêndoas, avelãs, pistache, pastas de
# avelã, amêndoas e pistache, geleia de frutas vermelhas, corante vermelho,
# essência de menta, frutas vermelhas, pêssego em calda, polpa de maracujá, limão
# siciliano, suco em pó de morango e biscoito amanteigado.
#
# Cada linha: ingrediente, quantidade, unidade, valor pago (R$), de onde sai a mediana.
ESTIMATE_SUPPLIER = "Estimativa (mediana de preços da internet, 10/2026)".freeze
ESTIMATE_DATE = Date.new(2026, 10, 24)

ESTIMATED_PURCHASES = [
  [ "Cream Cheese", 1, "kg", "35.00", "atacado no Brasil (Tridge, 03/2025)" ],
  [ "Manteiga sem Sal", 0.2, "kg", "16.90", "Aviação 200 g (Pão de Açúcar)" ],
  [ "Chocolate Meio Amargo", 1.01, "kg", "53.78", "R$ 28 a R$ 190 por kg; Harald 1,01 kg" ],
  [ "Chocolate ao Leite", 1, "kg", "74.29", "cinco marcas de 1 kg, R$ 42 a R$ 114; Garoto" ],
  [ "Chocolate Branco", 1, "kg", "75.15", "quatro barras de 1 kg, R$ 53 a R$ 115" ],
  [ "Chocolate Granulado", 1.01, "kg", "41.27", "cinco marcas de 1 kg, R$ 23 a R$ 52" ],
  [ "Creme de Leite Fresco", 0.5, "l", "32.90", "Fazenda Bela Vista 500 g (Pão de Açúcar); 1 g ≈ 1 ml" ],
  [ "Leite de Coco", 0.2, "l", "10.78", "Sococo 200 ml, R$ 9,99 e R$ 11,57" ],
  [ "Açúcar de Confeiteiro", 0.5, "kg", "7.49", "Glaçúcar União 500 g, R$ 4,41 a R$ 19,86" ],
  [ "Gelatina em Pó Sem Sabor", 0.024, "kg", "10.99", "24 g, cinco ofertas de R$ 6,80 a R$ 16,46" ],
  [ "Nutella", 0.65, "kg", "51.31", "pote de 650 g, R$ 49,49 a R$ 78,98" ],
  [ "Ferrero Rocher", 8, "unidade", "36.19", "caixa de 8, quatro ofertas de R$ 34,92 a R$ 36,99" ],
  [ "Raffaello", 9, "unidade", "23.99", "caixa de 9, R$ 19,99 e R$ 27,99" ],
  [ "Café Solúvel", 0.1, "kg", "19.99", "100 g: Qualitá, Nescafé e 3 Corações" ],
  [ "Damasco Turco", 0.1, "kg", "16.82", "R$ 21,93 e R$ 11,71 por 100 g" ],
  [ "Pasta de Amendoim", 1, "kg", "27.75", "quatro potes de 1 kg, R$ 26,59 a R$ 30,09" ],
  [ "Morango", 0.4, "kg", "36.90", "bandeja de 400 g (Pão de Açúcar); R$ 80 a R$ 96 por kg" ],
  [ "Amendoim Torrado", 1, "kg", "15.25", "R$ 12,50 (atacado) e R$ 18 por kg; baixa confiança" ],
  [ "Chocolate Alpino", 0.08, "kg", "12.59", "barra de 80 g (Drogaria São Paulo); um só preço" ]
].freeze

ESTIMATED_PURCHASES.each do |name, quantity, unit, amount, _basis|
  ingredient = Ingredient.find_by!(name: name)
  next if ingredient.purchases.exists?(supplier: ESTIMATE_SUPPLIER)

  ingredient.purchases.create!(purchased_on: ESTIMATE_DATE, quantity: quantity, unit: unit,
                               amount_paid: BigDecimal(amount), supplier: ESTIMATE_SUPPLIER)
  puts "  ✓ compra estimada: #{name}"
end
