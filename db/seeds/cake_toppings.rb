# Três coberturas básicas de bolo, na categoria "Cobertura" (que já existia, vazia).
# Escolhidas por serem as mais usadas na confeitaria brasileira: chantilly,
# creme de manteiga (buttercream) e cobertura de brigadeiro. Pesquisadas em
# 24/10/2026 no Tudo Gostoso e no Receiteria; as fontes estão no `notes`.
#
# Só entram como item ingredientes que já existem. Como nas outras seeds, a
# receita fica incompleta se algum item não tiver compra; compra estimada conta
# (e é avisada no `notes`). Conversões, como em link_missing_ingredients.rb:
#   açúcar de confeiteiro: 1 xícara ≈ 120 g, 1 c. sopa ≈ 10 g
#   essência de baunilha: 1 c. sopa ≈ 15 ml   manteiga: 1 c. sopa ≈ 15 g
#   chocolate em pó: 1 c. sopa ≈ 6 g          lata de leite condensado = 395 g
#
# Idempotente: procuradas pelo nome.

ESTIMATE_SUPPLIER = "Estimativa (mediana de preços da internet, 10/2026)" unless defined?(ESTIMATE_SUPPLIER)

CAKE_TOPPINGS = [
  {
    name: "Cobertura de Chantilly",
    yield_quantity: 1, yield_unit: "unidade", prep_time_minutes: 10,
    instructions: <<~TEXT.strip,
      1. Deixe o creme de leite fresco, a tigela e os batedores bem gelados;
      2. Bata o creme com o açúcar em velocidade mínima até engrossar e ficar firme;
      3. Pare quando o chantilly sustentar picos: bater demais transforma o creme em manteiga;
      4. Use logo para cobrir o bolo e mantenha na geladeira: o chantilly derrete rápido.
    TEXT
    items: [ [ "Creme de Leite Fresco", 200, "ml" ], [ "Açúcar de Confeiteiro", 10, "g" ] ],
    conv: [ "200 g de creme de leite lançados como 200 ml (densidade ≈ 1)", "1 colher (sopa) de açúcar de confeiteiro ≈ 10 g" ],
    obs: [ "A fonte pede 1 colher (sopa) de açúcar sem dizer o tipo; foi usado o de confeiteiro. Para cobrir e " \
           "confeitar com bico, o creme precisa de pelo menos 35% de gordura; para segurar mais, a fonte sugere " \
           "gelatina incolor ou leite em pó (não lançados)." ],
    fonte: "Tudo Gostoso (receitas de chantilly) — https://www.tudogostoso.com.br/receita/115420-chantilly.html"
  },
  {
    name: "Cobertura de Buttercream (Creme de Manteiga)",
    yield_quantity: 1, yield_unit: "unidade", prep_time_minutes: 15,
    instructions: <<~TEXT.strip,
      1. Com a manteiga em temperatura ambiente, bata na batedeira por cerca de 1 minuto;
      2. Acrescente o açúcar de confeiteiro aos poucos e bata por mais alguns minutos, até o creme ficar liso, firme e homogêneo;
      3. Por último, junte a essência de baunilha só para misturar, e prove antes de finalizar;
      4. Cubra o bolo e alise com a espátula.
    TEXT
    items: [ [ "Manteiga sem Sal", 200, "g" ], [ "Açúcar de Confeiteiro", 360, "g" ], [ "Essência de Baunilha", 15, "ml" ] ],
    conv: [ "3 xícaras de açúcar impalpável ≈ 360 g (1 xícara ≈ 120 g)", "1 colher (sopa) de essência de baunilha ≈ 15 ml" ],
    obs: [ "A fonte escreve \"3 xícara de açúcar impalpável\" (provável 3 xícaras) e \"1 a 2 colheres (sopa) de " \
           "essência\"; foi lançada a menor quantidade. Para um creme mais mole, dá para trocar parte do açúcar por " \
           "45 ml de leite (variante do Guia da Semana: 100 g de manteiga, 250 g de açúcar, 45 ml de leite)." ],
    fonte: "Tudo Gostoso (buttercream) — https://www.tudogostoso.com.br/noticias/buttercream-receita-do-creme-de-manteiga-a1991.htm"
  },
  {
    name: "Cobertura de Brigadeiro",
    yield_quantity: 1, yield_unit: "unidade", prep_time_minutes: 20,
    instructions: <<~TEXT.strip,
      1. Em uma panela, junte o leite condensado, o chocolate em pó e a manteiga;
      2. Leve ao fogo médio por cerca de 5 minutos, mexendo sempre;
      3. Acrescente o creme de leite e cozinhe por mais 2 minutos, até a mistura começar a soltar do fundo;
      4. Deixe esfriar coberta com filme plástico em contato com a superfície (a fonte indica cerca de 4 horas) e espalhe sobre o bolo.
    TEXT
    items: [ [ "Leite Condensado", 395, "g" ], [ "Chocolate em Pó 50%", 24, "g" ], [ "Manteiga sem Sal", 15, "g" ],
             [ "Creme de Leite", 100, "g" ] ],
    conv: [ "1 lata de leite condensado = 395 g", "4 colheres (sopa) de chocolate em pó ≈ 24 g", "1 colher (sopa) de manteiga ≈ 15 g" ],
    obs: [ "A página de referência rende 550 g e usa leite condensado, chocolate em pó, leite integral, manteiga e " \
           "creme de leite, mas as quantidades não puderam ser lidas na pesquisa: as acima são as do brigadeiro " \
           "clássico (1 lata) com meia caixinha de creme de leite, a CONFERIR contra a receita impressa. O leite " \
           "integral dessa receita não foi lançado." ],
    fonte: "Receiteria (cobertura de brigadeiro para bolo) — https://www.receiteria.com.br/receita/cobertura-de-brigadeiro-para-bolo/"
  }
].freeze

