puts "Seeding categories..."

doces = Category.find_or_create_by!(slug: "doces") do |c|
  c.name = "Doces"
  c.description = "Brigadeiros, trufas, bem-casados, macarons e muito mais"
  c.position = 1
end

salgados = Category.find_or_create_by!(slug: "salgados") do |c|
  c.name = "Salgados"
  c.description = "Coxinhas, esfihas, quiches e opções para todos os gostos"
  c.position = 2
end

buffet = Category.find_or_create_by!(slug: "buffet-para-eventos") do |c|
  c.name = "Buffet para Eventos"
  c.description = "Pacotes completos para casamentos, festas e eventos corporativos"
  c.position = 3
end

puts "Attaching category images..."

require "open-uri"

# Drop image files in db/seeds/categories/<slug>.jpg to use your own images;
# they take priority. Otherwise an example image (Unsplash, free to use) is
# downloaded. Missing/unreachable images degrade gracefully: the home page
# falls back to a gradient + emoji.
category_image_urls = {
  "doces" => "https://images.unsplash.com/photo-1488477181946-6428a0291777?w=1200",
  "salgados" => "https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=1200",
  "buffet-para-eventos" => "https://images.unsplash.com/photo-1519225421980-715cb0215aed?w=1200"
}

[ doces, salgados, buffet ].each do |category|
  next if category.image.attached?

  path = Rails.root.join("db/seeds/categories/#{category.slug}.jpg")
  if File.exist?(path)
    category.image.attach(io: File.open(path), filename: "#{category.slug}.jpg")
    puts "  ✓ #{category.slug} (local)"
  elsif (url = category_image_urls[category.slug])
    begin
      file = URI.open(url)
      category.image.attach(io: file, filename: "#{category.slug}.jpg", content_type: "image/jpeg")
      puts "  ✓ #{category.slug}"
    rescue => e
      puts "  ✗ #{category.slug}: #{e.message}"
    end
  end
end

puts "Seeding products..."

[
  { name: "Brigadeiro Tradicional", description: "Brigadeiro cremoso de chocolate ao leite, coberto com granulado belga. Perfeito para festas e eventos.", price: 120.00, min_quantity: 50, unit: "unidades", category: doces, active: true, position: 1 },
  { name: "Brigadeiro Gourmet", description: "Brigadeiros de chocolate belga premium em sabores variados: pistache, Nutella, caramelo flor de sal e limão siciliano.", price: 180.00, min_quantity: 50, unit: "unidades", category: doces, active: true, position: 2 },
  { name: "Trufa de Chocolate", description: "Trufas artesanais com recheio cremoso de chocolate belga 70%, embaladas individualmente.", price: 150.00, min_quantity: 30, unit: "unidades", category: doces, active: true, position: 3 },
  { name: "Bem-Casado", description: "Bem-casados clássicos com massa delicada e recheio de doce de leite. Embalagem especial para casamentos.", price: 200.00, min_quantity: 50, unit: "unidades", category: doces, active: true, position: 4 },
  { name: "Macaron Francês", description: "Macarons franceses legítimos em sabores sazonais: rosa com framboesa, pistache, chocolate e lavanda.", price: 240.00, min_quantity: 24, unit: "unidades", category: doces, active: true, position: 5 },
  { name: "Coxinha de Frango", description: "Coxinhas crocantes com recheio generoso de frango desfiado com catupiry. Fritas na hora.", price: 85.00, min_quantity: 50, unit: "unidades", category: salgados, active: true, position: 1 },
  { name: "Esfiha Aberta", description: "Esfihas abertas de carne moída temperada. Massa artesanal assada no forno de pedra.", price: 75.00, min_quantity: 50, unit: "unidades", category: salgados, active: true, position: 2 },
  { name: "Bolinha de Queijo", description: "Bolinhas de queijo parmesão com consistência crocante por fora e derretida por dentro.", price: 90.00, min_quantity: 60, unit: "unidades", category: salgados, active: true, position: 3 },
  { name: "Buffet Básico — até 50 pessoas", description: "Mesa de doces e salgados para até 50 convidados. Inclui 200 salgados variados, 150 doces finos e serviço de montagem.", price: 1200.00, min_quantity: 1, unit: "pacote", category: buffet, active: true, position: 1 },
  { name: "Buffet Premium — até 100 pessoas", description: "Buffet completo para até 100 convidados. Inclui 400 salgados, 300 doces gourmet, bolo decorado e serviço de garçons.", price: 2800.00, min_quantity: 1, unit: "pacote", category: buffet, active: true, position: 2 }
].each do |attrs|
  Product.find_or_create_by!(name: attrs[:name], category: attrs[:category]) do |p|
    p.assign_attributes(attrs.except(:name, :category))
  end
