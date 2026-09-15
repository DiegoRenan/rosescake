# Ingredientes, compras e receitas reais — extraídos do banco de desenvolvimento
# (notas fiscais de 04–05/09/2026 e receitas da apostila impressa). Substitui o
# conjunto fictício que existia antes, para que um `db:seed` reproduza o estado
# de trabalho real do cadastro de custos.
#
# Idempotente: registros são procurados pelo nome (ingrediente/receita) e, no
# caso das compras, pela combinação ingrediente + data + quantidade + valor, que
# é o que distingue duas notas do mesmo item comprado no mesmo dia.

puts "Seeding ingredients..."

INGREDIENTS = [
  { name: "Açúcar Cristal", category: "Mercearia", base_unit: "kg" },
  { name: "Ameixa Seca", category: "Mercearia", base_unit: "kg", waste_percentage: 18 },
  { name: "Amido de Milho", category: "Mercearia", base_unit: "kg",
    notes: "Criado a partir da receita de Recheio de Ameixa com Coco. Sem compra lançada." },
  { name: "Chocolate em Tablete", category: "Confeitaria", base_unit: "unidade" },
  { name: "Coco Ralado", category: "Mercearia", base_unit: "kg",
    notes: "Criado a partir da receita de Recheio de Ameixa com Coco. Sem compra lançada." },
  { name: "Corante em Gel", category: "Confeitaria", base_unit: "unidade" },
  { name: "Creme de Chantilly", category: "Laticínios", base_unit: "l" },
  { name: "Creme de Leite", category: "Laticínios", base_unit: "kg" },
  { name: "Doce de Leite", category: "Laticínios", base_unit: "kg" },
  { name: "Farinha de Trigo", category: "Mercearia", base_unit: "kg" },
  { name: "Fermento em Pó Químico", category: "Mercearia", base_unit: "kg" },
  { name: "Fita de Cetim", category: "Embalagem", base_unit: "unidade" },
  { name: "Leite Condensado", category: "Laticínios", base_unit: "kg" },
  { name: "Leite em Pó Integral", category: "Laticínios", base_unit: "kg" },
  { name: "Leite Integral", category: "Laticínios", base_unit: "l" },
  { name: "Leite Pasteurizado Integral", category: "Laticínios", base_unit: "l" },
  { name: "Margarina com Sal", category: "Laticínios", base_unit: "kg" },
  { name: "Ovo Branco Grande", category: "Proteína", base_unit: "unidade" },
  { name: "Papel Manteiga", category: "Embalagem", base_unit: "unidade" },
  { name: "Sacola de Papel G", category: "Embalagem", base_unit: "unidade" },
  { name: "Sacola de Papel M", category: "Embalagem", base_unit: "unidade" },
  { name: "Sal Refinado", category: "Mercearia", base_unit: "kg" }
].freeze

INGREDIENTS.each do |attrs|
  Ingredient.find_or_create_by!(name: attrs[:name]) do |ingredient|
    ingredient.assign_attributes(attrs.except(:name))
  end
  puts "  ✓ #{attrs[:name]}"
end

puts "Seeding purchases..."

