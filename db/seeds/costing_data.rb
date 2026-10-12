# Ingredientes, compras e receitas reais — extraídos do banco de desenvolvimento
# (notas fiscais de 04–05/09/2026 e as NFC-e 7237 e 6745 de 25/09/2026) e da apostila impressa de confeitaria, cujas
# páginas foram fotografadas. Substitui o conjunto fictício que existia antes,
# para que um `db:seed` reproduza o estado de trabalho real do cadastro de custos.
#
# Parte das receitas entra como `incomplete`: ainda pede ingredientes que não
# existem no cadastro (cacau, chocolate meio amargo, granulado) ou cuja
# quantidade a foto da apostila corta. O custo dessas sai subestimado. O que
# falta em cada uma está descrito no `notes` da própria receita, junto das
# conversões de medida caseira (xícara/colher) para g e ml — o sistema de
# unidades só conhece massa, volume e contagem.
#
# As receitas das três apostilas novas (fotografadas em 25/09/2026) ficam em
# db/seeds/nova_apostila_recipes.rb, carregado no fim deste arquivo.
#
# Idempotente: registros são procurados pelo nome (ingrediente/receita) e, no
# caso das compras, pela combinação ingrediente + data + quantidade + valor, que
# é o que distingue duas notas do mesmo item comprado no mesmo dia.

puts "Seeding ingredient and recipe categories..."

# As mesmas categorias padrão que as migrations CreateIngredientCategories e
# CreateRecipeCategories inserem; repetidas aqui porque um banco criado por
# `db:schema:load` não roda migrations.
%w[Confeitaria Embalagem Hortifruti Laticínios Mercearia Proteína].each do |name|
  IngredientCategory.find_or_create_by!(name: name)
end
[ "Calda", "Cobertura", "Massa Base", "Montagem", "Recheio" ].each do |name|
  RecipeCategory.find_or_create_by!(name: name)
end

puts "Seeding ingredients..."

INGREDIENTS = [
  { name: "Abacaxi", category: "Hortifruti", base_unit: "kg", waste_percentage: 50,
    notes: "Perda estimada de casca, coroa e miolo." },
  { name: "Açúcar Cristal", category: "Mercearia", base_unit: "kg" },
  { name: "Açúcar Refinado", category: "Mercearia", base_unit: "kg" },
  { name: "Ameixa Seca", category: "Mercearia", base_unit: "kg", waste_percentage: 18 },
  { name: "Bicarbonato de Sódio", category: "Mercearia", base_unit: "kg" },
  { name: "Chocolate em Pó 50%", category: "Confeitaria", base_unit: "kg",
    notes: "Usado nas versões mescladas das massas base e no lugar do chocolate 70% e do cacau " \
           "das massas de chocolate e de prestígio; as versões simples não levam chocolate." },
  { name: "Amido de Milho", category: "Mercearia", base_unit: "kg",
    notes: "Criado a partir da receita de Recheio de Ameixa com Coco." },
  { name: "Cenoura", category: "Hortifruti", base_unit: "kg", waste_percentage: 10,
    notes: "Perda estimada de ponta e casca." },
  { name: "Chocolate em Tablete", category: "Confeitaria", base_unit: "unidade" },
  { name: "Coco Ralado", category: "Mercearia", base_unit: "kg",
    notes: "Criado a partir da receita de Recheio de Ameixa com Coco." },
  { name: "Corante em Gel", category: "Confeitaria", base_unit: "unidade" },
  { name: "Creme de Chantilly", category: "Laticínios", base_unit: "l" },
  { name: "Creme de Leite", category: "Laticínios", base_unit: "kg" },
  { name: "Doce de Leite", category: "Laticínios", base_unit: "kg" },
  { name: "Emulsificante", category: "Confeitaria", base_unit: "kg",
    notes: "Comprado como Sorvetina (Selecta), emulsificante para bolos e sorvetes." },
  { name: "Essência de Baunilha", category: "Confeitaria", base_unit: "l" },
  { name: "Farinha de Trigo", category: "Mercearia", base_unit: "kg" },
  { name: "Fermento em Pó Químico", category: "Mercearia", base_unit: "kg" },
  { name: "Fita de Cetim", category: "Embalagem", base_unit: "unidade" },
  { name: "Fubá", category: "Mercearia", base_unit: "kg" },
  { name: "Limão", category: "Hortifruti", base_unit: "kg", waste_percentage: 65,
    notes: "Lançado nas receitas pela quantidade de SUCO (ml ≈ g); a perda de 65% converte " \
           "para o peso do limão inteiro (~35% vira suco). A casca ralada sai dos mesmos " \
           "limões e não tem custo extra." },
  { name: "Leite Condensado", category: "Laticínios", base_unit: "kg" },
  { name: "Leite em Pó Integral", category: "Laticínios", base_unit: "kg" },
  { name: "Leite Integral", category: "Laticínios", base_unit: "l" },
  { name: "Leite Pasteurizado Integral", category: "Laticínios", base_unit: "l" },
  { name: "Manga", category: "Hortifruti", base_unit: "kg", waste_percentage: 35,
    notes: "Lançada pela polpa; a perda cobre casca e caroço." },
  { name: "Margarina com Sal", category: "Laticínios", base_unit: "kg" },
  { name: "Óleo de Soja", category: "Mercearia", base_unit: "l" },
  { name: "Ovo Branco Grande", category: "Proteína", base_unit: "unidade" },
  { name: "Paçoca", category: "Confeitaria", base_unit: "kg" },
  { name: "Papel Manteiga", category: "Embalagem", base_unit: "unidade" },
  { name: "Sacola de Papel G", category: "Embalagem", base_unit: "unidade" },
  { name: "Sacola de Papel M", category: "Embalagem", base_unit: "unidade" },
  { name: "Sal Refinado", category: "Mercearia", base_unit: "kg" }
].freeze

