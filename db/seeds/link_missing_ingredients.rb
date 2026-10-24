# Liga aos itens das receitas os ingredientes que `missing_ingredients.rb`
# cadastrou: as linhas que o `notes` de cada uma listava como "ainda NÃO existem
# no cadastro". Mesma regra de status do cadastro da nova apostila: a receita fica
# incompleta quando sobra pendência, usa ingrediente sem compra lançada (custa
# R$ 0,00) ou usa sub-receita incompleta; do contrário, completa.
#
# Conversões (a fonte usa medida caseira; xícara = 240 ml):
#   chocolate picado: 1 xícara ≈ 160 g      Nutella: 1 xícara ≈ 300 g
#   Ovomaltine: 1 xícara ≈ 100 g            pasta de pistache: 1/2 xícara ≈ 130 g
#   cream cheese, ricota, iogurte: 1 xícara ≈ 240 g
#   açúcar de confeiteiro: 1 c. sopa ≈ 10 g, 1/4 xícara ≈ 30 g, 1/2 xícara ≈ 60 g
#   morango picado: 1 xícara ≈ 150 g        frutas vermelhas: 1/2 xícara ≈ 75 g
#   nozes trituradas: 1 xícara ≈ 120 g      biscoito triturado: 1/2 xícara ≈ 60 g
#   café solúvel: 1 c. sopa ≈ 5 g           manteiga: 1 c. sopa ≈ 15 g
#   creme de leite fresco, suco de maracujá: g e ml tratados como 1 para 1
#   Ferrero 12,5 g · Raffaello 10 g · Kinder Bueno 21,5 g (a unidade das receitas)
#
# Idempotente: itens já existentes são pulados; as notas só são reescritas uma vez
# (marcador "Atualização de 24/10/2026").

CF = "Creme de Leite Fresco".freeze
CC = "Cream Cheese".freeze
MS = "Manteiga sem Sal".freeze
AC = "Açúcar de Confeiteiro".freeze
MA = "Chocolate Meio Amargo".freeze
LE = "Chocolate ao Leite".freeze
BR = "Chocolate Branco".freeze

