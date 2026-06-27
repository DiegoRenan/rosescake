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

# Drop image files in db/seeds/categories/<slug>.jpg to populate category sections.
# Missing files degrade gracefully: the home page falls back to a gradient + emoji.
[ doces, salgados, buffet ].each do |category|
  path = Rails.root.join("db/seeds/categories/#{category.slug}.jpg")
  if File.exist?(path) && !category.image.attached?
    category.image.attach(io: File.open(path), filename: "#{category.slug}.jpg")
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
  { name: "Buffet Premium — até 100 pessoas", description: "Buffet completo para até 100 convidados. Inclui 400 salgados, 300 doces gourmet, bolo decorado e serviço de garçons.", price: 2800.00, min_quantity: 1, unit: "pacote", category: buffet, active: true, position: 2 },
].each do |attrs|
  Product.find_or_create_by!(name: attrs[:name], category: attrs[:category]) do |p|
    p.assign_attributes(attrs.except(:name, :category))
  end
end

puts "Seeding admin user..."

admin_email = ENV.fetch("ADMIN_EMAIL", "admin@rosescake.com.br")
admin_password = ENV.fetch("ADMIN_PASSWORD", "rosescake123")
AdminUser.find_or_create_by!(email: admin_email) do |admin|
  admin.password = admin_password
  admin.password_confirmation = admin_password
end

puts "Done! #{Category.count} categories, #{Product.count} products, #{AdminUser.count} admin(s)."