end

puts "Attaching product images..."

# Example product images (Unsplash, free to use). Downloaded and attached via
# Active Storage. Missing/unreachable URLs degrade gracefully: the product card
# falls back to its placeholder. Override locally by attaching your own files.
require "open-uri"

product_images = {
  "Brigadeiro Tradicional" => "https://images.unsplash.com/photo-1606313564200-e75d5e30476c?w=800",
  "Brigadeiro Gourmet" => "https://images.unsplash.com/photo-1511381939415-e44015466834?w=800",
  "Trufa de Chocolate" => "https://images.unsplash.com/photo-1481391319762-47dff72954d9?w=800",
  "Bem-Casado" => "https://images.unsplash.com/photo-1558326567-98ae2405596b?w=800",
  "Macaron Francês" => "https://images.unsplash.com/photo-1569864358642-9d1684040f43?w=800",
  "Coxinha de Frango" => "https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=800",
  "Esfiha Aberta" => "https://images.unsplash.com/photo-1601050690597-df0568f70950?w=800",
  "Bolinha de Queijo" => "https://images.unsplash.com/photo-1639024471283-03518883512d?w=800",
  "Buffet Básico — até 50 pessoas" => "https://images.unsplash.com/photo-1555244162-803834f70033?w=800",
  "Buffet Premium — até 100 pessoas" => "https://images.unsplash.com/photo-1414235077428-338989a2e8c0?w=800"
}

Product.find_each do |product|
  url = product_images[product.name]
  next if url.blank? || product.image.attached?

  begin
    file = URI.open(url)
    product.image.attach(io: file, filename: "#{product.id}.jpg", content_type: "image/jpeg")
    puts "  ✓ #{product.name}"
  rescue => e
    puts "  ✗ #{product.name}: #{e.message}"
  end
end

puts "Attaching hero banner..."

# Example hero banner (Unsplash, free to use), attached to the singleton
# SiteSetting. Skipped if a banner is already present; degrades gracefully if
# the URL is unreachable (home page falls back to its gradient hero).
hero_banner_url = "https://images.unsplash.com/photo-1535141192574-5d4897c12636?w=1600"

site_setting = SiteSetting.instance
unless site_setting.hero_banner.attached?
  begin
    file = URI.open(hero_banner_url)
    site_setting.hero_banner.attach(io: file, filename: "hero-banner.jpg", content_type: "image/jpeg")
    puts "  ✓ hero banner"
  rescue => e
    puts "  ✗ hero banner: #{e.message}"
  end
end

puts "Seeding admin user..."

admin_email = ENV.fetch("ADMIN_EMAIL", "admin@rosescake.com.br")
admin_password = ENV.fetch("ADMIN_PASSWORD", "rosescake123")
AdminUser.find_or_create_by!(email: admin_email) do |admin|
  admin.password = admin_password
  admin.password_confirmation = admin_password
end

puts "Seeding customer user..."

# Usuário comum (cliente) para testes manuais. Já nasce confirmado porque o
# model usa :confirmable — sem isso o login é bloqueado.
customer_email = ENV.fetch("CUSTOMER_EMAIL", "cliente@rosescake.com.br")
customer_password = ENV.fetch("CUSTOMER_PASSWORD", "rosescake123")
User.find_or_create_by!(email: customer_email) do |user|
  user.password = customer_password
  user.password_confirmation = customer_password
  user.confirmed_at = Time.current
end

puts "Seeding costing data..."