INGREDIENTS.each do |attrs|
  Ingredient.find_or_create_by!(name: attrs[:name]) do |ingredient|
    ingredient.assign_attributes(attrs.except(:name, :category))
    ingredient.category = IngredientCategory.find_by!(name: attrs[:category])
  end
  puts "  ✓ #{attrs[:name]}"
end

puts "Seeding household measure conversions..."

# Tabela de medidas caseiras (Admin → Configurações). Os padrões são os volumes
# da tabela de medidas da apostila (p. 8–9) e já vêm da migration; as exceções
# são o peso de cada medida para os ingredientes secos, as mesmas usadas nas
# conversões descritas nas notas das receitas abaixo.
MeasureConversion.ensure_defaults!

MEASURE_EXCEPTIONS = {
  "Açúcar Cristal" => { "xicara" => 180, "colher_sopa" => 12, "colher_cha" => 4 },
  "Açúcar Refinado" => { "xicara" => 180, "colher_sopa" => 12, "colher_cha" => 4 },
  "Farinha de Trigo" => { "xicara" => 120, "colher_sopa" => 7.5 },
  "Chocolate em Pó 50%" => { "colher_sopa" => 6 },
  "Fermento em Pó Químico" => { "colher_sopa" => 12 },
  "Amido de Milho" => { "colher_sopa" => 12 },
  "Emulsificante" => { "colher_sopa" => 14 },
  "Leite em Pó Integral" => { "xicara" => 100, "colher_sopa" => 6 },
  "Bicarbonato de Sódio" => { "colher_cafe" => 3 },
  "Margarina com Sal" => { "colher_sopa" => 15 },
  "Limão" => { "colher_sopa" => 15 } # suco: 15 ml ≈ 15 g
}.freeze

