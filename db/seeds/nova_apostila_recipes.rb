# Receitas das três apostilas fotografadas em ~/Pictures/Receitas/Nova Receitas
# (25/09/2026): pães de ló, caldas, recheios, ganaches, cremes e as páginas de
# montagem "Fatia de X" da primeira apostila.
#
# Regra do cadastro: só entram como item os ingredientes que JÁ EXISTEM. O que a
# fonte pede e o cadastro não tem fica descrito em `notes`, e a receita entra como
# `incomplete`. O status não é escrito à mão: sai do que a receita realmente tem.
# Ela fica incompleta quando
#   • falta ingrediente no cadastro (`faltam`),
#   • usa ingrediente cadastrado mas sem nenhuma compra lançada (custa R$ 0,00),
#   • usa uma sub-receita incompleta, ou
#   • tem outra pendência de custeio (`pendencias`, ex.: as Fatias, cuja apostila
#     não diz quanto de massa e de recheio vai em cada uma).
#
# Mapeamento, conforme a tabela de medidas da própria apostila (p. 8–9) — os
# mesmos valores da tabela de medidas caseiras em Admin → Configurações
# (MEASURE_EXCEPTIONS em costing_data.rb):
#   xícara = 240 ml   c. sopa = 15 ml   c. chá = 5 ml
#   açúcar: xícara = 180 g, c. sopa = 12 g, c. chá ≈ 4 g
#   chocolate/cacau em pó: c. sopa = 6 g        farinha: c. sopa = 7,5 g
#   fermento: c. sopa = 12 g ("1/2 colher" sem tipo é lida como c. sopa)
#   lata de leite condensado = 395 g   lata de creme de leite = 300 g
#   lata de doce de leite = 395 g      gema = 1 ovo
# "Creme de leite 17%" é o de caixinha (Creme de Leite do cadastro). "Creme de
# leite FRESCO" é outro produto e fica como faltante. Quando a fonte aceita
# "fresco OU chantilly", foi usado o Creme de Chantilly. "Açúcar" sem tipo vira
# Açúcar Cristal, como no restante das seeds. Manteiga NÃO é trocada por margarina.
#
# Idempotente: receitas procuradas pelo nome, itens pulados quando já existem.

module NovaApostila
  module_function

  def notes(attrs, incomplete:, sem_compra:, sub_incompletas:)
    sections = []
    sections << "⚠️ RECEITA INCOMPLETA — o custo calculado está subestimado." if incomplete
    sections << bullets("Pendências que impedem o custeio correto:", attrs[:pendencias])
    sections << bullets("Ingredientes da receita original que ainda NÃO existem no cadastro e, " \
                        "por isso, não entram no custeio:", attrs[:faltam])
    sections << bullets("Ingredientes sem compra lançada, que entram na composição mas custam " \
                        "R$ 0,00 até a primeira nota ser cadastrada:", sem_compra)
    sections << bullets("Sub-receitas ainda incompletas, que trazem o custo subestimado para cá:",
                        sub_incompletas)
    sections << bullets("Substituição aplicada:", attrs[:trocas])
    sections << bullets("Conversões aplicadas (medida caseira → g/ml):", attrs[:conversoes])
    sections << bullets("Fora dos itens por não ser item de estoque, ser opcional ou ficar a gosto:",
                        attrs[:fora])
    sections.concat(Array(attrs[:obs]))
    sections << "Fonte: #{attrs[:fonte]}."
    sections.compact.join("\n\n")
  end

  def bullets(title, lines)
    return if lines.blank?

    ([ title ] + lines.map { |line| "  • #{line}" }).join("\n")
  end

  # Preparo comum das ganaches "pique, aqueça, despeje" da terceira apostila.
  def ganache_preparo(chocolate, *adicoes)
    passos = [
      "Pique o #{chocolate} em pedaços pequenos e coloque em uma tigela grande;",
      "Aqueça o creme de leite no micro-ondas;",
      "Despeje o creme de leite quente sobre o chocolate e mexa até todo o chocolate derreter;",
      *adicoes,
      "Deixe a mistura em temperatura ambiente até atingir a consistência adequada para recheio ou cobertura."
    ]
    passos.each_with_index.map { |passo, i| "#{i + 1}. #{passo}" }.join("\n")
  end

  # Página de montagem da primeira apostila. Os itens são a massa, os recheios e,
  # quando a cobertura é OUTRA receita, ela também — um item por sub-receita,
  # porque (receita, componente) é único.
  def fatia(nome, pagina:, img:, massa:, recheios:, cobertura:, decoracao:, cobertura_receita: nil)
    {
      name: "Fatia de #{nome}",
      category: "Montagem",
      yield_quantity: 1,
      yield_unit: "unidade",
      instructions: <<~TEXT.strip,
        1. Massa: #{massa};
        2. Recheio: #{recheios.join(' e ')};
        3. Cobertura: #{cobertura};
        4. Decoração: #{decoracao}.
      TEXT
      items: [ massa, *recheios, cobertura_receita ].compact.uniq.map { |receita| [ :recipe, receita, 1, "unidade" ] },
      pendencias: [
        "A apostila só indica QUAIS receitas compõem a fatia, não QUANTO de cada. Entra 1 " \
        "unidade de cada sub-receita como marcador (= um bolo inteiro). Ajuste as quantidades " \
        "quando a montagem for pesada."
      ],
      obs: [ "Decoração sugerida (fora do custeio): #{decoracao}." ],
      fonte: "1ª apostila fotografada, p. #{pagina} (\"Fatia de #{nome}\") — #{img}"
    }
  end
end

VALIDADE_GANACHE = "Validade (apostila): 7 dias na geladeira, 90 dias no congelador, " \
                   "2 dias em temperatura ambiente.".freeze
VALIDADE_CREME = "Validade (apostila): 7 dias na geladeira, 90 dias no congelador, " \
                 "1 dia em temperatura ambiente.".freeze
VALIDADE_FRUTA = "Validade (apostila): 15 dias na geladeira, 90 dias no congelador, " \
                 "2 dias em temperatura ambiente.".freeze

CREME_FRESCO_OU_CHANTILLY = "A fonte pede \"creme de leite fresco ou chantilly\"; foi usado o " \
                            "\"Creme de Chantilly\" do cadastro (g lançados como ml, densidade ≈ 1).".freeze

# Preparo comum dos cremes à base de cream cheese da terceira apostila.
PREPARO_CREAM_CHEESE = <<~TEXT.strip.freeze
  1. Na batedeira, bata a manteiga em temperatura ambiente com o açúcar de confeiteiro até ficar cremoso;
  2. Acrescente o cream cheese, também em temperatura ambiente, e misture até incorporar;
  3. Acrescente a baunilha e o ingrediente de sabor e misture novamente;
  4. Mantenha na geladeira se não for usar na hora.
TEXT