# [ ingrediente, quantidade, unidade, valor pago, fornecedor, data ]
PURCHASES = [
  [ "Leite em Pó Integral", 0.38, "kg", 15.99, "N. BEVILACQUA JUNIOR LTDA", "2026-09-04" ],
  [ "Papel Manteiga", 1, "unidade", 4.69, "N. BEVILACQUA JUNIOR LTDA", "2026-09-04" ],
  [ "Sal Refinado", 1, "kg", 2.99, "N. BEVILACQUA JUNIOR LTDA", "2026-09-04" ],
  [ "Leite Condensado", 3.16, "kg", 58.32, "N. BEVILACQUA JUNIOR LTDA", "2026-09-04" ],
  [ "Ameixa Seca", 0.904, "kg", 29.82, "N. BEVILACQUA JUNIOR LTDA", "2026-09-04" ],
  [ "Creme de Leite", 0.8, "kg", 11.96, "N. BEVILACQUA JUNIOR LTDA", "2026-09-04" ],
  [ "Fermento em Pó Químico", 0.5, "kg", 23.98, "N. BEVILACQUA JUNIOR LTDA", "2026-09-04" ],
  [ "Farinha de Trigo", 4, "kg", 15.16, "N. BEVILACQUA JUNIOR LTDA", "2026-09-04" ],
  [ "Margarina com Sal", 2, "kg", 19.98, "N. BEVILACQUA JUNIOR LTDA", "2026-09-04" ],
  [ "Leite Pasteurizado Integral", 3, "l", 14.55, "N. BEVILACQUA JUNIOR LTDA", "2026-09-04" ],
  [ "Ovo Branco Grande", 30, "unidade", 36.90, "WMS SUPERMERCADOS DO BRASIL LTDA", "2026-09-04" ],
  [ "Leite em Pó Integral", 0.38, "kg", 14.49, "WMS SUPERMERCADOS DO BRASIL LTDA", "2026-09-04" ],
  [ "Doce de Leite", 5, "kg", 69.90, "WMS SUPERMERCADOS DO BRASIL LTDA", "2026-09-04" ],
  [ "Creme de Leite", 0.8, "kg", 14.90, "WMS SUPERMERCADOS DO BRASIL LTDA", "2026-09-04" ],
  [ "Creme de Leite", 0.8, "kg", 14.89, "WMS SUPERMERCADOS DO BRASIL LTDA", "2026-09-04" ],
  [ "Leite Integral", 12, "l", 71.88, "WMS SUPERMERCADOS DO BRASIL LTDA", "2026-09-04" ],
  [ "Creme de Chantilly", 2, "l", 45.00, "WMS SUPERMERCADOS DO BRASIL LTDA", "2026-09-04" ],
  [ "Açúcar Cristal", 3, "kg", 11.97, "WMS SUPERMERCADOS DO BRASIL LTDA", "2026-09-04" ],
  [ "Chocolate em Tablete", 2, "unidade", 13.70, "MOREIRA DE AGUIAR E AGUIAR LTDA", "2026-09-05" ],
  [ "Sacola de Papel G", 1, "unidade", 4.35, "MOREIRA DE AGUIAR E AGUIAR LTDA", "2026-09-05" ],
  [ "Sacola de Papel M", 1, "unidade", 3.00, "MOREIRA DE AGUIAR E AGUIAR LTDA", "2026-09-05" ],
  [ "Corante em Gel", 1, "unidade", 7.50, "MOREIRA DE AGUIAR E AGUIAR LTDA", "2026-09-05" ],
  [ "Fita de Cetim", 1, "unidade", 5.75, "MOREIRA DE AGUIAR E AGUIAR LTDA", "2026-09-05" ]
].freeze

PURCHASES.each do |name, quantity, unit, amount_paid, supplier, purchased_on|
  ingredient = Ingredient.find_by!(name: name)

  Purchase.find_or_create_by!(ingredient: ingredient,
                              purchased_on: Date.parse(purchased_on),
                              quantity: quantity,
                              amount_paid: amount_paid) do |purchase|
    purchase.unit = unit
    purchase.supplier = supplier
  end
  puts "  ✓ #{name} — #{quantity} #{unit} / R$ #{'%.2f' % amount_paid}"
end

puts "Seeding recipes..."

RECIPES = [
  {
    name: "Pão de Ló Branco",
    category: "Massa Base",
    yield_quantity: 1,
    yield_unit: "unidade",
    prep_time_minutes: 50,
    instructions: <<~TEXT.strip,
      1. Em uma batedeira, bata os ovos na velocidade mínima;
      2. Depois coloque o açúcar e bata na velocidade média, depois coloque a farinha de trigo aos poucos e continue batendo;
      3. Adicione a água, a essência de baunilha e o emulsificante e bata por 5 minutos;
      4. Coloque o fermento em pó e misture delicadamente;
      5. Leve ao forno pré-aquecido a 180 °C por 35 minutos.
    TEXT
    notes: <<~TEXT.strip,
      ⚠️ RECEITA INCOMPLETA — o custo calculado está subestimado.

      Ingredientes da receita original que ainda NÃO existem no cadastro e,
      por isso, não entram no custeio:
        • Essência de baunilha — 1/2 colher
        • Emulsificante — 1/2 colher de sopa
        • Água — 45 ml (não é item de estoque; sem custo relevante)

      Substituição aplicada:
        • A receita pede AÇÚCAR REFINADO; foi usado o "Açúcar Cristal" do
          cadastro, único açúcar disponível. Trocar quando o refinado for
          cadastrado.

      Conversões: as colheres de baunilha e emulsificante não têm medida
      em massa na fonte, então nem a quantidade é conhecida.

      Fonte: apostila impressa, página 13 ("Pão de Ló Branco").
    TEXT
    items: [
      [ "Ovo Branco Grande", 3, "unidade" ],
      [ "Farinha de Trigo", 130, "g" ],
      [ "Açúcar Cristal", 90, "g" ],
      [ "Fermento em Pó Químico", 5, "g" ]
    ]
  },
  {
    name: "Recheio de Ameixa com Coco",
    category: "Recheio",
    yield_quantity: 1,
    yield_unit: "unidade",
    prep_time_minutes: 30,
    instructions: <<~TEXT.strip,
      1. Bata as ameixas com a água no liquidificador;
      2. Acrescente o resto dos ingredientes e leve ao fogo para cozinhar até soltar do fundo da panela;
      3. Cubra com filme plástico e deixe descansar até esfriar.
    TEXT
    notes: <<~TEXT.strip,
      ⚠️ RECEITA INCOMPLETA — o custo calculado está subestimado.

      Ingredientes sem compra lançada, que entram na composição mas custam
      R$ 0,00 até a primeira nota ser cadastrada:
        • Coco Ralado — 200 g
        • Amido de Milho — 2 colheres de sopa (~24 g)

      Não cadastrado por não ser item de estoque:
        • Água — 2 xícaras de chá (~480 ml)

      Conversões aplicadas (a fonte usa medidas caseiras):
        • 1 lata de leite condensado = 395 g (peso da embalagem na NFC-e)
        • 1 xícara de chá de ameixa seca ≈ 170 g
        • 1 colher de sopa de amido de milho ≈ 12 g
        Pese os ingredientes uma vez e ajuste, se quiser precisão maior.

      A "Ameixa Seca" do cadastro foi comprada COM caroço e agora tem 18% de
      perda registrada, que é o que cobre o descaroçamento pedido aqui.

      Fonte: apostila impressa ("Recheio de Ameixa com Coco").
    TEXT
    items: [
      [ "Leite Condensado", 790, "g" ],
      [ "Ameixa Seca", 340, "g" ],
      [ "Coco Ralado", 200, "g" ],
      [ "Amido de Milho", 24, "g" ]
    ]
  }
].freeze