MEASURE_EXCEPTIONS.each do |ingredient_name, measures|
  ingredient = Ingredient.find_by!(name: ingredient_name)
  measures.each do |measure, grams|
    MeasureConversion.find_or_create_by!(ingredient: ingredient, measure: measure) do |conversion|
      conversion.quantity = grams
      conversion.unit = "g"
    end
  end
  puts "  ✓ #{ingredient_name}"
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
  [ "Fita de Cetim", 1, "unidade", 5.75, "MOREIRA DE AGUIAR E AGUIAR LTDA", "2026-09-05" ],
  # NFC-e 7237, série 312. Só os itens que alguma receita usa; o resto da nota
  # (requeijão, uva, torrada, atum, maionese, biscoito, higiene) fica de fora.
  [ "Leite Condensado", 0.395, "kg", 5.47, "N. BEVILACQUA JUNIOR LTDA", "2026-09-25" ],
  [ "Fubá", 0.5, "kg", 1.99, "N. BEVILACQUA JUNIOR LTDA", "2026-09-25" ],
  [ "Óleo de Soja", 0.9, "l", 6.95, "N. BEVILACQUA JUNIOR LTDA", "2026-09-25" ],
  [ "Paçoca", 0.3, "kg", 10.29, "N. BEVILACQUA JUNIOR LTDA", "2026-09-25" ],
  [ "Açúcar Refinado", 1, "kg", 5.79, "N. BEVILACQUA JUNIOR LTDA", "2026-09-25" ],
  [ "Bicarbonato de Sódio", 0.028, "kg", 1.99, "N. BEVILACQUA JUNIOR LTDA", "2026-09-25" ],
  [ "Chocolate em Pó 50%", 0.2, "kg", 13.49, "N. BEVILACQUA JUNIOR LTDA", "2026-09-25" ],
  [ "Essência de Baunilha", 0.03, "l", 6.29, "N. BEVILACQUA JUNIOR LTDA", "2026-09-25" ],
  [ "Emulsificante", 0.2, "kg", 13.89, "N. BEVILACQUA JUNIOR LTDA", "2026-09-25" ],
  [ "Margarina com Sal", 0.25, "kg", 4.99, "N. BEVILACQUA JUNIOR LTDA", "2026-09-25" ],
  # NFC-e 6745, série 311. Só os itens que alguma receita usa; o resto da nota
  # (laranja, banana, tomate, abacate, legumes, carnes, tapioca, luva) fica de fora.
  [ "Abacaxi", 1.475, "kg", 8.78, "N. BEVILACQUA JUNIOR LTDA", "2026-09-25" ],
  [ "Cenoura", 0.88, "kg", 4.83, "N. BEVILACQUA JUNIOR LTDA", "2026-09-25" ],
  [ "Limão", 0.575, "kg", 5.74, "N. BEVILACQUA JUNIOR LTDA", "2026-09-25" ],
  [ "Manga", 1.375, "kg", 10.99, "N. BEVILACQUA JUNIOR LTDA", "2026-09-25" ],
  [ "Leite Integral", 1, "l", 6.79, "N. BEVILACQUA JUNIOR LTDA", "2026-09-25" ],
  [ "Ovo Branco Grande", 30, "unidade", 14.99, "N. BEVILACQUA JUNIOR LTDA", "2026-09-25" ],
  # Compras do fornecedor Nilo, lançadas à mão no admin.
  [ "Coco Ralado", 1, "kg", 55.81, "Nilo", "2026-09-25" ],
  [ "Amido de Milho", 1, "kg", 34.20, "Nilo", "2026-09-26" ]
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
      Não cadastrado por não ser item de estoque:
        • Água — 45 ml (sem custo relevante)

      Conversões aplicadas (a fonte não dá medida em massa nem volume para as
      colheres, então são estimativas; pese uma vez e ajuste):
        • 1/2 colher de essência de baunilha — lida como colher de sopa, a
          mesma do emulsificante na linha de baixo: ≈ 7,5 ml
        • 1/2 colher de sopa de emulsificante (Sorvetina) ≈ 7 g
        • 1/2 colher de fermento — também lida como colher de sopa (12 g,
          como nas demais massas): ≈ 6 g

      Baunilha, emulsificante e açúcar refinado vêm da NFC-e 7237 de
      25/09/2026.

      Fonte: apostila impressa, página 13 ("Pão de Ló Branco").
    TEXT
    items: [
      [ "Ovo Branco Grande", 3, "unidade" ],
      [ "Farinha de Trigo", 130, "g" ],
      [ "Açúcar Refinado", 90, "g" ],
      [ "Fermento em Pó Químico", 6, "g" ],
      [ "Essência de Baunilha", 7.5, "ml" ],
      [ "Emulsificante", 7, "g" ]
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
  },
  # ---------------------------------------------------------------------------
  # Receitas da apostila fotografada (~/Pictures/Receitas/). O status de cada
  # uma é aplicado mais abaixo: as que ainda não têm no cadastro todos os
  # ingredientes que a fonte pede entram como `incomplete`.
  #
  # Conversão das medidas caseiras (a apostila declara "*Xícara 240ml" na página
  # do Prestígio, que é a âncora do resto). São os valores de MEASURE_EXCEPTIONS
  # acima, a tabela de Admin → Configurações:
  #   1 xícara de farinha ≈ 120 g   1 xícara de açúcar ≈ 180 g
  #   1 xícara de óleo/leite = 240 ml
  #   1 colher (sopa) de fermento ≈ 12 g   de cacau ≈ 6 g   de margarina ≈ 15 g
  #   1 colher (café) de bicarbonato ≈ 3 g   1 lata de leite condensado = 395 g
  # ---------------------------------------------------------------------------
  {
    name: "Bolo Caseiro de Baunilha com Amendoim",
    category: "Massa Base",
    yield_quantity: 1,
    yield_unit: "unidade",
    prep_time_minutes: 45,
    instructions: <<~TEXT.strip,
      1. Na batedeira, bata os ovos, o açúcar e a margarina em velocidade alta até a massa dobrar de volume;
      2. Acrescente o creme de leite e a essência de baunilha e bata mais um pouco, até misturar bem. A massa parece talhar nesse ponto, mas acerta no final;
      3. Intercale farinha, amendoim e fermento, misturando com fuê ou colher grande até ficar homogênea. É uma massa pesada, não fica líquida;
      4. Bata na batedeira em velocidade alta por mais 10 segundos;
      5. Despeje na forma untada e enfarinhada;
      6. Asse em forno pré-aquecido a 180 °C por cerca de 30 minutos.
    TEXT
    notes: <<~TEXT.strip,
      Substituição aplicada:
        • A fonte pede apenas "açúcar"; foi usado o "Açúcar Cristal" do cadastro.
        • A fonte pede apenas "margarina"; foi usada a "Margarina com Sal".
        • A fonte aceita "amendoim triturado ou paçoca"; foi usada a "Paçoca"
          (NFC-e 7237 de 25/09/2026).

      Conversões aplicadas:
        • 1 colher (sopa) de fermento químico ≈ 12 g
        • 1 colher (sopa) de essência de baunilha ≈ 15 ml
        • 200 ml de creme de leite lançados como 200 g (densidade ≈ 1)

      Fonte: apostila impressa fotografada ("Bolo caseiro de baunilha com amendoim").
    TEXT
    items: [
      [ "Ovo Branco Grande", 6, "unidade" ],
      [ "Farinha de Trigo", 400, "g" ],
      [ "Açúcar Cristal", 400, "g" ],
      [ "Margarina com Sal", 200, "g" ],
      [ "Creme de Leite", 200, "g" ],
      [ "Fermento em Pó Químico", 12, "g" ],
      [ "Paçoca", 100, "g" ],
      [ "Essência de Baunilha", 15, "ml" ]
    ]
  },
  {
    name: "Bolo Caseiro de Fubá",
    category: "Massa Base",
    yield_quantity: 1,
    yield_unit: "unidade",
    prep_time_minutes: 45,
    instructions: <<~TEXT.strip,
      1. No liquidificador, bata os ovos, o açúcar, o óleo e o leite por aproximadamente 4 minutos;
      2. Acrescente a farinha, o fubá e o fermento e bata até ficar homogêneo;
      3. Despeje em forma untada e enfarinhada;
      4. Asse em forno pré-aquecido por 40 a 45 minutos.
    TEXT
    notes: <<~TEXT.strip,
      ⚠️ RECEITA INCOMPLETA — o custo calculado está subestimado.

      ⚠️ ATENÇÃO: a foto da apostila CORTA a lista de ingredientes no pé da
      página. A lista abaixo pode não ser a lista completa — reconfira contra a
      página impressa antes de usar este custo para formar preço.

      Ingredientes que a foto não mostra por inteiro e, por isso, NÃO entram
      no custeio:
        • Fubá — já cadastrado e com compra (NFC-e 7237 de 25/09/2026), mas a
          quantidade não aparece na foto. É o ingrediente que dá nome à
          receita; sem ele o custo está especialmente incompleto. Acrescente o
          item assim que a quantidade for conferida na página impressa.
        • Fermento — provável, mas cortado na foto

      O óleo (200 ml) e o açúcar refinado pedidos pela fonte vêm da NFC-e 7237.

      Fonte: apostila impressa fotografada ("Bolo Caseiro De Fubá") — página cortada.
    TEXT
    items: [
      [ "Ovo Branco Grande", 3, "unidade" ],
      [ "Leite Integral", 250, "ml" ],
      [ "Açúcar Refinado", 200, "g" ],
      [ "Farinha de Trigo", 200, "g" ],
      [ "Óleo de Soja", 200, "ml" ]
    ]
  },
  {
    name: "Bolo Caseiro 2 Amores — Massa de Chocolate",
    category: "Massa Base",
    yield_quantity: 1,
    yield_unit: "unidade",
    prep_time_minutes: 60,
    instructions: <<~TEXT.strip,
      1. Na batedeira, bata os ovos, o açúcar e a margarina gelada em velocidade alta até dobrar de volume;
      2. Coloque o leite e bata mais um pouco. A massa fica com aspecto de talhada nesse momento — é assim mesmo;
      3. Adicione a farinha, o chocolate em pó e o fermento aos poucos, misturando delicadamente do meio para as bordas com fuê ou colher grande;
      4. Depois de bem misturada, bata em velocidade máxima por mais 10 segundos;
      5. Para a montagem do bolo 2 amores: separe metade desta massa e metade da massa branca, despeje as duas ao mesmo tempo na forma untada e enfarinhada;
      6. Asse em forno pré-aquecido a 180 °C por 40 a 50 minutos. Faça o teste do palito.
    TEXT
    notes: <<~TEXT.strip,
      Substituições aplicadas:
        • A fonte pede "margarina gelada"; foi usada a "Margarina com Sal".
        • A fonte pede 50 g de chocolate em pó 70% cacau; a produção usa 100 g
          do "Chocolate em Pó 50%" (item lançado à mão no admin).

      Conversões aplicadas:
        • 1/2 colher (sopa) de fermento químico ≈ 6 g

      Par desta receita: "Bolo Caseiro 2 Amores — Massa Branca". O bolo montado
      usa METADE de cada uma das duas massas.

      Fonte: apostila impressa fotografada ("Ingredientes massa de chocolate").
    TEXT
    items: [
      [ "Ovo Branco Grande", 3, "unidade" ],
      [ "Farinha de Trigo", 200, "g" ],
      [ "Açúcar Refinado", 200, "g" ],
      [ "Margarina com Sal", 100, "g" ],
      [ "Leite Integral", 100, "ml" ],
      [ "Fermento em Pó Químico", 6, "g" ],
      [ "Chocolate em Pó 50%", 100, "g" ]
    ]
  },
  {
    name: "Bolo Caseiro 2 Amores — Massa Branca",
    category: "Massa Base",
    yield_quantity: 1,
    yield_unit: "unidade",
    prep_time_minutes: 60,
    instructions: <<~TEXT.strip,
      1. Na batedeira, bata os ovos, o açúcar e a margarina gelada em velocidade alta até dobrar de volume;
      2. Coloque o leite e bata mais um pouco. A massa fica com aspecto de talhada nesse momento — é assim mesmo;
      3. Adicione a farinha, a essência de baunilha e o fermento aos poucos, misturando delicadamente do meio para as bordas com fuê ou colher grande;
      4. Depois de bem misturada, bata em velocidade máxima por mais 10 segundos;
      5. Para a montagem do bolo 2 amores: separe metade desta massa e metade da massa de chocolate, despeje as duas ao mesmo tempo na forma untada e enfarinhada;
      6. Asse em forno pré-aquecido a 180 °C por 40 a 50 minutos. Faça o teste do palito.
    TEXT
    notes: <<~TEXT.strip,
      Substituição aplicada:
        • A fonte pede "margarina gelada"; foi usada a "Margarina com Sal".

      Conversões aplicadas:
        • 1/2 colher (sopa) de fermento químico ≈ 6 g
        • 1 colher (sopa) de essência de baunilha ≈ 15 ml

      Par desta receita: "Bolo Caseiro 2 Amores — Massa de Chocolate". O bolo
      montado usa METADE de cada uma das duas massas.

      Fonte: apostila impressa fotografada ("Ingredientes massa branca").
    TEXT
    items: [
      [ "Ovo Branco Grande", 3, "unidade" ],
      [ "Farinha de Trigo", 200, "g" ],
      [ "Açúcar Refinado", 200, "g" ],
      [ "Margarina com Sal", 100, "g" ],
      [ "Leite Integral", 100, "ml" ],
      [ "Fermento em Pó Químico", 6, "g" ],
      [ "Essência de Baunilha", 15, "ml" ]
    ]
  },
  {
    name: "Massa Base para Bolo de Prestígio",
    category: "Massa Base",
    yield_quantity: 1,
    yield_unit: "unidade",
    prep_time_minutes: 45,
    instructions: <<~TEXT.strip,
      1. Na batedeira, adicione os ovos, o açúcar e o óleo e bata até dobrar de volume;
      2. Em seguida coloque o leite e bata um pouco até a massa ficar lisa;
      3. Vá adicionando a farinha de trigo peneirada, o cacau, o fermento e o bicarbonato aos poucos, misturando com fuê até a massa juntar;
      4. Pode bater 10 segundos na batedeira, sem medo de estragar o fermento;
      5. Asse em forno pré-aquecido. Esta é a massa "molhadinha", que vai com recheio bem cremoso.
    TEXT
    notes: <<~TEXT.strip,
      O óleo e o bicarbonato vêm da NFC-e 7237 de 25/09/2026.

      Substituições aplicadas:
        • A fonte pede apenas "açúcar"; foi usado o "Açúcar Cristal" do cadastro.
        • A fonte pede 4 colheres (sopa) de cacau em pó (~24 g); a produção usa
          90 g do "Chocolate em Pó 50%" (item lançado à mão no admin).

      Conversões aplicadas (a fonte usa medidas caseiras; xícara = 240 ml
      declarada na própria apostila):
        • 1 xícara de açúcar ≈ 180 g
        • 2 xícaras de farinha de trigo ≈ 240 g
        • 1 colher (sopa) de fermento ≈ 12 g
        • 1/2 xícara de óleo = 120 ml
        • 1 colher (café) de bicarbonato ≈ 3 g

      O recheio, a calda e a cobertura desta receita estão em
      "Recheio de Prestígio".

      Fonte: apostila impressa fotografada ("MASSA PARA BOLO DE PRESTIGIO — MASSA BASE").
    TEXT
    items: [
      [ "Ovo Branco Grande", 3, "unidade" ],
      [ "Açúcar Cristal", 180, "g" ],
      [ "Farinha de Trigo", 240, "g" ],
      [ "Fermento em Pó Químico", 12, "g" ],
      [ "Óleo de Soja", 120, "ml" ],
      [ "Bicarbonato de Sódio", 3, "g" ],
      [ "Chocolate em Pó 50%", 90, "g" ]
    ]
  },
  {
    name: "Recheio de Prestígio",
    category: "Recheio",
    yield_quantity: 1,
    yield_unit: "unidade",
    prep_time_minutes: 30,
    instructions: <<~TEXT.strip,
      1. Leve ao fogo o leite condensado com o coco ralado, mexendo até engrossar;
      2. Fora do fogo, acrescente o creme de leite e misture até ficar cremoso;
      3. Deixe esfriar antes de rechear o bolo.
    TEXT
    notes: <<~TEXT.strip,
      ⚠️ RECEITA INCOMPLETA — o custo calculado está subestimado.

      A CALDA e a COBERTURA da fonte NÃO foram cadastradas como itens, porque
      seus ingredientes não existem no cadastro:
        Calda:      500 ml de leite, 3 colheres (sopa) de açúcar,
                    3 colheres (sopa) de cacau
        Cobertura:  200 g de chocolate meio amargo,
                    200 ml de creme de leite (150 ml se fresco)
        Faltam no cadastro: cacau em pó e chocolate meio amargo.

      Conversões aplicadas:
        • 2 latas de leite condensado = 790 g (395 g por lata, peso da embalagem)
        • 400 ml de creme de leite lançados como 400 g (densidade ≈ 1)
        • A fonte permite 400 ml de creme de leite de caixinha OU 150 ml de creme
          de leite fresco (2 caixinhas); foi adotada a primeira opção.

      Massa correspondente: "Massa Base para Bolo de Prestígio".

      Fonte: apostila impressa fotografada ("Recheio" / "Calda" / "Cobertura").
    TEXT
    items: [
      [ "Leite Condensado", 790, "g" ],
      [ "Coco Ralado", 160, "g" ],
      [ "Creme de Leite", 400, "g" ]
    ]
  },
  {
    name: "Massa Básica para 5 Bolos de 19 cm",
    category: "Massa Base",
    yield_quantity: 5,
    yield_unit: "unidade",
    prep_time_minutes: 60,
    instructions: <<~TEXT.strip,
      1. No liquidificador, adicione os ovos, o açúcar, o óleo e o leite e bata por aproximadamente 4 minutos;
      2. Logo em seguida adicione a farinha e o fermento e bata mais até que tudo fique homogêneo e misturado;
      3. Despeje a massa em uma forma já untada e enfarinhada;
      4. Leve ao forno pré-aquecido entre 40 e 45 minutos.
    TEXT
    notes: <<~TEXT.strip,
      Substituição aplicada:
        • A fonte pede apenas "açúcar"; foi usado o "Açúcar Cristal" do cadastro.
        • A fonte pede apenas "óleo"; foi usado o "Óleo de Soja" (NFC-e 7237
          de 25/09/2026).

      Esta receita RENDE 5 BOLOS de 19 cm de diâmetro — o rendimento está
      cadastrado como 5 unidades, então o custo por unidade já sai por bolo.

      Fonte: apostila impressa fotografada
      ("RECEITA MASSA BÁSICA PARA 5 BOLOS DE 19CM DE DIÂMETRO").
    TEXT
    items: [
      [ "Ovo Branco Grande", 10, "unidade" ],
      [ "Açúcar Cristal", 800, "g" ],
      [ "Leite Integral", 535, "ml" ],
      [ "Farinha de Trigo", 800, "g" ],
      [ "Fermento em Pó Químico", 35, "g" ],
      [ "Óleo de Soja", 450, "ml" ]
    ]
  },
  {
    name: "Massa Base que Rende 4 Bolos de 16 cm",
    category: "Massa Base",
    yield_quantity: 4,
    yield_unit: "unidade",
    prep_time_minutes: 60,
    instructions: <<~TEXT.strip,
      1. No liquidificador, adicione os ovos, o açúcar e o óleo e bata por aproximadamente 4 minutos;
      2. Logo em seguida adicione a farinha e o fermento e bata mais até que tudo fique homogêneo e misturado;
      3. Despeje a massa em uma forma já untada e enfarinhada;
      4. Leve ao forno pré-aquecido entre 40 e 45 minutos;
      5. Para a versão MESCLADA: acrescente 2 colheres de chocolate 50% em metade da massa.
    TEXT
    notes: <<~TEXT.strip,
      ⚠️ RECEITA INCOMPLETA — o custo calculado está subestimado.

      Ingredientes da receita original que ainda NÃO existem no cadastro e,
      por isso, não entram no custeio:
        • Chocolate granulado — 3 colheres (sopa)   [parte "Mesclar"]

      Cadastrado, mas fora dos itens por ser só da versão MESCLADA (a versão
      simples está completa):
        • Chocolate em Pó 50% — 5 colheres (sopa)   [parte "Mesclar"]
          + 2 colheres (sopa) a mais na versão MESCLADA
          (NFC-e 7237 de 25/09/2026)

      Substituição aplicada:
        • A fonte pede "açúcar" em xícaras; foi usado o "Açúcar Cristal".
        • A fonte pede "margarina"; foi usada a "Margarina com Sal".

      Conversões aplicadas (xícara de chá = 240 ml, declarada na apostila):
        • 3 xícaras de chá de açúcar ≈ 540 g
        • 5 xícaras de chá de farinha de trigo ≈ 600 g
        • 2 colheres (sopa) rasas de fermento químico ≈ 24 g

      Esta receita RENDE 4 BOLOS de 16 cm de diâmetro — o rendimento está
      cadastrado como 4 unidades.

      Fonte: apostila impressa fotografada
      ("BASE QUE RENDE 4 BOLO DE 16 cm DE DIAMETRO").
    TEXT
    items: [
      [ "Margarina com Sal", 250, "g" ],
      [ "Açúcar Cristal", 540, "g" ],
      [ "Ovo Branco Grande", 6, "unidade" ],
      [ "Farinha de Trigo", 600, "g" ],
      [ "Leite Integral", 250, "ml" ],
      [ "Fermento em Pó Químico", 24, "g" ]
    ]
  },
  {
    name: "Massa Base de Bolo Caseiro Artesanal",
    category: "Massa Base",
    yield_quantity: 1,
    yield_unit: "unidade",
    prep_time_minutes: 45,
    instructions: <<~TEXT.strip,
      1. No liquidificador, adicione os ovos, o açúcar e o óleo e bata por aproximadamente 4 minutos;
      2. Logo em seguida adicione a farinha e o fermento e bata mais até que tudo fique homogêneo e misturado;
      3. Despeje a massa em uma forma já untada e enfarinhada;
      4. Leve ao forno pré-aquecido entre 40 e 45 minutos;
      5. Para BOLO MESCLADO: acrescente 30 g de chocolate em pó 50% (3 colheres) em metade da massa.
    TEXT
    notes: <<~TEXT.strip,
      ⚠️ RECEITA INCOMPLETA — o custo calculado está subestimado.

      Cadastrado, mas fora dos itens por ser só da versão MESCLADA (a versão
      simples está completa):
        • Chocolate em Pó 50% — 30 g (NFC-e 7237 de 25/09/2026)

      Substituição aplicada:
        • A fonte pede "margarina ou manteiga"; foi usada a "Margarina com Sal"
          do cadastro, que é a que existe.
        • A fonte pede "leite morno" e "farinha de trigo tradicional"; foram
          usados o "Leite Integral" e a "Farinha de Trigo" do cadastro.

      Esta é a base declarada como "BASE TOTAL DE BOLOS CASERINHOS" na apostila.

      Fonte: apostila impressa fotografada
      ("MASSA BASE DE BOLO CASEIRO ARTESANAIS").
    TEXT
    items: [
      [ "Ovo Branco Grande", 2, "unidade" ],
      [ "Margarina com Sal", 70, "g" ],
      [ "Açúcar Refinado", 130, "g" ],
      [ "Leite Integral", 100, "ml" ],
      [ "Farinha de Trigo", 150, "g" ],
      [ "Fermento em Pó Químico", 7, "g" ]
    ]
  },
  {
    name: "Massa Básica para 1 Bolo",
    category: "Massa Base",
    yield_quantity: 1,
    yield_unit: "unidade",
    prep_time_minutes: 45,
    instructions: <<~TEXT.strip,
      1. No liquidificador, adicione os ovos, o açúcar, o óleo e o leite e bata por aproximadamente 4 minutos;
      2. Logo em seguida adicione a farinha e o fermento e bata mais até que tudo fique homogêneo e misturado;
      3. Despeje a massa em uma forma já untada e enfarinhada;
      4. Leve ao forno pré-aquecido entre 40 e 45 minutos.
    TEXT
    notes: <<~TEXT.strip,
      Substituição aplicada:
        • A fonte pede apenas "açúcar"; foi usado o "Açúcar Cristal" do cadastro.
        • A fonte pede apenas "óleo"; foi usado o "Óleo de Soja" (NFC-e 7237
          de 25/09/2026).

      A fonte dá as quantidades em peso E em medida caseira ("150g de açúcar ou
      1/2 xícara", "140g de farinha ou 1 xícara", "6g de fermento ou 1/3 de
      colher de sopa"). Foi adotado o PESO, que é o dado mais preciso dos dois.

      Fonte: apostila impressa fotografada ("RECEITA MASSA BÁSICA PARA 1 BOLO").
    TEXT
    items: [
      [ "Ovo Branco Grande", 2, "unidade" ],
      [ "Açúcar Cristal", 150, "g" ],
      [ "Leite Integral", 100, "ml" ],
      [ "Farinha de Trigo", 140, "g" ],
      [ "Fermento em Pó Químico", 6, "g" ],
      [ "Óleo de Soja", 100, "ml" ]
    ]
  },
  {
    name: "Massa Base Caseira (4 ovos)",
    category: "Massa Base",
    yield_quantity: 1,
    yield_unit: "unidade",
    prep_time_minutes: 45,
    instructions: <<~TEXT.strip,
      1. Na batedeira, adicione os ovos, o açúcar e a margarina e bata até dobrar de volume;
      2. Em seguida coloque o leite e bata um pouco até a massa ficar lisa;
      3. Vá adicionando a farinha de trigo peneirada, a essência de baunilha e o fermento aos poucos, misturando com fuê até a massa juntar;
      4. Pode bater 10 segundos na batedeira, sem medo de estragar o fermento.
    TEXT
    notes: <<~TEXT.strip,
      ⚠️ RECEITA INCOMPLETA — o custo calculado está subestimado.

      ⚠️ ATENÇÃO: a foto da apostila CORTA a lista de ingredientes logo após
      "1 xícara de leite". A lista abaixo está PARCIAL — reconfira contra a
      página impressa antes de usar este custo para formar preço. Pelo modo de
      preparo, a receita ainda leva pelo menos farinha de trigo, fermento e
      essência de baunilha, em quantidades que a foto não mostra.

      Ingrediente com ALTERNATIVA na fonte, não cadastrado por isso:
        • "1 xícara de óleo OU margarina" (~240 ml / ~225 g). Os dois existem
          no cadastro ("Óleo de Soja" e "Margarina com Sal"); como a fonte deixa
          a escolha em aberto, nenhum foi lançado, para não escolher por conta
          própria. Defina qual é usada na prática e acrescente o item.

      Outros ingredientes citados no preparo e ausentes desta lista, todos já
      cadastrados, mas com quantidade cortada na foto:
        • Farinha de trigo
        • Fermento
        • Essência de baunilha

      Conversões aplicadas (xícara = 240 ml):
        • 1 xícara de açúcar ≈ 180 g
        • 1 xícara de leite = 240 ml

      Fonte: apostila impressa fotografada ("MASSA BASE CASEIRA:") — página cortada.
    TEXT
    items: [
      [ "Ovo Branco Grande", 4, "unidade" ],
      [ "Açúcar Cristal", 180, "g" ],
      [ "Leite Integral", 240, "ml" ]
    ]
  },
  # Cadastrada à mão no admin, para o Bolo de Abacaxi Belga.
  {
    name: "Recheio Creme Belga com Abacaxi",
    category: "Recheio",
    yield_quantity: 1,
    yield_unit: "porcao",
    items: [
      [ "Abacaxi", 1.5, "kg" ],
      [ "Amido de Milho", 90, "g" ],
      [ "Leite Integral", 500, "ml" ],
      [ "Leite Condensado", 395, "g" ],
      [ "Creme de Leite", 200, "g" ],
      [ "Ovo Branco Grande", 3, "unidade" ],
      [ "Essência de Baunilha", 5, "ml" ]
    ]
  }
].freeze