# Ingredients, purchases, recipes and indirect costs — enough for the admin cost
# calculator to be usable (and exercised by CI) straight after a seed.
ingredients = {
  "Picanha" => { category: "Carnes", base_unit: "kg", waste_percentage: 15, cooking_factor: 0.75,
                 purchase: { quantity: 12, unit: "kg", amount_paid: 720 } },
  "Arroz" => { category: "Secos", base_unit: "kg",
               purchase: { quantity: 5, unit: "kg", amount_paid: 32 } },
  "Tomate" => { category: "Hortifrúti", base_unit: "kg", waste_percentage: 10,
                purchase: { quantity: 3, unit: "kg", amount_paid: 21 } },
  "Cebola" => { category: "Hortifrúti", base_unit: "kg", waste_percentage: 12,
                purchase: { quantity: 2, unit: "kg", amount_paid: 9 } },
  "Vinagre" => { category: "Mercearia", base_unit: "l",
                 purchase: { quantity: 5, unit: "l", amount_paid: 25 } },
  "Sal" => { category: "Temperos", base_unit: "kg",
             purchase: { quantity: 1, unit: "kg", amount_paid: 4 } },
  "Farinha de trigo" => { category: "Secos", base_unit: "kg",
                          purchase: { quantity: 5, unit: "kg", amount_paid: 22 } },
  "Açúcar" => { category: "Secos", base_unit: "kg",
                purchase: { quantity: 5, unit: "kg", amount_paid: 19 } },
  "Carvão" => { category: "Insumos", base_unit: "pacote",
                purchase: { quantity: 1, unit: "pacote", amount_paid: 28 } }
}

ingredients.each do |name, attrs|
  purchase_attrs = attrs.delete(:purchase)
  ingredient = Ingredient.find_or_create_by!(name: name) { |record| record.assign_attributes(attrs) }

  if ingredient.purchases.none?
    ingredient.purchases.create!(purchase_attrs.merge(supplier: "Fornecedor padrão",
                                                      purchased_on: Date.current))
  end
  puts "  ✓ #{name}"
end

# A composed recipe (Vinagrete uses Sal) plus two simple ones.
recipes = {
  "Arroz Branco" => { category: "Acompanhamentos", yield_quantity: 10, yield_unit: "porcao",
                      prep_time_minutes: 30,
                      items: [ [ "Arroz", 1, "kg" ], [ "Sal", 50, "g" ] ] },
  "Vinagrete" => { category: "Acompanhamentos", yield_quantity: 10, yield_unit: "porcao",
                   prep_time_minutes: 20,
                   items: [ [ "Tomate", 400, "g" ], [ "Cebola", 200, "g" ],
                            [ "Vinagre", 100, "ml" ], [ "Sal", 20, "g" ] ] },
  "Carne Assada" => { category: "Carnes", yield_quantity: 10, yield_unit: "porcao",
                      prep_time_minutes: 90,
                      items: [ [ "Picanha", 3, "kg" ], [ "Sal", 60, "g" ] ] }
}

recipes.each do |name, attrs|
  items = attrs.delete(:items)
  recipe = Recipe.find_or_create_by!(name: name) { |record| record.assign_attributes(attrs) }

  items.each do |ingredient_name, quantity, unit|
    ingredient = Ingredient.find_by!(name: ingredient_name)
    next if recipe.items.exists?(component: ingredient)

    recipe.items.create!(component: ingredient, quantity: quantity, unit: unit)
  end
  puts "  ✓ #{name}"
end

# Composition for a buffet product: the per-person recipes only make sense on
# something priced by headcount, so this is skipped if the catalogue has none.
buffet = Product.find_by("name ILIKE ?", "%buffet%")
if buffet && buffet.components.none?
  buffet.components.create!(component: Recipe.find_by!(name: "Carne Assada"),
                            quantity: 1, unit: "porcao", basis: "per_person", position: 0)
  buffet.components.create!(component: Recipe.find_by!(name: "Arroz Branco"),
                            quantity: 1, unit: "porcao", basis: "per_person", position: 1)
  buffet.components.create!(component: Recipe.find_by!(name: "Vinagrete"),
                            quantity: 1, unit: "porcao", basis: "per_person", position: 2)
  buffet.components.create!(component: Ingredient.find_by!(name: "Carvão"),
                            quantity: 1, unit: "pacote", basis: "fixed", position: 3)
  puts "  ✓ composição de #{buffet.name}"
end

{
  "Gás" => { kind: "per_order", value: 30, position: 0 },
  "Transporte" => { kind: "per_order", value: 50, position: 1 },
  "Embalagens" => { kind: "per_person", value: 2.5, position: 2 },
  "Taxa de cartão" => { kind: "percentage_of_price", value: 5, position: 3 }
}.each do |name, attrs|
  IndirectCost.find_or_create_by!(name: name) { |record| record.assign_attributes(attrs) }
  puts "  ✓ #{name}"
end

puts "Done! #{Category.count} categories, #{Product.count} products, #{AdminUser.count} admin(s), " \
     "#{User.count} user(s), #{Ingredient.count} ingredients, #{Recipe.count} recipes."