RECIPES.each do |attrs|
  items = attrs[:items]
  recipe = Recipe.find_or_create_by!(name: attrs[:name]) do |record|
    record.assign_attributes(attrs.except(:name, :items))
  end

  items.each_with_index do |(ingredient_name, quantity, unit), position|
    ingredient = Ingredient.find_by!(name: ingredient_name)
    next if recipe.items.exists?(component: ingredient)

    recipe.items.create!(component: ingredient, quantity: quantity, unit: unit, position: position)
  end
  puts "  ✓ #{attrs[:name]}"
end

puts "Seeding the composed product..."

# O produto real que as duas receitas acima compõem: a massa e o recheio, um de
# cada por bolo. Fica aqui, e não no catálogo de exemplo do seeds.rb, porque só
# faz sentido junto das receitas que lhe dão custo — sem elas a composição não
# tem o que referenciar.
product = Product.find_or_create_by!(name: "Pão de Ló Branco com Recheio de Ameixa com Coco") do |record|
  record.category = Category.find_by!(slug: "doces")
  record.description = "Pão de ló branco, leve e aerado, recheado com creme de ameixa preta e coco " \
                       "ralado. Massa batida no dia e recheio cozinho em panela, coberto e resfriado " \
                       "antes da montagem. Ideal para aniversários e chás."
  record.price = 75.00
  record.min_quantity = 1
  record.unit = "bolo"
  record.position = 6
  record.active = true
end
puts "  ✓ #{product.name}"

# "fixed": um pão de ló e um recheio por bolo vendido, sem depender do número de
# convidados.
[
  [ "Pão de Ló Branco", 1, "unidade", "fixed" ],
  [ "Recheio de Ameixa com Coco", 1, "unidade", "fixed" ]
].each_with_index do |(recipe_name, quantity, unit, basis), position|
  recipe = Recipe.find_by!(name: recipe_name)
  next if product.components.exists?(component: recipe)

  product.components.create!(component: recipe, quantity: quantity, unit: unit,
                             basis: basis, position: position)
  puts "  ✓ composição: #{recipe_name}"
end

# Só agora, com a composição já montada, os status são aplicados — na mesma ordem
# em que isso aconteceu de verdade: as receitas foram cadastradas, o produto foi
# montado a partir delas, e só depois se percebeu que faltavam ingredientes no
# cadastro. ProductComponent recusa uma receita incompleta na *entrada*, então
# marcar antes impediria a composição de existir; marcar depois é exatamente o
# caso que o status foi feito para representar.
[ "Pão de Ló Branco", "Recheio de Ameixa com Coco" ].each do |recipe_name|
  # O aviso escrito em `notes` é o que originou este status: sem os ingredientes
  # que faltam, o custo calculado sai subestimado.
  Recipe.find_by!(name: recipe_name).update!(status: "incomplete")
end
# O custeio do produto depende dessas duas receitas, então ele fica em revisão.
# Continua ativo e à venda: status é maturidade de custeio, não vitrine.
product.update!(status: "review")
puts "  ✓ status: receitas incompletas, produto em revisão"

# A foto do produto vem de db/seeds/products/, exportada do banco de
# desenvolvimento. Sem o arquivo o card cai no placeholder, como os demais.
unless product.image.attached?
  path = Rails.root.join("db/seeds/products/pao-de-lo-ameixa-coco.jpg")
  if File.exist?(path)
    product.image.attach(io: File.open(path), filename: "pao-de-lo-ameixa-coco.jpg",
                         content_type: "image/jpeg")
    puts "  ✓ imagem do produto"
  else
    puts "  ✗ imagem do produto: #{path} não encontrado"
  end
end