RECIPES.each do |attrs|
  items = attrs[:items]
  # Nasce `complete` para poder entrar nos produtos abaixo; o status real é
  # aplicado depois da composição.
  recipe = Recipe.find_or_create_by!(name: attrs[:name]) do |record|
    record.assign_attributes(attrs.except(:name, :items, :category))
    record.category = RecipeCategory.find_by!(name: attrs[:category])
    record.status = "complete"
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

# Produtos cadastrados à mão no admin, sem foto. A composição de cada um entra
# aqui, antes dos status, pelo mesmo motivo do produto acima. A Calda de Leite
# Condensado do Bolo de Prestígio só existe na nova apostila e entra no fim do
# arquivo, depois que ela é carregada.
MANUAL_PRODUCTS = [
  {
    attrs: { name: "Bolo de Prestígio com Recheio de Coco", price: 80.38, unit: "unidade",
             active: true, status: "complete" },
    components: [ [ "Massa Base para Bolo de Prestígio", 1, "unidade" ],
                  [ "Recheio de Prestígio", 1, "unidade" ] ]
  },
  {
    attrs: { name: "Bolo de Morango", price: 90.00, unit: "unidade", active: false, status: "incomplete" },
    components: [ [ "Massa Básica para 1 Bolo", 1, "unidade" ] ]
  },
  {
    attrs: { name: "Bolo de Abacaxi Belga", price: 72.64, unit: "unidade", active: true, status: "complete" },
    components: [ [ "Massa Básica para 1 Bolo", 1, "unidade" ],
                  [ "Recheio Creme Belga com Abacaxi", 1, "porcao" ] ]
  }
].freeze