NOVA_APOSTILA_RECIPES = [
  # ===========================================================================
  # 1ª apostila — "Lucrando com Confeitaria" (páginas numeradas)
  # ===========================================================================
  {
    name: "Pão de Ló Black",
    category: "Massa Base",
    yield_quantity: 1, yield_unit: "unidade", prep_time_minutes: 50,
    instructions: <<~TEXT.strip,
      1. Em uma batedeira, bata os ovos na velocidade mínima;
      2. Depois coloque o açúcar e bata na velocidade média; em seguida coloque a farinha de trigo e o cacau aos poucos e continue batendo;
      3. Adicione a água e o emulsificante e bata por 5 minutos;
      4. Coloque o fermento em pó e misture delicadamente;
      5. Leve ao forno pré-aquecido a 180 °C por 35 minutos.
    TEXT
    items: [
      [ "Ovo Branco Grande", 3, "unidade" ],
      [ "Farinha de Trigo", 130, "g" ],
      [ "Açúcar Refinado", 90, "g" ],
      [ "Emulsificante", 7, "g" ],
      [ "Fermento em Pó Químico", 6, "g" ]
    ],
    faltam: [ "Cacau em pó Black — 2 colheres (~12 g)" ],
    conversoes: [ "1/2 c. sopa de emulsificante ≈ 7 g", "1/2 colher (sopa) de fermento ≈ 6 g" ],
    fora: [ "Água — 45 ml" ],
    fonte: "1ª apostila fotografada, p. 12 (\"Pão de Ló Black\") — IMG_2099"
  },
  {
    name: "Pão de Ló Red Velvet",
    category: "Massa Base",
    yield_quantity: 1, yield_unit: "unidade", prep_time_minutes: 50,
    instructions: <<~TEXT.strip,
      1. Em uma batedeira, bata os ovos na velocidade mínima;
      2. Depois coloque o açúcar e bata na velocidade média; em seguida coloque a farinha de trigo e o cacau aos poucos e continue batendo;
      3. Adicione a água, a essência de baunilha e o emulsificante e bata por 5 minutos;
      4. Coloque o corante e misture bem; depois o fermento em pó, misturando delicadamente;
      5. Leve ao forno pré-aquecido a 180 °C por 35 minutos.
    TEXT
    items: [
      [ "Ovo Branco Grande", 3, "unidade" ],
      [ "Farinha de Trigo", 130, "g" ],
      [ "Açúcar Refinado", 90, "g" ],
      [ "Essência de Baunilha", 7.5, "ml" ],
      [ "Emulsificante", 7, "g" ],
      [ "Chocolate em Pó 50%", 15, "g" ],
      [ "Fermento em Pó Químico", 6, "g" ]
    ],
    faltam: [
      "Corante vermelho — quantidade não informada. O \"Corante em Gel\" do cadastro não tem cor " \
      "registrada e é contado em unidade (pote), então não foi usado."
    ],
    trocas: [ "A fonte pede \"cacau em pó 50%\"; foi usado o \"Chocolate em Pó 50%\" do cadastro." ],
    conversoes: [ "1/2 colher de essência de baunilha ≈ 7,5 ml", "1/2 c. sopa de emulsificante ≈ 7 g",
                  "1/2 colher (sopa) de fermento ≈ 6 g" ],
    fora: [ "Água — 45 ml" ],
    fonte: "1ª apostila fotografada, p. 14 (\"Pão de Ló Red Velvet\") — IMG_2100"
  },
  {
    name: "Pão de Ló de Cenoura",
    category: "Massa Base",
    yield_quantity: 1, yield_unit: "unidade", prep_time_minutes: 50,
    instructions: <<~TEXT.strip,
      1. Em um liquidificador, coloque as cenouras, o óleo e os ovos e bata;
      2. Depois coloque o açúcar e a farinha de trigo aos poucos e continue batendo;
      3. Coloque o fermento em pó e misture delicadamente;
      4. Leve ao forno pré-aquecido a 180 °C por 35 minutos.
    TEXT
    items: [
      [ "Ovo Branco Grande", 2, "unidade" ],
      [ "Farinha de Trigo", 150, "g" ],
      [ "Açúcar Refinado", 130, "g" ],
      [ "Óleo de Soja", 120, "ml" ],
      [ "Fermento em Pó Químico", 6, "g" ],
      [ "Cenoura", 150, "g" ]
    ],
    trocas: [ "A fonte pede apenas \"óleo\"; foi usado o \"Óleo de Soja\"." ],
    conversoes: [ "1 cenoura média ≈ 150 g", "1/2 xícara de óleo = 120 ml", "1/2 colher (sopa) de fermento ≈ 6 g" ],
    fonte: "1ª apostila fotografada, p. 15 (\"Pão de Ló de Cenoura\") — IMG_2101"
  },
  {
    name: "Pão de Ló de Chocolate",
    category: "Massa Base",
    yield_quantity: 1, yield_unit: "unidade", prep_time_minutes: 50,
    instructions: <<~TEXT.strip,
      1. Em uma batedeira, bata os ovos na velocidade mínima;
      2. Depois coloque o açúcar e bata na velocidade média; em seguida coloque a farinha de trigo e o cacau aos poucos e continue batendo;
      3. Adicione a água e o emulsificante e bata por 5 minutos;
      4. Coloque o fermento em pó e misture delicadamente;
      5. Leve ao forno pré-aquecido a 180 °C por 35 minutos.
    TEXT
    items: [
      [ "Ovo Branco Grande", 3, "unidade" ],
      [ "Farinha de Trigo", 130, "g" ],
      [ "Açúcar Refinado", 90, "g" ],
      [ "Chocolate em Pó 50%", 9, "g" ],
      [ "Emulsificante", 7, "g" ],
      [ "Fermento em Pó Químico", 6, "g" ]
    ],
    trocas: [ "A fonte aceita \"cacau em pó 35% ou 50%\"; foi usado o \"Chocolate em Pó 50%\"." ],
    conversoes: [ "1 e 1/2 c. sopa de cacau em pó ≈ 9 g", "1/2 c. sopa de emulsificante ≈ 7 g",
                  "1/2 colher (sopa) de fermento ≈ 6 g" ],
    fora: [ "Água — 45 ml" ],
    fonte: "1ª apostila fotografada, p. 16 (\"Pão de Ló de Chocolate\") — IMG_2102"
  },
  {
    name: "Pão de Ló de Churros",
    category: "Massa Base",
    yield_quantity: 1, yield_unit: "unidade", prep_time_minutes: 45,
    instructions: <<~TEXT.strip,
      1. Na batedeira, bata os ovos, o açúcar e a manteiga em velocidade alta;
      2. Coloque o leite e bata mais um pouco;
      3. Adicione a canela, a essência de baunilha e a farinha de trigo aos poucos;
      4. Coloque o fermento em pó e misture delicadamente;
      5. Leve ao forno pré-aquecido a 180 °C por 30 minutos.
    TEXT
    items: [
      [ "Ovo Branco Grande", 2, "unidade" ],
      [ "Farinha de Trigo", 210, "g" ],
      [ "Açúcar Refinado", 200, "g" ],
      [ "Leite Integral", 100, "ml" ],
      [ "Essência de Baunilha", 7.5, "ml" ],
      [ "Fermento em Pó Químico", 6, "g" ]
    ],
    faltam: [ "Manteiga sem sal — 100 g", "Canela em pó — 1/2 colher (~3 g)" ],
    conversoes: [ "1/2 c. sopa de essência de baunilha = 7,5 ml", "1/2 colher (sopa) de fermento ≈ 6 g" ],
    fonte: "1ª apostila fotografada, p. 17 (\"Pão de Ló de Churros\") — IMG_2103"
  },
  {
    name: "Pão de Ló de Limão",
    category: "Massa Base",
    yield_quantity: 1, yield_unit: "unidade", prep_time_minutes: 50,
    instructions: <<~TEXT.strip,
      1. Em uma batedeira, bata os ovos na velocidade mínima;
      2. Depois coloque o açúcar e bata na velocidade média; em seguida coloque a farinha de trigo aos poucos e continue batendo;
      3. Adicione a água, o suco de limão e o emulsificante e bata por 5 minutos;
      4. Coloque as raspas de limão e o fermento em pó e misture delicadamente;
      5. Leve ao forno pré-aquecido a 180 °C por 35 minutos.
    TEXT
    items: [
      [ "Ovo Branco Grande", 3, "unidade" ],
      [ "Farinha de Trigo", 130, "g" ],
      [ "Açúcar Refinado", 90, "g" ],
      [ "Emulsificante", 7, "g" ],
      [ "Fermento em Pó Químico", 6, "g" ],
      [ "Limão", 15, "g" ]
    ],
    faltam: [ "Limão siciliano — raspas de 1 limão" ],
    conversoes: [ "Suco de 1/2 limão ≈ 15 ml ≈ 15 g", "1/2 c. sopa de emulsificante ≈ 7 g",
                  "1/2 colher (sopa) de fermento ≈ 6 g" ],
    fora: [ "Água — 45 ml" ],
    fonte: "1ª apostila fotografada, p. 18 (\"Pão de Ló de Limão\") — IMG_2104"
  },
  {
    name: "Pão de Ló de Ninho",
    category: "Massa Base",
    yield_quantity: 1, yield_unit: "unidade", prep_time_minutes: 50,
    instructions: <<~TEXT.strip,
      1. Em uma batedeira, bata os ovos na velocidade mínima;
      2. Depois coloque o açúcar e bata na velocidade média; em seguida coloque a farinha de trigo e o leite em pó aos poucos e continue batendo;
      3. Adicione a água e o emulsificante e bata por 5 minutos;
      4. Coloque o fermento em pó e misture delicadamente;
      5. Leve ao forno pré-aquecido a 180 °C por 35 minutos.
    TEXT
    items: [
      [ "Ovo Branco Grande", 3, "unidade" ],
      [ "Farinha de Trigo", 130, "g" ],
      [ "Açúcar Refinado", 90, "g" ],
      [ "Leite em Pó Integral", 50, "g" ],
      [ "Emulsificante", 7, "g" ],
      [ "Fermento em Pó Químico", 6, "g" ]
    ],
    trocas: [ "A fonte pede \"leite Ninho em pó\"; foi usado o \"Leite em Pó Integral\" do cadastro." ],
    conversoes: [ "1/2 xícara de leite Ninho = 50 g (a própria fonte dá o peso)",
                  "1/2 c. sopa de emulsificante ≈ 7 g", "1/2 colher (sopa) de fermento ≈ 6 g" ],
    fora: [ "Água — 45 ml" ],
    fonte: "1ª apostila fotografada, p. 19 (\"Pão de Ló de Ninho\") — IMG_2105"
  },
  {
    name: "Calda Básica Neutra",
    category: "Calda",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Coloque todos os ingredientes em uma panela e leve ao fogo até ferver;
      2. Espere esfriar.
    TEXT
    items: [
      [ "Essência de Baunilha", 5, "ml" ],
      [ "Açúcar Refinado", 8, "g" ]
    ],
    conversoes: [ "1 c. chá de essência de baunilha = 5 ml", "2 c. chá de açúcar refinado ≈ 8 g" ],
    fora: [ "Água — 200 ml" ],
    fonte: "1ª apostila fotografada, p. 20 (\"Calda Básica Neutra\") — IMG_2106"
  },
  {
    name: "Calda de Leite Condensado",
    category: "Calda",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: "1. Misture bem os três ingredientes.",
    items: [
      [ "Leite Condensado", 197.5, "g" ],
      [ "Essência de Baunilha", 5, "ml" ]
    ],
    conversoes: [ "1/2 lata de leite condensado = 197,5 g", "1 c. chá de essência de baunilha = 5 ml" ],
    fora: [ "Água — 200 ml" ],
    fonte: "1ª apostila fotografada, p. 21 (\"Calda de Leite Condensado\") — IMG_2107/IMG_2109"
  },
  {
    name: "Recheio de Alpino",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Derreta o chocolate em banho-maria ou no micro-ondas, de 30 em 30 segundos. Reserve;
      2. Na batedeira, coloque o chocolate em pó, o creme de leite, o doce de leite e a essência de baunilha e ligue;
      3. Com a batedeira ligada, adicione o chocolate derretido;
      4. Bata até ficar homogêneo.
    TEXT
    items: [
      [ "Doce de Leite", 395, "g" ],
      [ "Creme de Leite", 300, "g" ],
      [ "Essência de Baunilha", 5, "ml" ]
    ],
    faltam: [ "Chocolate Alpino (barra) — 300 g", "Chocolate em pó Alpino — 2 c. sopa (~12 g)" ],
    conversoes: [ "1 lata de doce de leite = 395 g", "1 lata de creme de leite = 300 g",
                  "1 c. chá de essência de baunilha = 5 ml" ],
    fonte: "1ª apostila fotografada, p. 22 (\"Recheio de Alpino\") — IMG_2108/IMG_2110"
  },
  {
    name: "Recheio de Amendoim",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Bata a manteiga por cerca de 1 minuto;
      2. Adicione o açúcar, batendo sempre; junte as gemas sem parar de bater;
      3. Despeje o café aos poucos e bata bem. Por último, junte o amendoim e misture sem bater.
    TEXT
    items: [
      [ "Açúcar Cristal", 125, "g" ],
      [ "Ovo Branco Grande", 2, "unidade" ]
    ],
    faltam: [ "Café pronto sem açúcar — 1 xícara de chá (240 ml)",
              "Amendoim torrado, pelado e moído — 100 g", "Manteiga sem sal — 25 g" ],
    trocas: [ "A fonte pede apenas \"açúcar\"; foi usado o \"Açúcar Cristal\".",
              "2 gemas peneiradas lançadas como 2 ovos (a clara não é aproveitada)." ],
    fonte: "1ª apostila fotografada, p. 26 (\"Recheio de Amendoim\") — IMG_2113"
  },
  {
    name: "Recheio de Brigadeiro Gourmet",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Junte todos os ingredientes em uma panela, reservando o chocolate em barra;
      2. Leve ao fogo baixo, mexendo, até soltar do fundo da panela;
      3. Quando começar a soltar, acrescente o chocolate em pedaços e mexa até dissolver;
      4. Cubra com filme plástico e deixe esfriar.
    TEXT
    items: [
      [ "Leite Condensado", 790, "g" ],
      [ "Creme de Leite", 600, "g" ],
      [ "Chocolate em Pó 50%", 24, "g" ]
    ],
    faltam: [ "Chocolate meio amargo — 150 g" ],
    conversoes: [ "2 latas de leite condensado = 790 g", "2 latas de creme de leite = 600 g",
                  "4 c. sopa de chocolate em pó 50% ≈ 24 g" ],
    fonte: "1ª apostila fotografada, p. 28 (\"Recheio de Brigadeiro Gourmet\") — IMG_2115"
  },
  {
    name: "Recheio de Chocolate com Café",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. No liquidificador, bata o creme de leite, o leite, o chocolate em pó, o café solúvel e o amido;
      2. Acrescente ao leite condensado e leve ao fogo baixo, mexendo, até soltar do fundo da panela;
      3. Junte o chocolate em barra picado e misture até dissolver;
      4. Cubra com filme plástico e deixe esfriar.
    TEXT
    items: [
      [ "Leite Condensado", 790, "g" ],
      [ "Creme de Leite", 300, "g" ],
      [ "Leite Integral", 240, "ml" ],
      [ "Chocolate em Pó 50%", 24, "g" ],
      [ "Amido de Milho", 24, "g" ]
    ],
    faltam: [ "Café solúvel — 3 c. sopa", "Chocolate em barra — 100 g (tipo não informado)" ],
    trocas: [ "A fonte pede \"chocolate em pó\" sem teor; foi usado o \"Chocolate em Pó 50%\"." ],
    conversoes: [ "2 latas de leite condensado = 790 g", "1 lata de creme de leite = 300 g",
                  "1 xícara de leite = 240 ml", "4 c. sopa de chocolate em pó ≈ 24 g",
                  "2 c. sopa de amido de milho ≈ 24 g" ],
    fonte: "1ª apostila fotografada, p. 30 (\"Recheio de Chocolate com Café\") — IMG_2117"
  },
  {
    name: "Recheio de Churros",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Misture todos os ingredientes em uma panela e leve ao fogo baixo, mexendo, até o ponto de brigadeiro mole;
      2. Cubra com filme plástico e deixe esfriar.
    TEXT
    items: [
      [ "Leite Condensado", 395, "g" ],
      [ "Leite em Pó Integral", 50, "g" ],
      [ "Farinha de Trigo", 50, "g" ],
      [ "Doce de Leite", 100, "g" ],
      [ "Creme de Leite", 300, "g" ]
    ],
    faltam: [ "Canela em pó — 10 g" ],
    conversoes: [ "1 lata de leite condensado = 395 g", "1 lata de creme de leite = 300 g" ],
    fonte: "1ª apostila fotografada, p. 32 (\"Recheio de Churros\") — IMG_2119"
  },
  {
    name: "Recheio de Coco",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Misture todos os ingredientes em uma panela e leve ao fogo baixo até soltar do fundo;
      2. Cubra com filme plástico e deixe esfriar.
    TEXT
    items: [
      [ "Leite Condensado", 790, "g" ],
      [ "Creme de Leite", 600, "g" ],
      [ "Coco Ralado", 200, "g" ]
    ],
    faltam: [ "Manteiga sem sal — 1 c. sopa (~15 g)" ],
    conversoes: [ "2 latas de leite condensado = 790 g", "2 latas de creme de leite = 600 g" ],
    fonte: "1ª apostila fotografada, p. 34 (\"Recheio de Coco\") — IMG_2121"
  },
  {
    name: "Recheio de Limão",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Misture o amido e o açúcar. Acrescente a água aos poucos, mexendo sempre; junte as gemas e, por fim, o suco de limão;
      2. Leve ao fogo médio, sempre mexendo, e deixe engrossar;
      3. Junte a manteiga e a casca de limão e mexa bem;
      4. Cubra com filme plástico e deixe esfriar.
    TEXT
    items: [
      [ "Açúcar Cristal", 270, "g" ],
      [ "Amido de Milho", 72, "g" ],
      [ "Ovo Branco Grande", 4, "unidade" ],
      [ "Limão", 90, "g" ]
    ],
    faltam: [ "Manteiga sem sal — 6 c. sopa (~90 g)" ],
    trocas: [ "A fonte pede apenas \"açúcar\"; foi usado o \"Açúcar Cristal\".",
              "4 gemas lançadas como 4 ovos." ],
    conversoes: [ "1 e 1/2 xícara de açúcar ≈ 270 g", "6 c. sopa de amido de milho ≈ 72 g",
                  "6 c. sopa de suco de limão = 90 ml ≈ 90 g" ],
    fora: [ "Água — 1 e 1/2 xícara (360 ml)",
            "Casca de limão ralada — 2 c. sopa (sai dos mesmos limões do suco, sem custo extra)" ],
    fonte: "1ª apostila fotografada, p. 36 (\"Recheio de Limão\") — IMG_2123"
  },
  {
    name: "Recheio de Maracujá",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Misture a água e o açúcar e leve ao fogo baixo, sem mexer, até formar uma calda. Reserve;
      2. Dissolva o amido no suco de maracujá, acrescente as gemas e misture;
      3. Acrescente essa mistura à calda e leve ao fogo brando, sem mexer, até engrossar.
    TEXT
    items: [
      [ "Açúcar Cristal", 180, "g" ],
      [ "Amido de Milho", 24, "g" ],
      [ "Ovo Branco Grande", 6, "unidade" ]
    ],
    faltam: [ "Suco de maracujá — 1 xícara (240 ml)" ],
    trocas: [ "A fonte pede apenas \"açúcar\"; foi usado o \"Açúcar Cristal\".",
              "6 gemas lançadas como 6 ovos." ],
    conversoes: [ "1 xícara de açúcar ≈ 180 g", "2 c. sopa de amido de milho ≈ 24 g" ],
    fora: [ "Água — 1 xícara (240 ml)" ],
    fonte: "1ª apostila fotografada, p. 38 (\"Recheio de Maracujá\") — IMG_2125"
  },
  {
    name: "Recheio de Morango",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. No liquidificador, bata o creme de leite, o leite condensado e o suco em pó até ficar bem firme;
      2. Passe para um recipiente e acrescente os morangos picados;
      3. Leve à geladeira.
    TEXT
    items: [
      [ "Leite Condensado", 395, "g" ],
      [ "Creme de Leite", 300, "g" ]
    ],
    faltam: [ "Suco em pó sabor morango — 1 sachê", "Morangos picados — 250 g" ],
    conversoes: [ "1 lata de leite condensado = 395 g", "1 lata de creme de leite = 300 g" ],
    fonte: "1ª apostila fotografada, p. 40 (\"Recheio de Morango\") — IMG_2127"
  },
  {
    name: "Recheio de Ninho Trufado",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Dissolva o leite Ninho no creme de leite;
      2. Misture os demais ingredientes, menos o chocolate em barra, e leve ao fogo baixo mexendo sempre;
      3. Desligue assim que começar a soltar do fundo da panela;
      4. Acrescente o chocolate em barra picado e misture;
      5. Cubra com filme plástico e deixe esfriar.
    TEXT
    items: [
      [ "Leite Condensado", 790, "g" ],
      [ "Creme de Leite", 600, "g" ],
      [ "Leite em Pó Integral", 60, "g" ]
    ],
    faltam: [ "Chocolate branco — 100 g" ],
    trocas: [ "A fonte pede \"leite Ninho\"; foi usado o \"Leite em Pó Integral\"." ],
    conversoes: [ "2 latas de leite condensado = 790 g", "2 latas de creme de leite = 600 g",
                  "10 c. sopa de leite Ninho ≈ 60 g (a apostila dá 1/2 xícara = 50 g)" ],
    fonte: "1ª apostila fotografada, p. 42 (\"Recheio de Ninho Trufado\") — IMG_2129"
  },
  {
    name: "Recheio de Nozes",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. No liquidificador, bata as nozes na potência máxima com o leite, o creme de leite e o amido;
      2. Passe a mistura e o leite condensado para uma panela e leve ao fogo médio, misturando até soltar do fundo;
      3. Cubra com filme plástico e deixe esfriar.
    TEXT
    items: [
      [ "Leite Integral", 240, "ml" ],
      [ "Amido de Milho", 24, "g" ],
      [ "Leite Condensado", 790, "g" ],
      [ "Creme de Leite", 300, "g" ]
    ],
    faltam: [ "Nozes trituradas — 1 xícara" ],
    conversoes: [ "1 xícara de leite = 240 ml", "2 c. sopa de amido de milho ≈ 24 g",
                  "2 latas de leite condensado = 790 g", "1 lata de creme de leite = 300 g" ],
    fonte: "1ª apostila fotografada, p. 44 (\"Recheio de Nozes\") — IMG_2131"
  },
  {
    name: "Recheio de Nutella Cremosa",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Dissolva a farinha no leite;
      2. Misture o creme de leite, o leite condensado, o chocolate em pó e a mistura de farinha e leite e leve ao fogo baixo, sempre mexendo, até o ponto de brigadeiro cremoso. Deixe esfriar;
      3. Por fim, acrescente a Nutella e misture;
      4. Cubra com filme plástico e deixe esfriar.
    TEXT
    items: [
      [ "Leite Condensado", 395, "g" ],
      [ "Creme de Leite", 300, "g" ],
      [ "Leite Integral", 400, "ml" ],
      [ "Farinha de Trigo", 7.5, "g" ],
      [ "Chocolate em Pó 50%", 30, "g" ]
    ],
    faltam: [ "Nutella ou creme de avelã — 1 pote de 140 g" ],
    trocas: [ "A fonte pede \"chocolate em pó\" sem teor; foi usado o \"Chocolate em Pó 50%\"." ],
    conversoes: [ "1 lata de leite condensado = 395 g", "1 lata de creme de leite = 300 g",
                  "1 c. sopa de farinha ≈ 7,5 g", "5 c. sopa de chocolate em pó ≈ 30 g" ],
    fonte: "1ª apostila fotografada, p. 46 (\"Recheio de Nutella Cremosa\") — IMG_2133"
  },
  {
    name: "Recheio de Ninho",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Dissolva o leite Ninho no creme de leite;
      2. Coloque todos os ingredientes na panela e mexa;
      3. Leve ao fogo baixo mexendo devagar, com cuidado para não queimar;
      4. Assim que começar a soltar do fundo, desligue;
      5. Cubra com filme plástico e deixe esfriar.
    TEXT
    items: [
      [ "Leite Condensado", 790, "g" ],
      [ "Creme de Leite", 600, "g" ],
      [ "Leite em Pó Integral", 60, "g" ]
    ],
    faltam: [ "Manteiga sem sal — 1 colher (~15 g)" ],
    trocas: [ "A fonte pede \"leite Ninho\"; foi usado o \"Leite em Pó Integral\"." ],
    conversoes: [ "2 latas de leite condensado = 790 g", "2 latas de creme de leite = 600 g",
                  "10 c. sopa de leite Ninho ≈ 60 g" ],
    fonte: "1ª apostila fotografada, p. 47 (\"Recheio de Ninho\") — IMG_2134"
  },
  {
    name: "Recheio de Oreo",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Na panela, em fogo baixo, coloque o creme de leite e o leite condensado e mexa até o ponto de recheio mole. Desligue o fogo;
      2. Coloque as bolachas sem recheio levemente trituradas e misture. Depois de frio, acrescente o chantilly batido e misture delicadamente.
    TEXT
    items: [
      [ "Creme de Chantilly", 240, "ml" ],
      [ "Leite Condensado", 395, "g" ],
      [ "Creme de Leite", 300, "g" ]
    ],
    faltam: [ "Bolachas Oreo sem recheio — 10 unidades" ],
    conversoes: [ "1 xícara de chantilly batido = 240 ml", "1 lata de leite condensado = 395 g",
                  "1 lata de creme de leite = 300 g" ],
    fonte: "1ª apostila fotografada, p. 49 (\"Recheio de Oreo\") — IMG_2136"
  },
  {
    name: "Recheio de Ovomaltine",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Dissolva o chocolate em pó no creme de leite e coloque na panela;
      2. Coloque a manteiga, o leite condensado e o sal na panela e cozinhe em fogo baixo, mexendo sempre, até o ponto de brigadeiro de enrolar;
      3. Acrescente o Ovomaltine depois de desligar o fogo e misture;
      4. Cubra com filme plástico e deixe esfriar.
    TEXT
    items: [
      [ "Leite Condensado", 790, "g" ],
      [ "Creme de Leite", 600, "g" ],
      [ "Chocolate em Pó 50%", 50, "g" ],
      [ "Sal Refinado", 0.5, "g" ]
    ],
    faltam: [ "Ovomaltine — 100 g", "Manteiga sem sal — 1 c. sopa (~15 g)" ],
    conversoes: [ "2 latas de leite condensado = 790 g", "2 latas de creme de leite = 600 g",
                  "1 pitada de sal ≈ 0,5 g" ],
    fonte: "1ª apostila fotografada, p. 51 (\"Recheio de Ovomaltine\") — IMG_2138"
  },

  # ===========================================================================
  # 2ª apostila — recheios em xícaras, sem número de página
  # ===========================================================================
  {
    name: "Recheio de Morango Fresco",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Em uma tigela, misture os morangos picados com o açúcar e o suco de limão;
      2. Deixe descansar por cerca de 10 minutos para que os morangos liberem seus sucos e o açúcar se dissolva;
      3. Use o recheio imediatamente ou guarde na geladeira até o momento de usar.
    TEXT
    items: [ [ "Açúcar Cristal", 45, "g" ], [ "Limão", 15, "g" ] ],
    faltam: [ "Morangos picados — 2 xícaras" ],
    trocas: [ "A fonte pede apenas \"açúcar\"; foi usado o \"Açúcar Cristal\"." ],
    conversoes: [ "1/4 xícara de açúcar ≈ 45 g", "1 c. sopa de suco de limão = 15 ml ≈ 15 g" ],
    obs: [ "Na apostila o título é só \"Recheio de Morango\"; o nome ganhou \"Fresco\" para não " \
           "colidir com o Recheio de Morango da 1ª apostila (p. 40), que é outra receita." ],
    fonte: "2ª apostila fotografada (\"Recheio de Morango\") — IMG_2140"
  },
  {
    name: "Recheio de Chocolate Cremoso",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Em uma tigela, bata o creme de leite fresco até obter picos suaves;
      2. Adicione o açúcar e a essência de baunilha, batendo até incorporar;
      3. Derreta o chocolate meio amargo no micro-ondas em intervalos de 30 segundos, mexendo entre cada intervalo até ficar homogêneo;
      4. Deixe o chocolate esfriar um pouco antes de misturá-lo delicadamente ao creme batido;
      5. Use como recheio de bolos ou tortas imediatamente ou guarde na geladeira.
    TEXT
    items: [
      [ "Açúcar Cristal", 24, "g" ],
      [ "Essência de Baunilha", 5, "ml" ]
    ],
    faltam: [ "Creme de leite fresco — 1 xícara (240 ml)", "Chocolate meio amargo picado — 1 xícara" ],
    trocas: [ "A fonte pede apenas \"açúcar\"; foi usado o \"Açúcar Cristal\"." ],
    conversoes: [ "2 c. sopa de açúcar ≈ 24 g", "1 c. chá de essência de baunilha = 5 ml" ],
    fonte: "2ª apostila fotografada (\"Recheio de Chocolate Cremoso\") — IMG_2141"
  },
  {
    name: "Recheio de Ganache de Chocolate",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Em uma tigela, aqueça o creme de leite fresco no micro-ondas até começar a ferver (cerca de 1 minuto);
      2. Despeje o creme de leite quente sobre o chocolate picado e deixe descansar por 1 minuto;
      3. Mexa até o chocolate derreter completamente e a mistura ficar homogênea;
      4. Deixe esfriar até obter a consistência desejada antes de usar como recheio.
    TEXT
    items: [],
    faltam: [ "Chocolate meio amargo picado — 1 xícara", "Creme de leite fresco — 1/2 xícara (120 ml)" ],
    obs: [ "A página \"Ganache de Chocolate Meio Amargo\" (IMG_2153) da mesma apostila traz " \
           "exatamente os mesmos ingredientes e preparo; foi cadastrada só esta." ],
    fonte: "2ª apostila fotografada (\"Recheio de Ganache de Chocolate\") — IMG_2142; duplicata em IMG_2153"
  },
  {
    name: "Recheio de Mousse de Chocolate",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Derreta o chocolate meio amargo no micro-ondas em intervalos de 30 segundos, mexendo entre cada intervalo até ficar homogêneo;
      2. Deixe o chocolate esfriar um pouco;
      3. Em uma tigela, bata o creme de leite fresco com o açúcar e a essência de baunilha até obter picos firmes;
      4. Adicione o chocolate derretido ao creme batido e misture delicadamente até incorporar;
      5. Use como recheio de bolos ou tortas imediatamente ou guarde na geladeira.
    TEXT
    items: [
      [ "Açúcar Cristal", 36, "g" ],
      [ "Essência de Baunilha", 5, "ml" ]
    ],
    faltam: [ "Chocolate meio amargo picado — 1 xícara", "Creme de leite fresco — 2 xícaras (480 ml)" ],
    trocas: [ "A fonte pede apenas \"açúcar\"; foi usado o \"Açúcar Cristal\"." ],
    conversoes: [ "3 c. sopa de açúcar ≈ 36 g", "1 c. chá de essência de baunilha = 5 ml" ],
    obs: [ "Rendimento declarado: aproximadamente 2 e 1/2 xícaras de recheio." ],
    fonte: "2ª apostila fotografada (\"Recheio de Mousse de Chocolate\") — IMG_2143"
  },
  {
    name: "Recheio de Chocolate com Avelãs",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Em uma tigela, bata o creme de leite fresco até obter picos suaves;
      2. Adicione o creme de avelã ao creme batido e misture delicadamente até incorporar;
      3. Se desejar, adicione as avelãs picadas para um toque crocante;
      4. Use como recheio de bolos ou tortas imediatamente ou guarde na geladeira.
    TEXT
    items: [],
    faltam: [ "Creme de avelã (tipo Nutella) — 1 xícara", "Creme de leite fresco — 1/2 xícara (120 ml)" ],
    fora: [ "Avelãs picadas — 1/4 xícara (opcional na fonte)" ],
    fonte: "2ª apostila fotografada (\"Recheio de Chocolate com Avelãs\") — IMG_2144"
  },
  {
    name: "Recheio de Trufa de Chocolate",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Derreta o chocolate meio amargo com a manteiga no micro-ondas em intervalos de 30 segundos, mexendo entre cada intervalo até ficar homogêneo;
      2. Aqueça o creme de leite fresco no micro-ondas até começar a ferver;
      3. Despeje o creme de leite quente sobre o chocolate derretido e mexa até ficar homogêneo;
      4. Adicione a essência de rum ou baunilha e misture bem;
      5. Deixe esfriar até obter a consistência desejada antes de usar como recheio.
    TEXT
    items: [ [ "Essência de Baunilha", 5, "ml" ] ],
    faltam: [ "Chocolate meio amargo picado — 1 xícara", "Creme de leite fresco — 1/2 xícara (120 ml)",
              "Manteiga — 1 c. sopa (~15 g)" ],
    trocas: [ "A fonte aceita \"essência de rum ou baunilha\"; foi usada a baunilha, que é a que existe." ],
    conversoes: [ "1 c. chá de essência = 5 ml" ],
    fonte: "2ª apostila fotografada (\"Recheio de Trufa de Chocolate\") — IMG_2145"
  },
  {
    name: "Recheio de Chocolate Branco com Frutas Vermelhas",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Em uma tigela, aqueça o creme de leite fresco no micro-ondas até começar a ferver;
      2. Despeje o creme de leite quente sobre o chocolate branco picado e deixe descansar por 1 minuto;
      3. Mexa até o chocolate derreter completamente e a mistura ficar homogênea;
      4. Adicione as frutas vermelhas picadas e misture delicadamente;
      5. Use como recheio de bolos ou tortas imediatamente ou guarde na geladeira.
    TEXT
    items: [],
    faltam: [ "Chocolate branco picado — 1 xícara", "Creme de leite fresco — 1/2 xícara (120 ml)",
              "Frutas vermelhas picadas (morango, framboesa, mirtilo) — 1/2 xícara" ],
    fonte: "2ª apostila fotografada (\"Recheio de Chocolate Branco com Frutas Vermelhas\") — IMG_2146"
  },
  {
    name: "Recheio de Chocolate Meio Amargo com Café",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Em uma tigela, aqueça o creme de leite fresco no micro-ondas até começar a ferver;
      2. Despeje o creme de leite quente sobre o chocolate picado e deixe descansar por 1 minuto;
      3. Mexa até o chocolate derreter completamente e a mistura ficar homogênea;
      4. Adicione o café forte e misture bem;
      5. Use como recheio de bolos ou tortas imediatamente ou guarde na geladeira.
    TEXT
    items: [],
    faltam: [ "Chocolate meio amargo picado — 1 xícara", "Creme de leite fresco — 1/2 xícara (120 ml)",
              "Café forte — 2 c. sopa (30 ml)" ],
    obs: [ "Na apostila o título é \"Recheio de Chocolate com Café\"; o nome ganhou \"Meio Amargo\" " \
           "para não colidir com a receita homônima da 1ª apostila (p. 30), que é outra." ],
    fonte: "2ª apostila fotografada (\"Recheio de Chocolate com Café\") — IMG_2147"
  },
  {
    name: "Recheio de Nutella Batido",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Em uma tigela, bata o creme de leite fresco com o açúcar de confeiteiro até obter picos suaves;
      2. Adicione a Nutella ao creme batido e misture delicadamente até incorporar;
      3. Use como recheio de bolos ou tortas imediatamente ou guarde na geladeira.
    TEXT
    items: [],
    faltam: [ "Nutella — 1 xícara", "Creme de leite fresco — 1 xícara (240 ml)",
              "Açúcar de confeiteiro — 2 c. sopa" ],
    obs: [ "Na apostila o título é \"Recheio de Nutella Cremoso\"; foi renomeado para não se " \
           "confundir com o \"Recheio de Nutella Cremosa\" da 1ª apostila (p. 46), que é cozido." ],
    fonte: "2ª apostila fotografada (\"Recheio de Nutella Cremoso\") — IMG_2148"
  },
  {
    name: "Recheio de Nutella com Ovomaltine",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Em uma tigela, bata o creme de leite fresco até obter picos suaves;
      2. Adicione a Nutella e o Ovomaltine ao creme batido e misture delicadamente até incorporar;
      3. Use como recheio de bolos ou tortas imediatamente ou guarde na geladeira.
    TEXT
    items: [],
    faltam: [ "Nutella — 1 xícara", "Ovomaltine — 1/2 xícara", "Creme de leite fresco — 1 xícara (240 ml)" ],
    fonte: "2ª apostila fotografada (\"Recheio de Nutella com Ovomaltine\") — IMG_2149"
  },
  {
    name: "Recheio de Nutella com Cream Cheese",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Em uma tigela, bata o cream cheese com o açúcar de confeiteiro até obter uma mistura cremosa;
      2. Adicione a Nutella e misture até incorporar completamente;
      3. Use como recheio de bolos ou tortas imediatamente ou guarde na geladeira.
    TEXT
    items: [],
    faltam: [ "Nutella — 1 xícara", "Cream cheese em temperatura ambiente — 1 xícara",
              "Açúcar de confeiteiro — 1/2 xícara" ],
    fonte: "2ª apostila fotografada (\"Recheio de Nutella com Cream Cheese\") — IMG_2150"
  },
  {
    name: "Recheio de Ovomaltine com Leite Condensado",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Em uma tigela, misture o leite condensado com o Ovomaltine até obter uma mistura homogênea;
      2. Adicione o creme de leite fresco e misture bem;
      3. Use como recheio de bolos ou tortas imediatamente ou guarde na geladeira.
    TEXT
    items: [ [ "Leite Condensado", 395, "g" ] ],
    faltam: [ "Ovomaltine — 1 xícara", "Creme de leite fresco — 1 xícara (240 ml)" ],
    conversoes: [ "1 lata de leite condensado = 395 g" ],
    fonte: "2ª apostila fotografada (\"Recheio de Ovomaltine com Leite Condensado\") — IMG_2151"
  },
  {
    name: "Recheio de Nutella com Morangos",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Em uma tigela, bata o creme de leite fresco até obter picos suaves;
      2. Adicione a Nutella ao creme batido e misture delicadamente até incorporar;
      3. Adicione os morangos picados e misture bem;
      4. Use como recheio de bolos ou tortas imediatamente ou guarde na geladeira.
    TEXT
    items: [],
    faltam: [ "Nutella — 1 xícara", "Creme de leite fresco — 1 xícara (240 ml)", "Morangos picados — 1 xícara" ],
    fonte: "2ª apostila fotografada (\"Recheio de Nutella com Morangos\") — IMG_2152"
  },
  {
    name: "Ganache de Chocolate Branco",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Em uma tigela, aqueça o creme de leite fresco no micro-ondas até começar a ferver (cerca de 1 minuto);
      2. Despeje o creme de leite quente sobre o chocolate branco picado e deixe descansar por 1 minuto;
      3. Mexa até o chocolate derreter completamente e a mistura ficar homogênea;
      4. Deixe esfriar até obter a consistência desejada antes de usar como recheio.
    TEXT
    items: [],
    faltam: [ "Chocolate branco picado — 1 xícara", "Creme de leite fresco — 1/2 xícara (120 ml)" ],
    fonte: "2ª apostila fotografada (\"Ganache de Chocolate Branco\") — IMG_2154"
  },
  {
    name: "Ganache de Nutella",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Em uma tigela, aqueça o creme de leite fresco no micro-ondas até começar a ferver (cerca de 1 minuto);
      2. Despeje o creme de leite quente sobre a Nutella e deixe descansar por 1 minuto;
      3. Mexa até a Nutella e o creme de leite ficarem completamente incorporados;
      4. Deixe esfriar até obter a consistência desejada antes de usar como recheio.
    TEXT
    items: [],
    faltam: [ "Nutella — 1 xícara", "Creme de leite fresco — 1/2 xícara (120 ml)" ],
    fonte: "2ª apostila fotografada (\"Ganache de Nutella\") — IMG_2155"
  },
  {
    name: "Ganache de Chocolate com Menta",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Em uma tigela, aqueça o creme de leite fresco no micro-ondas até começar a ferver (cerca de 1 minuto);
      2. Despeje o creme de leite quente sobre o chocolate picado e deixe descansar por 1 minuto;
      3. Mexa até o chocolate derreter completamente e a mistura ficar homogênea;
      4. Adicione a essência de menta e misture bem;
      5. Deixe esfriar até obter a consistência desejada antes de usar como recheio.
    TEXT
    items: [],
    faltam: [ "Chocolate meio amargo picado — 1 xícara", "Creme de leite fresco — 1/2 xícara (120 ml)",
              "Essência de menta — 1 c. chá (5 ml)" ],
    fonte: "2ª apostila fotografada (\"Ganache de Chocolate com Menta\") — IMG_2156"
  },
  {
    name: "Recheio de Pistache Simples",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Em uma tigela, bata o creme de leite fresco com o açúcar de confeiteiro até obter picos suaves;
      2. Adicione a pasta de pistache ao creme batido e misture delicadamente até incorporar;
      3. Use como recheio de bolos ou tortas imediatamente ou guarde na geladeira.
    TEXT
    items: [],
    faltam: [ "Creme de leite fresco — 1 xícara (240 ml)", "Pasta de pistache — 1/2 xícara",
              "Açúcar de confeiteiro — 2 c. sopa" ],
    fonte: "2ª apostila fotografada (\"Recheio de Pistache Simples\") — IMG_2157"
  },
  {
    name: "Recheio de Pistache com Chocolate Branco",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Em uma tigela, aqueça o creme de leite fresco no micro-ondas até começar a ferver (cerca de 1 minuto);
      2. Despeje o creme de leite quente sobre o chocolate branco picado e deixe descansar por 1 minuto;
      3. Mexa até o chocolate derreter completamente e a mistura ficar homogênea;
      4. Adicione a pasta de pistache e misture bem;
      5. Deixe esfriar até obter a consistência desejada antes de usar como recheio.
    TEXT
    items: [],
    faltam: [ "Chocolate branco picado — 1 xícara", "Creme de leite fresco — 1/2 xícara (120 ml)",
              "Pasta de pistache — 1/2 xícara" ],
    fonte: "2ª apostila fotografada (\"Recheio de Pistache com Chocolate Branco\") — IMG_2158"
  },
  {
    name: "Recheio de Pistache com Leite Condensado",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Em uma tigela, misture o leite condensado com a pasta de pistache até obter uma mistura homogênea;
      2. Adicione o creme de leite fresco e misture bem;
      3. Use como recheio de bolos ou tortas imediatamente ou guarde na geladeira.
    TEXT
    items: [ [ "Leite Condensado", 395, "g" ] ],
    faltam: [ "Pasta de pistache — 1/2 xícara", "Creme de leite fresco — 1/2 xícara (120 ml)" ],
    conversoes: [ "1 lata de leite condensado = 395 g" ],
    fonte: "2ª apostila fotografada (\"Recheio de Pistache com Leite Condensado\") — IMG_2159"
  },
  {
    name: "Recheio de Pistache com Ricota",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Em uma tigela, bata a ricota com o açúcar de confeiteiro até obter uma mistura cremosa;
      2. Adicione a pasta de pistache e misture até incorporar completamente;
      3. Em outra tigela, bata o creme de leite fresco até obter picos suaves;
      4. Incorpore o creme de leite batido à mistura de pistache e ricota, misturando delicadamente;
      5. Use como recheio de bolos ou tortas imediatamente ou guarde na geladeira.
    TEXT
    items: [],
    faltam: [ "Ricota fresca — 1 xícara", "Pasta de pistache — 1/2 xícara",
              "Açúcar de confeiteiro — 1/4 xícara", "Creme de leite fresco — 1/2 xícara (120 ml)" ],
    fonte: "2ª apostila fotografada (\"Recheio de Pistache com Ricota\") — IMG_2160"
  },
  {
    name: "Recheio de Morango com Iogurte Grego",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Lave e pique os morangos;
      2. Em uma tigela, combine o iogurte grego com o mel (ou açúcar), o suco de limão e a essência de baunilha, se estiver usando;
      3. Adicione os morangos picados à mistura de iogurte e misture bem;
      4. Deixe na geladeira por pelo menos 30 minutos para que os sabores se misturem.
    TEXT
    items: [ [ "Açúcar Cristal", 45, "g" ], [ "Limão", 15, "g" ] ],
    faltam: [ "Iogurte grego natural — 1 xícara", "Morangos frescos picados — 1/2 xícara" ],
    trocas: [ "A fonte aceita \"mel ou açúcar a gosto\"; foi lançado o açúcar (Açúcar Cristal)." ],
    conversoes: [ "1/4 xícara de açúcar ≈ 45 g", "1 c. sopa de suco de limão = 15 ml ≈ 15 g" ],
    fora: [ "Essência de baunilha — 1 c. chá (opcional na fonte)" ],
    fonte: "2ª apostila fotografada (\"Recheio de Morango com Iogurte Grego\") — IMG_2161"
  },
  {
    name: "Recheio de Morango com Mascarpone e Biscoito",
    category: "Recheio",
    yield_quantity: 1, yield_unit: "unidade",
    instructions: <<~TEXT.strip,
      1. Bata o mascarpone com o açúcar até ficar cremoso;
      2. Misture os morangos picados ao mascarpone;
      3. Incorpore os biscoitos triturados delicadamente;
      4. Deixe na geladeira por 1 hora antes de usar.
    TEXT
    items: [ [ "Açúcar Cristal", 45, "g" ] ],
    faltam: [ "Mascarpone — 250 g", "Morangos frescos picados — 1/2 xícara",
              "Biscoitos triturados (de chocolate ou amanteigado) — 1/2 xícara" ],
    trocas: [ "A fonte pede apenas \"açúcar\"; foi usado o \"Açúcar Cristal\"." ],
    conversoes: [ "1/4 xícara de açúcar ≈ 45 g" ],
    fonte: "2ª apostila fotografada (\"Recheio de Morango com Mascarpone e Biscoito\") — IMG_2162"
  },

  # ===========================================================================
  # 3ª apostila — pesos em gramas, rendimento e validade declarados
  # ===========================================================================
  {
    name: "Ganache Meio Amargo",
    category: "Recheio",
    yield_quantity: 400, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. Em um bowl, coloque o chocolate e o creme de leite;
      2. Leve ao micro-ondas de 30 em 30 segundos, misturando sempre, até o chocolate derreter e a ganache ficar homogênea;
      3. Deixe em temperatura ambiente até atingir a consistência adequada para recheio ou cobertura.
    TEXT
    items: [ [ "Creme de Leite", 200, "g" ] ],
    faltam: [ "Chocolate meio amargo — 200 g" ],
    trocas: [ "\"Creme de leite 17%\" é o de caixinha: \"Creme de Leite\" do cadastro." ],
    obs: [ VALIDADE_GANACHE ],
    fonte: "3ª apostila fotografada (\"Ganache Meio Amargo\") — IMG_2163"
  },
  {
    name: "Ganache ao Leite",
    category: "Recheio",
    yield_quantity: 470, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. Em um bowl, coloque o chocolate e o creme de leite;
      2. Leve ao micro-ondas de 30 em 30 segundos, misturando sempre, até o chocolate derreter e a ganache ficar homogênea;
      3. Deixe em temperatura ambiente até atingir a consistência adequada para recheio ou cobertura.
    TEXT
    items: [ [ "Creme de Leite", 170, "g" ] ],
    faltam: [ "Chocolate ao leite — 300 g" ],
    obs: [ VALIDADE_GANACHE ],
    fonte: "3ª apostila fotografada (\"Ganache ao Leite\") — IMG_2164"
  },
  {
    name: "Ganache Branca",
    category: "Recheio",
    yield_quantity: 425, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. Em um bowl, coloque o chocolate e o creme de leite;
      2. Leve ao micro-ondas de 15 em 15 segundos, misturando sempre, até o chocolate derreter e a ganache ficar homogênea;
      3. Deixe em temperatura ambiente até atingir a consistência adequada para recheio ou cobertura.
    TEXT
    items: [ [ "Creme de Leite", 125, "g" ] ],
    faltam: [ "Chocolate branco — 300 g" ],
    obs: [ VALIDADE_GANACHE ],
    fonte: "3ª apostila fotografada (\"Ganache Branca\") — IMG_2165"
  },
  {
    name: "Ganache Blend",
    category: "Recheio",
    yield_quantity: 390, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. Em um bowl, coloque os dois chocolates e o creme de leite;
      2. Leve ao micro-ondas de 30 em 30 segundos, misturando sempre, até o chocolate derreter e a ganache ficar homogênea;
      3. Deixe em temperatura ambiente até atingir a consistência adequada para recheio ou cobertura.
    TEXT
    items: [ [ "Creme de Leite", 150, "g" ] ],
    faltam: [ "Chocolate ao leite — 120 g", "Chocolate meio amargo — 120 g" ],
    obs: [ VALIDADE_GANACHE ],
    fonte: "3ª apostila fotografada (\"Ganache Blend\") — IMG_2166"
  },
  {
    name: "Creme de Frutas Vermelhas",
    category: "Recheio",
    yield_quantity: 560, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. Na batedeira, bata a manteiga em temperatura ambiente com o açúcar de confeiteiro até ficar cremoso;
      2. Acrescente o cream cheese, também em temperatura ambiente, e misture até incorporar;
      3. Acrescente a baunilha e a pasta de frutas vermelhas e misture novamente;
      4. Mantenha na geladeira se não for usar na hora.
    TEXT
    items: [ [ "Essência de Baunilha", 15, "ml" ] ],
    faltam: [ "Cream cheese — 200 g", "Manteiga sem sal — 100 g", "Açúcar de confeiteiro — 200 g",
              "Geleia ou pasta de frutas vermelhas — 60 g" ],
    trocas: [ "A fonte pede \"extrato ou pasta de baunilha\"; foi usada a \"Essência de Baunilha\"." ],
    conversoes: [ "1 c. sopa de extrato de baunilha = 15 ml" ],
    obs: [ VALIDADE_CREME ],
    fonte: "3ª apostila fotografada (\"Creme de Frutas Vermelhas\") — IMG_2167"
  },
  {
    name: "Ganache de Nutella com Chocolate ao Leite",
    category: "Recheio",
    yield_quantity: 400, yield_unit: "g",
    instructions: NovaApostila.ganache_preparo("chocolate", "Adicione a Nutella e misture bem;"),
    items: [ [ "Creme de Leite", 100, "g" ] ],
    faltam: [ "Chocolate ao leite — 200 g", "Nutella — 100 g" ],
    obs: [ "A quantidade de Nutella pode ser ajustada ao gosto (observação da própria apostila).",
           "Na apostila o título é \"Ganache de Nutella\"; o nome ganhou \"com Chocolate ao Leite\" " \
           "para não colidir com a Ganache de Nutella da 2ª apostila (IMG_2155).",
           VALIDADE_GANACHE ],
    fonte: "3ª apostila fotografada (\"Ganache de Nutella\") — IMG_2168"
  },
  {
    name: "Ganache de Pistache",
    category: "Recheio",
    yield_quantity: 400, yield_unit: "g",
    instructions: NovaApostila.ganache_preparo("chocolate branco", "Adicione a pasta de pistache e misture bem;",
                                  "Adicione o pistache picado e misture novamente;"),
    items: [ [ "Creme de Leite", 100, "g" ] ],
    faltam: [ "Chocolate branco — 200 g", "Pasta de pistache — 50 g", "Pistache picado — 50 g" ],
    obs: [ "A página traz a observação \"você pode usar outras frutas vermelhas no lugar dos " \
           "morangos\", copiada da Ganache de Frutas Vermelhas — não se aplica a esta receita.",
           VALIDADE_GANACHE ],
    fonte: "3ª apostila fotografada (\"Ganache de Pistache\") — IMG_2169"
  },
  {
    name: "Ganache de Amêndoas",
    category: "Recheio",
    yield_quantity: 450, yield_unit: "g",
    instructions: NovaApostila.ganache_preparo("chocolate", "Adicione a pasta de amêndoas e misture bem;",
                                  "Adicione as amêndoas picadas e misture novamente;"),
    items: [ [ "Creme de Leite", 150, "g" ] ],
    faltam: [ "Chocolate meio amargo — 200 g", "Amêndoas torradas e picadas — 50 g",
              "Pasta de amêndoas — 50 g" ],
    obs: [ VALIDADE_GANACHE ],
    fonte: "3ª apostila fotografada (\"Ganache de Amêndoas\") — IMG_2170"
  },
  {
    name: "Ganache de Kinder Bueno",
    category: "Recheio",
    yield_quantity: 420, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. Em um bowl, coloque o creme de leite e o leite em pó e misture até dissolver o leite em pó;
      2. Acrescente o chocolate picado e leve ao micro-ondas de 30 em 30 segundos, misturando sempre, até o chocolate derreter e a ganache ficar homogênea;
      3. Adicione a pasta de avelã e misture bem;
      4. Adicione o Kinder Bueno picado e misture novamente;
      5. Deixe em temperatura ambiente até atingir a consistência adequada para recheio ou cobertura.
    TEXT
    items: [
      [ "Creme de Leite", 80, "g" ],
      [ "Leite em Pó Integral", 50, "g" ]
    ],
    faltam: [ "Chocolate branco — 200 g", "Pasta de avelã — 50 g", "Kinder Bueno picado — 40 g" ],
    obs: [ VALIDADE_GANACHE ],
    fonte: "3ª apostila fotografada (\"Ganache de Kinder Bueno\") — IMG_2171"
  },
  {
    name: "Ganache de Ovomaltine",
    category: "Recheio",
    yield_quantity: 400, yield_unit: "g",
    instructions: NovaApostila.ganache_preparo("chocolate", "Adicione o pó de Ovomaltine e misture;",
                                  "Adicione os rocks de Ovomaltine e misture novamente;"),
    items: [ [ "Creme de Leite", 100, "g" ] ],
    faltam: [ "Chocolate ao leite — 200 g", "Ovomaltine em pó — 50 g", "Ovomaltine Rocks — 50 g" ],
    obs: [ VALIDADE_GANACHE ],
    fonte: "3ª apostila fotografada (\"Ganache de Ovomaltine\") — IMG_2172"
  },
  {
    name: "Ganache de Ferrero",
    category: "Recheio",
    yield_quantity: 450, yield_unit: "g",
    instructions: NovaApostila.ganache_preparo("chocolate", "Adicione as pastas e misture bem;",
                                  "Adicione os Ferrero Rocher picados e misture novamente;"),
    items: [ [ "Creme de Leite", 100, "g" ] ],
    faltam: [ "Chocolate ao leite — 200 g", "Avelãs torradas e picadas — 50 g", "Pasta de avelã — 50 g",
              "Ferrero Rocher picados — 2 unidades" ],
    fora: [ "Pasta de baunilha — 10 g (opcional na fonte)" ],
    obs: [ VALIDADE_GANACHE ],
    fonte: "3ª apostila fotografada (\"Ganache de Ferrero\") — IMG_2173"
  },
  {
    name: "Ganache de Raffaello",
    category: "Recheio",
    yield_quantity: 490, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. Em um bowl, coloque o creme de leite e o leite em pó e misture até dissolver o leite em pó;
      2. Acrescente o chocolate picado e leve ao micro-ondas de 30 em 30 segundos, misturando sempre, até o chocolate derreter e a ganache ficar homogênea;
      3. Adicione o coco ralado e misture bem;
      4. Adicione o Raffaello e as amêndoas picadas e misture novamente;
      5. Deixe em temperatura ambiente até atingir a consistência adequada para recheio ou cobertura.
    TEXT
    items: [
      [ "Creme de Leite", 100, "g" ],
      [ "Coco Ralado", 50, "g" ],
      [ "Leite em Pó Integral", 50, "g" ]
    ],
    faltam: [ "Chocolate branco — 200 g", "Raffaello picado — 40 g", "Amêndoas picadas — 50 g" ],
    obs: [ VALIDADE_GANACHE ],
    fonte: "3ª apostila fotografada (\"Ganache de Raffaello\") — IMG_2174"
  },
  {
    name: "Ganache de Maracujá",
    category: "Recheio",
    yield_quantity: 650, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. Pique o chocolate em pedaços pequenos e coloque em uma tigela grande;
      2. Aqueça o creme de leite e a manteiga no micro-ondas;
      3. Despeje essa mistura quente sobre o chocolate e mexa até todo o chocolate derreter;
      4. Adicione o suco de maracujá e misture bem;
      5. Deixe a mistura em temperatura ambiente até atingir a consistência adequada para recheio ou cobertura.
    TEXT
    items: [ [ "Creme de Leite", 80, "g" ] ],
    faltam: [ "Chocolate branco — 400 g", "Suco de maracujá — 100 g", "Manteiga — 70 g" ],
    obs: [ VALIDADE_GANACHE ],
    fonte: "3ª apostila fotografada (\"Ganache de Maracujá\") — IMG_2175"
  },
  {
    name: "Cream Cheese Frosting",
    category: "Recheio",
    yield_quantity: 360, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. Na batedeira, bata a manteiga em temperatura ambiente com o açúcar de confeiteiro até ficar cremoso;
      2. Acrescente o cream cheese e misture até incorporar;
      3. Mantenha na geladeira se não for usar na hora.
    TEXT
    items: [],
    faltam: [ "Cream cheese — 180 g", "Manteiga sem sal — 60 g", "Açúcar de confeiteiro (glaçúcar) — 120 g" ],
    obs: [ "É a base do \"Recheio de Romeo e Julieta\".", VALIDADE_CREME ],
    fonte: "3ª apostila fotografada (\"Cream Cheese Frosting\") — IMG_2176"
  },
  {
    name: "Ganache de Frutas Vermelhas",
    category: "Recheio",
    yield_quantity: 380, yield_unit: "g",
    instructions: NovaApostila.ganache_preparo("chocolate branco", "Adicione a geleia de frutas vermelhas e misture bem;",
                                  "Adicione os morangos picados e misture novamente;"),
    items: [ [ "Creme de Leite", 80, "g" ] ],
    faltam: [ "Chocolate branco — 200 g", "Geleia de frutas vermelhas — 50 g", "Morangos picados — 50 g" ],
    obs: [ "Pode-se usar outras frutas vermelhas no lugar dos morangos (observação da apostila).",
           VALIDADE_GANACHE ],
    fonte: "3ª apostila fotografada (\"Ganache de Frutas Vermelhas\") — IMG_2177"
  },
  {
    name: "Creme de Amendoim",
    category: "Recheio",
    yield_quantity: 650, yield_unit: "g",
    instructions: PREPARO_CREAM_CHEESE,
    items: [ [ "Essência de Baunilha", 5, "ml" ] ],
    faltam: [ "Cream cheese — 225 g", "Manteiga sem sal — 115 g", "Açúcar de confeiteiro — 200 g",
              "Pasta de amendoim — 100 g" ],
    trocas: [ "A fonte pede \"extrato ou pasta de baunilha\"; foi usada a \"Essência de Baunilha\"." ],
    conversoes: [ "1 c. chá de extrato de baunilha = 5 ml" ],
    obs: [ VALIDADE_CREME ],
    fonte: "3ª apostila fotografada (\"Creme de Amendoim\") — IMG_2178"
  },
  {
    name: "Creme de Nozes",
    category: "Recheio",
    yield_quantity: 650, yield_unit: "g",
    instructions: PREPARO_CREAM_CHEESE,
    items: [ [ "Essência de Baunilha", 5, "ml" ] ],
    faltam: [ "Cream cheese — 225 g", "Manteiga sem sal — 115 g", "Açúcar de confeiteiro — 200 g",
              "Nozes picadas — 100 g" ],
    trocas: [ "A fonte pede \"extrato de baunilha\"; foi usada a \"Essência de Baunilha\"." ],
    conversoes: [ "1 c. chá de extrato de baunilha = 5 ml" ],
    obs: [ VALIDADE_CREME ],
    fonte: "3ª apostila fotografada (\"Creme de Nozes\") — IMG_2179"
  },
  {
    name: "Creme de Pêssego",
    category: "Recheio",
    yield_quantity: 650, yield_unit: "g",
    instructions: PREPARO_CREAM_CHEESE,
    items: [ [ "Essência de Baunilha", 5, "ml" ] ],
    faltam: [ "Cream cheese — 225 g", "Manteiga sem sal — 115 g", "Açúcar de confeiteiro — 200 g",
              "Purê de pêssego (fresco ou em conserva) — 100 g" ],
    trocas: [ "A fonte pede \"extrato de baunilha\"; foi usada a \"Essência de Baunilha\"." ],
    conversoes: [ "1 c. chá de extrato de baunilha = 5 ml" ],
    obs: [ VALIDADE_CREME ],
    fonte: "3ª apostila fotografada (\"Creme de Pêssego\") — IMG_2180"
  },
  {
    name: "Creme de Manga",
    category: "Recheio",
    yield_quantity: 650, yield_unit: "g",
    instructions: PREPARO_CREAM_CHEESE,
    items: [ [ "Essência de Baunilha", 5, "ml" ], [ "Manga", 100, "g" ] ],
    faltam: [ "Cream cheese — 225 g", "Manteiga sem sal — 115 g", "Açúcar de confeiteiro — 200 g" ],
    trocas: [ "A fonte pede \"extrato de baunilha\"; foi usada a \"Essência de Baunilha\"." ],
    conversoes: [ "1 c. chá de extrato de baunilha = 5 ml",
                  "Purê de manga — 100 g = polpa batida (a perda da Manga cobre casca e caroço)" ],
    obs: [ VALIDADE_CREME ],
    fonte: "3ª apostila fotografada (\"Creme de Manga\") — IMG_2181"
  },
  {
    name: "Creme de Pistache",
    category: "Recheio",
    yield_quantity: 650, yield_unit: "g",
    instructions: PREPARO_CREAM_CHEESE,
    items: [ [ "Essência de Baunilha", 5, "ml" ] ],
    faltam: [ "Cream cheese — 225 g", "Manteiga sem sal — 115 g", "Açúcar de confeiteiro — 200 g",
              "Pistache sem casca e sem sal, triturado, ou pasta de pistache — 60 g" ],
    trocas: [ "A fonte pede \"extrato de baunilha\"; foi usada a \"Essência de Baunilha\"." ],
    conversoes: [ "1 c. chá de extrato de baunilha = 5 ml" ],
    obs: [ VALIDADE_CREME ],
    fonte: "3ª apostila fotografada (\"Creme de Pistache\") — IMG_2182"
  },
  {
    name: "Cream Cheese de Chocolate",
    category: "Recheio",
    yield_quantity: 790, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. Na batedeira, bata a manteiga em temperatura ambiente com o açúcar de confeiteiro até ficar cremoso;
      2. Acrescente o cream cheese, também em temperatura ambiente, e misture até incorporar;
      3. Acrescente a baunilha e o chocolate derretido e misture novamente;
      4. Mantenha na geladeira se não for usar na hora.
    TEXT
    items: [ [ "Essência de Baunilha", 5, "ml" ] ],
    faltam: [ "Cream cheese — 225 g", "Manteiga sem sal — 115 g", "Chocolate meio amargo derretido — 200 g",
              "Açúcar de confeiteiro — 250 g" ],
    trocas: [ "A fonte pede \"extrato de baunilha\"; foi usada a \"Essência de Baunilha\"." ],
    conversoes: [ "1 c. chá de extrato de baunilha = 5 ml" ],
    obs: [ VALIDADE_CREME ],
    fonte: "3ª apostila fotografada (\"Cream Cheese de Chocolate\") — IMG_2183"
  },
  {
    name: "Recheio de Romeo e Julieta",
    category: "Recheio",
    yield_quantity: 610, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. Em um recipiente, coloque a goiabada cortada em pedaços pequenos e reserve;
      2. Aqueça a água no micro-ondas;
      3. Acrescente a água aquecida ao recipiente com a goiabada e use o mixer ou o liquidificador para homogeneizar a calda de goiabada;
      4. Combine essa calda com o Cream Cheese Frosting para completar o romeo e julieta;
      5. Lembre-se de usar os recheios gelados.
    TEXT
    items: [ [ :recipe, "Cream Cheese Frosting", 360, "g" ] ],
    faltam: [ "Goiabada picada — 150 g" ],
    fora: [ "Água — 100 g" ],
    obs: [ "A apostila declara \"Rende 250 g\", que corresponde só à calda de goiabada " \
           "(150 g + 100 g). Como a receita também leva os 360 g de Cream Cheese Frosting, o " \
           "rendimento cadastrado é 610 g, para o custo por grama não sair inflado.",
           "Validade (apostila): 15 dias na geladeira, 90 dias no congelador, 7 dias em " \
           "temperatura ambiente." ],
    fonte: "3ª apostila fotografada (\"Recheio de Romeo e Julieta\", que remete ao Cream Cheese " \
           "Frosting \"da página 15\") — IMG_2184"
  },
  {
    name: "Creme Alpino",
    category: "Recheio",
    yield_quantity: 720, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. Na batedeira, bata o doce de leite, o creme de leite e o chocolate em pó até ficar homogêneo;
      2. Derreta o chocolate no micro-ondas de 30 em 30 segundos e acrescente ao preparo na batedeira;
      3. Misture até ficar homogêneo e reserve na geladeira por pelo menos 4 horas antes de usar.
    TEXT
    items: [
      [ "Doce de Leite", 300, "g" ],
      [ "Creme de Leite", 150, "g" ],
      [ "Chocolate em Pó 50%", 40, "g" ]
    ],
    faltam: [ "Chocolate blend (ao leite + meio amargo) — 230 g" ],
    obs: [ VALIDADE_GANACHE ],
    fonte: "3ª apostila fotografada (\"Creme Alpino\") — IMG_2185"
  },
  {
    name: "Mousse de Limão",
    category: "Recheio",
    yield_quantity: 750, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. No micro-ondas, derreta o chocolate branco de 30 em 30 segundos;
      2. Acrescente o creme de leite e misture com a ajuda de um mixer;
      3. Incorpore o suco de limão e misture novamente com o mixer;
      4. Na batedeira, bata o creme de leite fresco até virar chantilly;
      5. Com a ajuda de uma espátula de silicone, incorpore cuidadosamente o chantilly batido na ganache, com movimentos circulares e envolventes de cima para baixo;
      6. Reserve na geladeira por pelo menos 4 horas antes de usar.
    TEXT
    items: [
      [ "Creme de Leite", 100, "g" ],
      [ "Creme de Chantilly", 150, "ml" ],
      [ "Limão", 20, "g" ]
    ],
    faltam: [ "Chocolate branco — 500 g" ],
    trocas: [ CREME_FRESCO_OU_CHANTILLY ],
    obs: [ VALIDADE_CREME ],
    fonte: "3ª apostila fotografada (\"Mousse de Limão\") — IMG_2186"
  },
  {
    name: "Nata com Morango",
    category: "Recheio",
    yield_quantity: 700, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. Na batedeira, bata a nata e o leite condensado até virar chantilly;
      2. Acrescente os morangos cortados e consuma em até 24 horas.
    TEXT
    items: [ [ "Leite Condensado", 100, "g" ] ],
    faltam: [ "Nata — 400 g", "Morango cortado — 200 g" ],
    obs: [ "Validade (apostila): 1 dia na geladeira." ],
    fonte: "3ª apostila fotografada (\"Nata com Morango\") — IMG_2187"
  },
  {
    name: "Nhá Benta de Leite Ninho",
    category: "Recheio",
    yield_quantity: 700, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. No bowl da batedeira, coloque o leite condensado e o leite em pó e misture com a ajuda de uma espátula de silicone até ficar homogêneo;
      2. Coloque o resto dos ingredientes e bata na batedeira até o creme triplicar de volume;
      3. Este creme pode ser usado imediatamente, de preferência em bolos no pote ou outros preparos que não precisem de textura de recheio firme.
    TEXT
    items: [
      [ "Leite Condensado", 395, "g" ],
      [ "Creme de Leite", 200, "g" ],
      [ "Leite em Pó Integral", 100, "g" ],
      [ "Emulsificante", 30, "g" ]
    ],
    trocas: [ "A fonte pede \"leite Ninho\"; foi usado o \"Leite em Pó Integral\"." ],
    obs: [ VALIDADE_CREME ],
    fonte: "3ª apostila fotografada (\"Nhá Benta de Leite Ninho\") — IMG_2188"
  },
  {
    name: "Nhá Benta de Chocolate",
    category: "Recheio",
    yield_quantity: 700, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. No bowl da batedeira, coloque o leite condensado e o chocolate em pó e misture com a ajuda de uma espátula de silicone até ficar homogêneo;
      2. Coloque o resto dos ingredientes e bata na batedeira até o creme triplicar de volume;
      3. Este creme pode ser usado imediatamente, de preferência em bolos no pote ou outros preparos que não precisem de textura de recheio firme.
    TEXT
    items: [
      [ "Leite Condensado", 395, "g" ],
      [ "Creme de Leite", 200, "g" ],
      [ "Chocolate em Pó 50%", 100, "g" ],
      [ "Emulsificante", 30, "g" ]
    ],
    obs: [ VALIDADE_CREME ],
    fonte: "3ª apostila fotografada (\"Nhá Benta de Chocolate\") — IMG_2189"
  },
  {
    name: "Mousse de Doce de Leite",
    category: "Recheio",
    yield_quantity: 700, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. Na batedeira, bata o doce de leite até ficar com uma cor mais clara;
      2. Em outra tigela, bata o creme de leite fresco até ficar em ponto de chantilly;
      3. Acrescente o chantilly ao doce de leite aos poucos, de forma envolvente, até incorporar por completo;
      4. Este recheio pode ser usado de imediato; não precisa de descanso na geladeira.
    TEXT
    items: [
      [ "Doce de Leite", 500, "g" ],
      [ "Creme de Chantilly", 200, "ml" ]
    ],
    trocas: [ CREME_FRESCO_OU_CHANTILLY ],
    obs: [ "Validade (apostila): 5 dias na geladeira, 90 dias no congelador, 1 dia em temperatura ambiente." ],
    fonte: "3ª apostila fotografada (\"Mousse de Doce de Leite\") — IMG_2190"
  },
  {
    name: "Recheio de Branca de Neve",
    category: "Recheio",
    yield_quantity: 1025, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. No bowl da batedeira, coloque o leite condensado e o leite em pó e misture com a ajuda de uma espátula de silicone até ficar homogêneo;
      2. Coloque o resto dos ingredientes e bata na batedeira até o creme triplicar de volume;
      3. Acrescente os morangos picados e misture delicadamente;
      4. Este creme pode ser usado imediatamente, de preferência em bolos no pote ou outros preparos que não precisem de textura de recheio firme.
    TEXT
    items: [
      [ "Leite Condensado", 395, "g" ],
      [ "Creme de Leite", 200, "g" ],
      [ "Leite em Pó Integral", 100, "g" ],
      [ "Coco Ralado", 100, "g" ],
      [ "Emulsificante", 30, "g" ]
    ],
    faltam: [ "Morango picado — 200 g" ],
    obs: [ "Validade (apostila): 1 dia na geladeira." ],
    fonte: "3ª apostila fotografada (\"Recheio de Branca de Neve\") — IMG_2191"
  },
  {
    name: "Creme de Especiarias",
    category: "Recheio",
    yield_quantity: 750, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. No micro-ondas, derreta o chocolate branco de 30 em 30 segundos;
      2. Acrescente o creme de leite e misture com a ajuda de um mixer;
      3. Incorpore as especiarias;
      4. Na batedeira, bata o creme de leite fresco até virar chantilly;
      5. Com a ajuda de uma espátula de silicone, incorpore cuidadosamente o chantilly batido na ganache, com movimentos circulares e envolventes de cima para baixo;
      6. Reserve na geladeira por pelo menos 4 horas antes de usar.
    TEXT
    items: [
      [ "Creme de Leite", 100, "g" ],
      [ "Creme de Chantilly", 150, "ml" ]
    ],
    faltam: [ "Chocolate branco — 500 g", "Canela em pó — 2 g", "Noz-moscada em pó — 1 g", "Cravo em pó — 1 g" ],
    trocas: [ CREME_FRESCO_OU_CHANTILLY ],
    obs: [ VALIDADE_CREME ],
    fonte: "3ª apostila fotografada (\"Creme de Especiarias\") — IMG_2192"
  },
  {
    name: "Creme de Coco Queimado",
    category: "Recheio",
    yield_quantity: 850, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. No micro-ondas, derreta o chocolate branco de 30 em 30 segundos;
      2. Acrescente o creme de leite e misture com a ajuda de um mixer;
      3. Incorpore o coco queimado;
      4. Na batedeira, bata o creme de leite fresco até virar chantilly;
      5. Com a ajuda de uma espátula de silicone, incorpore cuidadosamente o chantilly batido na ganache, com movimentos circulares e envolventes de cima para baixo;
      6. Reserve na geladeira por pelo menos 4 horas antes de usar.
    TEXT
    items: [
      [ "Creme de Leite", 100, "g" ],
      [ "Creme de Chantilly", 150, "ml" ]
    ],
    faltam: [ "Chocolate branco — 500 g",
              "Coco queimado — 100 g (o \"Coco Ralado\" do cadastro não é o mesmo produto)" ],
    trocas: [ CREME_FRESCO_OU_CHANTILLY ],
    obs: [ VALIDADE_CREME ],
    fonte: "3ª apostila fotografada (\"Creme de Coco Queimado\") — IMG_2193"
  },
  {
    name: "Creme 3 Leites com Coco",
    category: "Recheio",
    yield_quantity: 1000, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. Em um recipiente, misture o leite condensado, o creme de leite, o leite em pó e o coco ralado até formar um creme homogêneo;
      2. Em outro recipiente, dissolva a gelatina na água morna e mexa bem até que esteja completamente dissolvida;
      3. Adicione a gelatina dissolvida ao creme de três leites e misture bem;
      4. Despeje o creme em outro recipiente e leve à geladeira até ficar firme;
      5. Para quebrar um pouco a firmeza da gelatina, bata novamente antes de usar como recheio.
    TEXT
    items: [
      [ "Leite Condensado", 395, "g" ],
      [ "Creme de Leite", 300, "g" ],
      [ "Leite em Pó Integral", 100, "g" ],
      [ "Coco Ralado", 80, "g" ]
    ],
    faltam: [ "Gelatina em pó sem sabor — 1 sachê (12 g)" ],
    fora: [ "Água morna — 240 g" ],
    obs: [ VALIDADE_CREME ],
    fonte: "3ª apostila fotografada (\"Creme 3 Leites com Coco\") — IMG_2194"
  },
  {
    name: "Recheio de Damasco",
    category: "Recheio",
    yield_quantity: 400, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. Em um recipiente, coloque o damasco e o açúcar;
      2. Adicione a água morna e deixe hidratar por pelo menos 2 horas;
      3. Coloque o damasco no processador com um pouco da água usada para hidratá-lo e bata até chegar na textura desejada;
      4. Use este creme gelado.
    TEXT
    items: [ [ "Açúcar Refinado", 50, "g" ] ],
    faltam: [ "Damasco turco — 200 g" ],
    fora: [ "Água — 150 g" ],
    obs: [ "Validade (apostila): 15 dias na geladeira, 90 dias no congelador, 1 dia em temperatura ambiente." ],
    fonte: "3ª apostila fotografada (\"Recheio de Damasco\") — IMG_2195"
  },
  {
    name: "Recheio de Ameixa",
    category: "Recheio",
    yield_quantity: 400, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. Em um recipiente, coloque as ameixas e o açúcar;
      2. Adicione a água morna e deixe hidratar por pelo menos 2 horas;
      3. Coloque as ameixas no processador com um pouco da água usada para hidratá-las e bata até chegar na textura desejada;
      4. Use este creme gelado.
    TEXT
    items: [
      [ "Ameixa Seca", 200, "g" ],
      [ "Açúcar Refinado", 50, "g" ]
    ],
    fora: [ "Água — 150 g" ],
    obs: [ "A fonte pede ameixa SEM semente; a \"Ameixa Seca\" do cadastro foi comprada com caroço " \
           "e tem 18% de perda registrada, que cobre o descaroçamento.",
           VALIDADE_FRUTA ],
    fonte: "3ª apostila fotografada (\"Recheio de Ameixa\") — IMG_2196"
  },
  {
    name: "Pannacotta de Coco",
    category: "Recheio",
    yield_quantity: 400, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. Coloque a gelatina em "chuvinha" por cima da água para hidratar. Reserve;
      2. Numa tigela, coloque o leite integral e o leite de coco e leve ao micro-ondas apenas para aquecer;
      3. Leve o chocolate ao micro-ondas de 30 em 30 segundos para derreter;
      4. Com a ajuda do mixer, misture os leites com o chocolate;
      5. Leve a gelatina hidratada ao micro-ondas de 3 em 3 segundos para derreter. Cuidado: se passar dos 60 °C, perde o poder de gelatinização;
      6. Misture a gelatina com o resto do preparo e leve à geladeira por pelo menos 4 horas para gelatinizar bem;
      7. Antes de usar, passe novamente no mixer para deixar mais maleável.
    TEXT
    items: [
      [ "Creme de Leite", 160, "g" ],
      [ "Leite Integral", 30, "ml" ]
    ],
    faltam: [ "Chocolate branco — 120 g", "Gelatina em pó — 3 g", "Leite de coco — 100 g" ],
    fora: [ "Água — 15 g" ],
    conversoes: [ "30 g de leite integral lançados como 30 ml (densidade ≈ 1)" ],
    obs: [ VALIDADE_FRUTA ],
    fonte: "3ª apostila fotografada (\"Pannacotta de Coco\") — IMG_2197"
  },
  {
    name: "Pannacotta de Frutas Vermelhas",
    category: "Recheio",
    yield_quantity: 400, yield_unit: "g",
    instructions: <<~TEXT.strip,
      1. Coloque a gelatina em "chuvinha" por cima da água para hidratar. Reserve;
      2. Numa tigela, coloque o leite integral e leve ao micro-ondas apenas para aquecer;
      3. Leve o chocolate ao micro-ondas de 30 em 30 segundos para derreter;
      4. Com a ajuda do mixer, misture o leite com o chocolate;
      5. Leve a gelatina hidratada ao micro-ondas de 3 em 3 segundos para derreter. Cuidado: se passar dos 60 °C, perde o poder de gelatinização;
      6. Misture a gelatina e a pasta de frutas vermelhas com o resto do preparo e leve à geladeira por pelo menos 4 horas para gelatinizar bem;
      7. Antes de usar, passe novamente no mixer para deixar mais maleável.
    TEXT
    items: [
      [ "Creme de Leite", 160, "g" ],
      [ "Leite Integral", 130, "ml" ]
    ],
    faltam: [ "Chocolate branco — 120 g", "Gelatina em pó — 3 g", "Pasta de frutas vermelhas — 30 g" ],
    fora: [ "Água — 15 g" ],
    conversoes: [ "130 g de leite integral lançados como 130 ml (densidade ≈ 1)" ],
    obs: [ VALIDADE_FRUTA ],
    fonte: "3ª apostila fotografada (\"Pannacotta de Frutas Vermelhas\") — IMG_2198"
  },

  # ===========================================================================
  # 1ª apostila — páginas de montagem. Vêm por último porque usam as receitas
  # acima (e o Pão de Ló Branco / Recheio de Ameixa com Coco de costing_data.rb).
  # ===========================================================================
  NovaApostila.fatia("Alpino", pagina: 23, img: "IMG_2111",
        massa: "Pão de Ló de Chocolate", recheios: [ "Recheio de Alpino" ], cobertura_receita: "Recheio de Brigadeiro Gourmet",
        cobertura: "Recheio de Brigadeiro Gourmet", decoracao: "bombons Alpino"),
  NovaApostila.fatia("Ameixa com Coco", pagina: 25, img: "IMG_2112",
        massa: "Pão de Ló Branco", recheios: [ "Recheio de Ameixa com Coco" ], cobertura_receita: "Recheio de Coco",
        cobertura: "Recheio de Coco", decoracao: "coco ralado e ameixa"),
  NovaApostila.fatia("Amendoim", pagina: 27, img: "IMG_2114",
        massa: "Pão de Ló Branco", recheios: [ "Recheio de Amendoim" ],
        cobertura: "Recheio de Amendoim (o mesmo do recheio)", decoracao: "paçoca ou amendoim triturado"),
  NovaApostila.fatia("Brigadeiro Gourmet", pagina: 29, img: "IMG_2116",
        massa: "Pão de Ló de Chocolate", recheios: [ "Recheio de Brigadeiro Gourmet" ],
        cobertura: "Recheio de Brigadeiro Gourmet (o mesmo do recheio)",
        decoracao: "brigadeiro e chocolate granulado Split"),
  NovaApostila.fatia("Chocolate com Café", pagina: 31, img: "IMG_2118",
        massa: "Pão de Ló Black", recheios: [ "Recheio de Chocolate com Café" ], cobertura_receita: "Recheio de Brigadeiro Gourmet",
        cobertura: "Recheio de Brigadeiro Gourmet", decoracao: "brigadeiro de café e granulado Split"),
  NovaApostila.fatia("Churros", pagina: 33, img: "IMG_2120",
        massa: "Pão de Ló de Churros", recheios: [ "Recheio de Churros" ],
        cobertura: "doce de leite (quantidade não informada; fora dos itens)",
        decoracao: "canela, docinho de churros ou mini churros"),
  NovaApostila.fatia("Coco", pagina: 35, img: "IMG_2122",
        massa: "Pão de Ló Branco", recheios: [ "Recheio de Coco" ],
        cobertura: "Recheio de Coco (o mesmo do recheio)", decoracao: "coco ralado e docinho de coco"),
  NovaApostila.fatia("Limão", pagina: 37, img: "IMG_2124",
        massa: "Pão de Ló de Limão", recheios: [ "Recheio de Limão" ],
        cobertura: "chantilly ou Recheio de Limão (o mesmo do recheio)",
        decoracao: "raspas de limão e docinho de limão"),
  NovaApostila.fatia("Maracujá", pagina: 39, img: "IMG_2126",
        massa: "Pão de Ló de Ninho", recheios: [ "Recheio de Maracujá" ],
        cobertura: "chantilly ou Recheio de Maracujá (o mesmo do recheio)",
        decoracao: "polpa de maracujá, chocolate branco e docinho de maracujá"),
  NovaApostila.fatia("Morango", pagina: 41, img: "IMG_2128",
        massa: "Pão de Ló de Ninho", recheios: [ "Recheio de Morango" ], cobertura_receita: "Recheio de Ninho Trufado",
        cobertura: "chantilly ou Recheio de Ninho Trufado", decoracao: "morangos"),
  NovaApostila.fatia("Ninho Trufado", pagina: 43, img: "IMG_2130",
        massa: "Pão de Ló de Ninho", recheios: [ "Recheio de Ninho Trufado" ],
        cobertura: "chantilly ou Recheio de Ninho Trufado (o mesmo do recheio)",
        decoracao: "leite em pó, chocolate branco e docinho de Ninho"),
  NovaApostila.fatia("Nozes", pagina: 45, img: "IMG_2132",
        massa: "Pão de Ló Branco", recheios: [ "Recheio de Nozes" ],
        cobertura: "doce de leite ou Recheio de Nozes (o mesmo do recheio)", decoracao: "nozes"),
  NovaApostila.fatia("Nutella com Ninho", pagina: 48, img: "IMG_2135",
        massa: "Pão de Ló Black", recheios: [ "Recheio de Nutella Cremosa", "Recheio de Ninho" ],
        cobertura: "Recheio de Nutella Cremosa e Recheio de Ninho (os mesmos do recheio)",
        decoracao: "brigadeiro de Nutella e docinho de Ninho"),
  NovaApostila.fatia("Oreo", pagina: 50, img: "IMG_2137",
        massa: "Pão de Ló Black", recheios: [ "Recheio de Oreo" ],
        cobertura: "chantilly ou Recheio de Oreo (o mesmo do recheio)", decoracao: "biscoitos Oreo"),
  NovaApostila.fatia("Ovomaltine", pagina: 52, img: "IMG_2139",
        massa: "Pão de Ló de Chocolate", recheios: [ "Recheio de Ovomaltine" ], cobertura_receita: "Recheio de Brigadeiro Gourmet",
        cobertura: "Recheio de Brigadeiro Gourmet ou Recheio de Ovomaltine",
        decoracao: "Ovomaltine e brigadeiro de Ovomaltine")
].freeze