RECIPE_LINKS = {
  "Cream Cheese Frosting" => { items: [ [ CC, 180, "g" ], [ MS, 60, "g" ], [ AC, 120, "g" ] ] },
  "Cream Cheese de Chocolate" => { items: [ [ CC, 225, "g" ], [ MS, 115, "g" ], [ MA, 200, "g" ], [ AC, 250, "g" ] ] },
  "Creme 3 Leites com Coco" => { items: [ [ "Gelatina em Pó Sem Sabor", 12, "g" ] ] },
  "Creme Alpino" => { items: [ [ LE, 115, "g" ], [ MA, 115, "g" ] ], conv: [ "230 g de blend = 115 g ao leite + 115 g meio amargo" ] },
  "Creme de Amendoim" => { items: [ [ CC, 225, "g" ], [ MS, 115, "g" ], [ AC, 200, "g" ], [ "Pasta de Amendoim", 100, "g" ] ] },
  "Creme de Coco Queimado" => { items: [ [ BR, 500, "g" ], [ "Coco Ralado", 100, "g" ] ],
                                conv: [ "coco queimado = coco ralado caramelizado em casa; entra como Coco Ralado" ] },
  "Creme de Especiarias" => { items: [ [ BR, 500, "g" ], [ "Canela em Pó", 2, "g" ], [ "Noz-Moscada em Pó", 1, "g" ], [ "Cravo em Pó", 1, "g" ] ] },
  "Creme de Frutas Vermelhas" => { items: [ [ CC, 200, "g" ], [ MS, 100, "g" ], [ AC, 200, "g" ], [ "Geleia de Frutas Vermelhas", 60, "g" ] ] },
  "Creme de Manga" => { items: [ [ CC, 225, "g" ], [ MS, 115, "g" ], [ AC, 200, "g" ] ] },
  "Creme de Nozes" => { items: [ [ CC, 225, "g" ], [ MS, 115, "g" ], [ AC, 200, "g" ], [ "Nozes", 100, "g" ] ] },
  "Creme de Pistache" => { items: [ [ CC, 225, "g" ], [ MS, 115, "g" ], [ AC, 200, "g" ], [ "Pistache", 60, "g" ] ] },
  "Creme de Pêssego" => { items: [ [ CC, 225, "g" ], [ MS, 115, "g" ], [ AC, 200, "g" ], [ "Pêssego em Calda", 100, "g" ] ] },
  "Ganache Blend" => { items: [ [ LE, 120, "g" ], [ MA, 120, "g" ] ] },
  "Ganache Branca" => { items: [ [ BR, 300, "g" ] ] },
  "Ganache Meio Amargo" => { items: [ [ MA, 200, "g" ] ] },
  "Ganache ao Leite" => { items: [ [ LE, 300, "g" ] ] },
  "Ganache de Amêndoas" => { items: [ [ MA, 200, "g" ], [ "Amêndoas", 50, "g" ], [ "Pasta de Amêndoas", 50, "g" ] ] },
  "Ganache de Chocolate Branco" => { items: [ [ BR, 160, "g" ], [ CF, 120, "ml" ] ], conv: [ "1 xícara de chocolate picado ≈ 160 g" ] },
  "Ganache de Chocolate com Menta" => { items: [ [ MA, 160, "g" ], [ CF, 120, "ml" ], [ "Essência de Menta", 5, "ml" ] ],
                                       conv: [ "1 xícara de chocolate picado ≈ 160 g" ] },
  "Ganache de Ferrero" => { items: [ [ LE, 200, "g" ], [ "Avelãs", 50, "g" ], [ "Pasta de Avelã", 50, "g" ], [ "Ferrero Rocher", 2, "unidade" ] ] },
  "Ganache de Frutas Vermelhas" => { items: [ [ BR, 200, "g" ], [ "Geleia de Frutas Vermelhas", 50, "g" ], [ "Morango", 50, "g" ] ] },
  "Ganache de Kinder Bueno" => { items: [ [ BR, 200, "g" ], [ "Pasta de Avelã", 50, "g" ], [ "Kinder Bueno", 2, "unidade" ] ],
                                 conv: [ "40 g de Kinder Bueno ≈ 2 barras (21,5 g cada)" ] },
  "Ganache de Maracujá" => { items: [ [ BR, 400, "g" ], [ "Polpa de Maracujá", 100, "ml" ], [ MS, 70, "g" ] ],
                            conv: [ "100 g de suco de maracujá ≈ 100 ml" ] },
  "Ganache de Nutella" => { items: [ [ "Nutella", 300, "g" ], [ CF, 120, "ml" ] ], conv: [ "1 xícara de Nutella ≈ 300 g" ] },
  "Ganache de Nutella com Chocolate ao Leite" => { items: [ [ LE, 200, "g" ], [ "Nutella", 100, "g" ] ] },
  "Ganache de Ovomaltine" => { items: [ [ LE, 200, "g" ], [ "Ovomaltine", 50, "g" ], [ "Ovomaltine Rocks", 50, "g" ] ] },
  "Ganache de Pistache" => { items: [ [ BR, 200, "g" ], [ "Pasta de Pistache", 50, "g" ], [ "Pistache", 50, "g" ] ] },
  "Ganache de Raffaello" => { items: [ [ BR, 200, "g" ], [ "Raffaello", 4, "unidade" ], [ "Amêndoas", 50, "g" ] ],
                             conv: [ "40 g de Raffaello = 4 bombons (10 g cada)" ] },
  "Mousse de Limão" => { items: [ [ BR, 500, "g" ] ] },
  "Nata com Morango" => { items: [ [ "Nata", 400, "g" ], [ "Morango", 200, "g" ] ] },
  "Pannacotta de Coco" => { items: [ [ BR, 120, "g" ], [ "Gelatina em Pó Sem Sabor", 3, "g" ], [ "Leite de Coco", 100, "ml" ] ],
                           conv: [ "100 g de leite de coco ≈ 100 ml" ] },
  "Pannacotta de Frutas Vermelhas" => { items: [ [ BR, 120, "g" ], [ "Gelatina em Pó Sem Sabor", 3, "g" ], [ "Geleia de Frutas Vermelhas", 30, "g" ] ] },
  "Pão de Ló Black" => { items: [ [ "Cacau em Pó Black", 12, "g" ] ] },
  "Pão de Ló de Churros" => { items: [ [ MS, 100, "g" ], [ "Canela em Pó", 3, "g" ] ] },
  "Pão de Ló de Limão" => { items: [ [ "Limão Siciliano", 1, "unidade" ] ], conv: [ "raspas de 1 limão = 1 limão" ] },
  "Recheio de Alpino" => { items: [ [ "Chocolate Alpino", 300, "g" ], [ "Chocolate em Pó Alpino", 12, "g" ] ] },
  "Recheio de Amendoim" => { items: [ [ "Amendoim Torrado", 100, "g" ], [ MS, 25, "g" ] ],
                             fora: [ "Café pronto sem açúcar — 1 xícara (240 ml): bebida preparada no dia, não é item de estoque" ] },
  "Recheio de Branca de Neve" => { items: [ [ "Morango", 200, "g" ] ] },
  "Recheio de Brigadeiro Gourmet" => { items: [ [ MA, 150, "g" ] ] },
  "Recheio de Chocolate Branco com Frutas Vermelhas" => { items: [ [ BR, 160, "g" ], [ CF, 120, "ml" ], [ "Frutas Vermelhas", 75, "g" ] ],
                                                         conv: [ "1 xícara de chocolate picado ≈ 160 g", "1/2 xícara de frutas ≈ 75 g" ] },
  "Recheio de Chocolate Cremoso" => { items: [ [ CF, 240, "ml" ], [ MA, 160, "g" ] ], conv: [ "1 xícara de chocolate picado ≈ 160 g" ] },
  "Recheio de Chocolate Meio Amargo com Café" => { items: [ [ MA, 160, "g" ], [ CF, 120, "ml" ] ],
                                                  conv: [ "1 xícara de chocolate picado ≈ 160 g" ],
                                                  fora: [ "Café forte — 2 c. sopa (30 ml): bebida preparada, não é item de estoque" ] },
  "Recheio de Chocolate com Avelãs" => { items: [ [ "Nutella", 300, "g" ], [ CF, 120, "ml" ] ],
                                        conv: [ "1 xícara de creme de avelã ≈ 300 g, lançado como Nutella" ] },
  "Recheio de Chocolate com Café" => { items: [ [ "Café Solúvel", 15, "g" ] ], conv: [ "3 c. sopa de café solúvel ≈ 15 g" ],
                                      pendencias: [ "Chocolate em barra — 100 g: a fonte não diz o tipo (meio amargo, ao leite…); escolha e acrescente o item" ] },
  "Recheio de Churros" => { items: [ [ "Canela em Pó", 10, "g" ] ] },
  "Recheio de Coco" => { items: [ [ MS, 15, "g" ] ] },
  "Recheio de Damasco" => { items: [ [ "Damasco Turco", 200, "g" ] ] },
  "Recheio de Ganache de Chocolate" => { items: [ [ MA, 160, "g" ], [ CF, 120, "ml" ] ], conv: [ "1 xícara de chocolate picado ≈ 160 g" ] },
  "Recheio de Limão" => { items: [ [ MS, 90, "g" ] ] },
  "Recheio de Maracujá" => { items: [ [ "Polpa de Maracujá", 240, "ml" ] ] },
  "Recheio de Morango" => { items: [ [ "Suco em Pó de Morango", 1, "unidade" ], [ "Morango", 250, "g" ] ] },
  "Recheio de Morango Fresco" => { items: [ [ "Morango", 300, "g" ] ], conv: [ "2 xícaras de morango picado ≈ 300 g" ] },
  "Recheio de Morango com Iogurte Grego" => { items: [ [ "Iogurte Grego Natural", 240, "g" ], [ "Morango", 75, "g" ] ],
                                             conv: [ "1 xícara de iogurte ≈ 240 g", "1/2 xícara de morango ≈ 75 g" ] },
  "Recheio de Morango com Mascarpone e Biscoito" => { items: [ [ "Mascarpone", 250, "g" ], [ "Morango", 75, "g" ], [ "Biscoito Amanteigado", 60, "g" ] ],
                                                     conv: [ "1/2 xícara de morango ≈ 75 g", "1/2 xícara de biscoito triturado ≈ 60 g" ] },
  "Recheio de Mousse de Chocolate" => { items: [ [ MA, 160, "g" ], [ CF, 480, "ml" ] ], conv: [ "1 xícara de chocolate picado ≈ 160 g" ] },
  "Recheio de Ninho" => { items: [ [ MS, 15, "g" ] ] },
  "Recheio de Ninho Trufado" => { items: [ [ BR, 100, "g" ] ] },
  "Recheio de Nozes" => { items: [ [ "Nozes", 120, "g" ] ], conv: [ "1 xícara de nozes trituradas ≈ 120 g" ] },
  "Recheio de Nutella Batido" => { items: [ [ "Nutella", 300, "g" ], [ CF, 240, "ml" ], [ AC, 20, "g" ] ],
                                  conv: [ "1 xícara de Nutella ≈ 300 g", "2 c. sopa de açúcar de confeiteiro ≈ 20 g" ] },
  "Recheio de Nutella Cremosa" => { items: [ [ "Nutella", 140, "g" ] ] },
  "Recheio de Nutella com Cream Cheese" => { items: [ [ "Nutella", 300, "g" ], [ CC, 240, "g" ], [ AC, 60, "g" ] ],
                                            conv: [ "1 xícara de Nutella ≈ 300 g", "1 xícara de cream cheese ≈ 240 g", "1/2 xícara de açúcar de confeiteiro ≈ 60 g" ] },
  "Recheio de Nutella com Morangos" => { items: [ [ "Nutella", 300, "g" ], [ CF, 240, "ml" ], [ "Morango", 150, "g" ] ],
                                        conv: [ "1 xícara de Nutella ≈ 300 g", "1 xícara de morango picado ≈ 150 g" ] },
  "Recheio de Nutella com Ovomaltine" => { items: [ [ "Nutella", 300, "g" ], [ "Ovomaltine", 50, "g" ], [ CF, 240, "ml" ] ],
                                          conv: [ "1 xícara de Nutella ≈ 300 g", "1/2 xícara de Ovomaltine ≈ 50 g" ] },
  "Recheio de Oreo" => { items: [ [ "Bolacha Oreo", 10, "unidade" ] ] },
  "Recheio de Ovomaltine" => { items: [ [ "Ovomaltine", 100, "g" ], [ MS, 15, "g" ] ] },
  "Recheio de Ovomaltine com Leite Condensado" => { items: [ [ "Ovomaltine", 100, "g" ], [ CF, 240, "ml" ] ],
                                                   conv: [ "1 xícara de Ovomaltine ≈ 100 g" ] },
  "Recheio de Pistache Simples" => { items: [ [ CF, 240, "ml" ], [ "Pasta de Pistache", 130, "g" ], [ AC, 20, "g" ] ],
                                    conv: [ "1/2 xícara de pasta de pistache ≈ 130 g", "2 c. sopa de açúcar de confeiteiro ≈ 20 g" ] },
  "Recheio de Pistache com Chocolate Branco" => { items: [ [ BR, 160, "g" ], [ CF, 120, "ml" ], [ "Pasta de Pistache", 130, "g" ] ],
                                                 conv: [ "1 xícara de chocolate picado ≈ 160 g", "1/2 xícara de pasta de pistache ≈ 130 g" ] },
  "Recheio de Pistache com Leite Condensado" => { items: [ [ "Pasta de Pistache", 130, "g" ], [ CF, 120, "ml" ] ],
                                                 conv: [ "1/2 xícara de pasta de pistache ≈ 130 g" ] },
  "Recheio de Pistache com Ricota" => { items: [ [ "Ricota Fresca", 240, "g" ], [ "Pasta de Pistache", 130, "g" ], [ AC, 30, "g" ], [ CF, 120, "ml" ] ],
                                       conv: [ "1 xícara de ricota ≈ 240 g", "1/2 xícara de pasta de pistache ≈ 130 g", "1/4 xícara de açúcar de confeiteiro ≈ 30 g" ] },
  "Recheio de Romeo e Julieta" => { items: [ [ "Goiabada", 150, "g" ] ] },
  "Recheio de Trufa de Chocolate" => { items: [ [ MA, 160, "g" ], [ CF, 120, "ml" ], [ MS, 15, "g" ] ], conv: [ "1 xícara de chocolate picado ≈ 160 g" ] }
}.freeze