def compose_product(product, components)
  components.each do |recipe_name, quantity, unit|
    recipe = Recipe.find_by!(name: recipe_name)
    next if product.components.exists?(component: recipe)

    product.components.create!(component: recipe, quantity: quantity, unit: unit,
                               basis: "fixed", position: product.components.count)
    puts "  ✓ composição de #{product.name}: #{recipe_name}"
  end
end

MANUAL_PRODUCTS.each do |entry|
  manual = Product.find_or_create_by!(name: entry[:attrs][:name]) do |record|
    record.assign_attributes(entry[:attrs].except(:name))
    record.category = Category.find_by!(slug: "doces")
    record.min_quantity = 1
    record.position = 0
  end
  compose_product(manual, entry[:components])
  puts "  ✓ #{manual.name}"
end

# Só agora, com a composição já montada, os status são aplicados — na mesma ordem
# em que isso aconteceu de verdade: as receitas foram cadastradas, o produto foi
# montado a partir delas, e só depois se percebeu que faltavam ingredientes no
# cadastro. ProductComponent recusa uma receita incompleta na *entrada*, então
# marcar antes impediria a composição de existir; marcar depois é exatamente o
# caso que o status foi feito para representar.
# As `incomplete` ainda pedem ingredientes fora do cadastro, sem compra ou com
# quantidade cortada na foto — cada `notes` lista os seus. As `complete` passaram
# a ter tudo depois da NFC-e de 25/09/2026 (óleo, baunilha, paçoca, emulsificante,
# açúcar refinado, bicarbonato), das compras de coco ralado e amido e da troca
# do cacau pelo Chocolate em Pó 50% nas massas de chocolate e de prestígio.
{
  "Pão de Ló Branco" => "complete",
  "Recheio de Ameixa com Coco" => "complete",
  "Bolo Caseiro de Baunilha com Amendoim" => "complete",
  "Bolo Caseiro de Fubá" => "incomplete",
  "Bolo Caseiro 2 Amores — Massa de Chocolate" => "complete",
  "Bolo Caseiro 2 Amores — Massa Branca" => "complete",
  "Massa Base para Bolo de Prestígio" => "complete",
  "Recheio de Prestígio" => "incomplete",
  "Massa Básica para 5 Bolos de 19 cm" => "complete",
  "Massa Base que Rende 4 Bolos de 16 cm" => "incomplete",
  "Massa Base de Bolo Caseiro Artesanal" => "incomplete",
  "Massa Básica para 1 Bolo" => "complete",
  "Massa Base Caseira (4 ovos)" => "incomplete"
}.each do |recipe_name, status|
  Recipe.find_by!(name: recipe_name).update!(status: status)