puts "Seeding the cake toppings..."

CAKE_TOPPINGS.each do |attrs|
  components = attrs[:items].map { |name, quantity, unit| [ Ingredient.find_by!(name: name), quantity, unit ] }
  sem_compra = components.filter_map { |ingredient, *| ingredient.name unless ingredient.purchases.exists? }
  estimadas = components.filter_map do |ingredient, *|
    ingredient.name if ingredient.purchases.exists? && ingredient.purchases.where.not(supplier: ESTIMATE_SUPPLIER).none?
  end
  incomplete = sem_compra.any? || attrs[:obs].to_s.include?("CONFERIR")

  list = lambda do |title, lines|
    ([ title ] + lines.map { |line| "  • #{line}" }).join("\n") if lines.present?
  end
  notes = [
    ("⚠️ RECEITA INCOMPLETA — o custo calculado está subestimado." if incomplete),
    list.call("Ingredientes sem compra lançada, que custam R$ 0,00 até a primeira nota ser cadastrada:", sem_compra),
    list.call("Ingredientes com compra apenas ESTIMADA (mediana de preços da internet, 24/10/2026), a trocar pela nota real:", estimadas),
    list.call("Conversões aplicadas:", attrs[:conv]),
    *attrs[:obs],
    "Fonte: #{attrs[:fonte]}."
  ].compact.join("\n\n")

  recipe = Recipe.find_or_create_by!(name: attrs[:name]) do |record|
    record.assign_attributes(attrs.slice(:yield_quantity, :yield_unit, :prep_time_minutes, :instructions))
    record.category = RecipeCategory.find_by!(name: "Cobertura")
    record.status = incomplete ? "incomplete" : "complete"
    record.notes = notes
  end
  components.each_with_index do |(ingredient, quantity, unit), position|
    next if recipe.items.exists?(component: ingredient)

    recipe.items.create!(component: ingredient, quantity: quantity, unit: unit, position: position)
  end
  puts "  ✓ #{attrs[:name]} (#{recipe.status})"
end