puts "Seeding recipes from the new apostilas..."

RECIPE_ATTRIBUTES = %i[yield_quantity yield_unit prep_time_minutes instructions].freeze

NOVA_APOSTILA_RECIPES.each do |attrs|
  components = attrs[:items].map do |entry|
    kind, name, quantity, unit = entry.first == :recipe ? entry : [ :ingredient, *entry ]
    component = kind == :recipe ? Recipe.find_by!(name: name) : Ingredient.find_by!(name: name)
    [ component, quantity, unit ]
  end

  sem_compra = components.filter_map do |component, *|
    component.name if component.is_a?(Ingredient) && !component.purchases.exists?
  end
  sub_incompletas = components.filter_map do |component, *|
    component.name if component.is_a?(Recipe) && !component.complete?
  end
  incomplete = attrs[:faltam].present? || attrs[:pendencias].present? ||
               sem_compra.any? || sub_incompletas.any?

  recipe = Recipe.find_or_create_by!(name: attrs[:name]) do |record|
    record.assign_attributes(attrs.slice(*RECIPE_ATTRIBUTES))
    record.category = attrs[:category] && RecipeCategory.find_by!(name: attrs[:category])
    record.status = incomplete ? "incomplete" : "complete"
    record.notes = NovaApostila.notes(attrs, incomplete: incomplete, sem_compra: sem_compra,
                                             sub_incompletas: sub_incompletas)
  end

  components.each_with_index do |(component, quantity, unit), position|
    next if recipe.items.exists?(component: component)

    recipe.items.create!(component: component, quantity: quantity, unit: unit, position: position)
  end
  puts "  ✓ #{attrs[:name]} (#{recipe.status})"
end