end
# O produto ficou em revisão enquanto o Recheio de Ameixa com Coco estava
# incompleto, e segue assim até alguém revisar o custeio. Continua ativo e à
# venda: status é maturidade de custeio, não vitrine.
product.update!(status: "review")
puts "  ✓ status: receitas aplicadas, produto em revisão"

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

puts "Attaching recipe images..."

# Mesma regra das categorias e do produto: um arquivo local em
# db/seeds/recipes/<slug>.jpg tem prioridade; na falta dele, uma imagem de
# exemplo (Unsplash, livre para uso) é baixada. Imagem ausente ou inacessível
# degrada para o placeholder do card, sem interromper o seed.
#
# "Pão de Ló Branco" e "Recheio de Ameixa com Coco" têm as fotos reais da
# produção, versionadas em db/seeds/recipes/. As demais são ilustrativas: a
# apostila foi fotografada página a página, não prato a prato.
require "open-uri"

RECIPE_IMAGE_URLS = {
  "Pão de Ló Branco" => "https://images.unsplash.com/photo-1578985545062-69928b1d9587?w=800",
  "Recheio de Ameixa com Coco" => "https://images.unsplash.com/photo-1488477181946-6428a0291777?w=800",
  "Bolo Caseiro de Baunilha com Amendoim" => "https://images.unsplash.com/photo-1519869325930-281384150729?w=800",
  "Bolo Caseiro de Fubá" => "https://images.unsplash.com/photo-1509440159596-0249088772ff?w=800",
  "Bolo Caseiro 2 Amores — Massa de Chocolate" => "https://images.unsplash.com/photo-1606313564200-e75d5e30476c?w=800",
  "Bolo Caseiro 2 Amores — Massa Branca" => "https://images.unsplash.com/photo-1535141192574-5d4897c12636?w=800",
  "Massa Base para Bolo de Prestígio" => "https://images.unsplash.com/photo-1571115177098-24ec42ed204d?w=800",
  "Recheio de Prestígio" => "https://images.unsplash.com/photo-1481391319762-47dff72954d9?w=800",
  "Massa Básica para 5 Bolos de 19 cm" => "https://images.unsplash.com/photo-1464349095431-e9a21285b5f3?w=800",
  "Massa Base que Rende 4 Bolos de 16 cm" => "https://images.unsplash.com/photo-1486427944299-d1955d23e34d?w=800",
  "Massa Base de Bolo Caseiro Artesanal" => "https://images.unsplash.com/photo-1558961363-fa8fdf82db35?w=800",
  "Massa Básica para 1 Bolo" => "https://images.unsplash.com/photo-1562440499-64c9a111f713?w=800",
  "Massa Base Caseira (4 ovos)" => "https://images.unsplash.com/photo-1587668178277-295251f900ce?w=800"
}.freeze