ESTIMATE_SUPPLIER = "Estimativa (mediana de preços da internet, 10/2026)" unless defined?(ESTIMATE_SUPPLIER)
UPDATE_MARKER = "Atualização de 24/10/2026".freeze
STALE_SECTIONS = [ "⚠️ RECEITA INCOMPLETA", "Ingredientes da receita original", "Ingredientes sem compra lançada",
                   "Sub-receitas ainda incompletas" ].freeze

puts "Linking the registered ingredients to the recipes..."

RECIPE_LINKS.each do |recipe_name, data|
  recipe = Recipe.find_by!(name: recipe_name)
  next if recipe.notes.to_s.include?(UPDATE_MARKER)

  data[:items].each do |ingredient_name, quantity, unit|
    ingredient = Ingredient.find_by!(name: ingredient_name)
    next if recipe.items.exists?(component: ingredient)

    recipe.items.create!(component: ingredient, quantity: quantity, unit: unit, position: recipe.items.maximum(:position).to_i + 1)
  end
  recipe.reload

  sem_compra = recipe.items.filter_map { |item| item.component.name if item.component.is_a?(Ingredient) && !item.component.purchases.exists? }
  estimadas = recipe.items.filter_map do |item|
    item.component.name if item.component.is_a?(Ingredient) && item.component.purchases.exists? &&
                           item.component.purchases.where.not(supplier: ESTIMATE_SUPPLIER).none?
  end
  sub_incompletas = recipe.items.filter_map { |item| item.component.name if item.component.is_a?(Recipe) && !item.component.complete? }
  pendencias = Array(data[:pendencias])
  incomplete = pendencias.any? || sem_compra.any? || sub_incompletas.any?

  bullets = lambda do |title, lines|
    ([ title ] + lines.map { |line| "  • #{line}" }).join("\n") if lines.present?
  end
  kept = recipe.notes.to_s.split(/\n{2,}/).reject { |paragraph| STALE_SECTIONS.any? { |header| paragraph.start_with?(header) } }
  update = [
    "#{UPDATE_MARKER}: os ingredientes que faltavam foram cadastrados e entram nos itens desta receita.",
    bullets.call("Pendências que impedem o custeio correto:", pendencias),
    bullets.call("Ingredientes sem compra lançada, que entram na composição mas custam R$ 0,00 até a primeira nota ser cadastrada:", sem_compra),
    bullets.call("Ingredientes com compra apenas ESTIMADA (mediana de preços da internet, 24/10/2026), a trocar pela nota real:", estimadas),
    bullets.call("Sub-receitas ainda incompletas, que trazem o custo subestimado para cá:", sub_incompletas),
    bullets.call("Conversões aplicadas (medida caseira → g/ml):", Array(data[:conv])),
    bullets.call("Fora dos itens por não ser item de estoque:", Array(data[:fora]))
  ].compact.join("\n")
  header = "⚠️ RECEITA INCOMPLETA — o custo calculado está subestimado." if incomplete

  recipe.update!(status: incomplete ? "incomplete" : "complete", notes: [ header, *kept, update ].compact.join("\n\n"))
  puts "  ✓ #{recipe_name} (#{recipe.status})"
end