RECIPE_IMAGE_URLS.each do |recipe_name, url|
  # `find_by` e não `find_by!`: uma receita renomeada à mão não deve derrubar o
  # seed inteiro por causa de uma foto ilustrativa.
  recipe = Recipe.find_by(name: recipe_name)
  next if recipe.nil? || recipe.image.attached?

  slug = recipe_name.parameterize
  path = Rails.root.join("db/seeds/recipes/#{slug}.jpg")

  if File.exist?(path)
    recipe.image.attach(io: File.open(path), filename: "#{slug}.jpg", content_type: "image/jpeg")
    puts "  ✓ #{recipe_name} (local)"
  else
    begin
      file = URI.open(url)
      recipe.image.attach(io: file, filename: "#{slug}.jpg", content_type: "image/jpeg")
      puts "  ✓ #{recipe_name}"
    rescue => e
      puts "  ✗ #{recipe_name}: #{e.message}"
    end
  end
end

# Receitas das três apostilas novas. Vêm depois de tudo porque as Fatias usam o
# Pão de Ló Branco e o Recheio de Ameixa com Coco cadastrados acima.
load Rails.root.join("db/seeds/nova_apostila_recipes.rb")

# A calda do Bolo de Prestígio, que só existe depois da nova apostila.
compose_product(Product.find_by!(name: "Bolo de Prestígio com Recheio de Coco"),
                [ [ "Calda de Leite Condensado", 1, "unidade" ] ])
