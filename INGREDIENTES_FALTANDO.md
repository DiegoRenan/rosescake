# Ingredientes faltando por receita

Levantamento gerado em 19/09/2026 a partir do banco de desenvolvimento e
atualizado em 25/09/2026, depois do lançamento da NFC-e 7237 (N. BEVILACQUA
JUNIOR LTDA, 25/09/2026).

Das 13 receitas, **5 estão completas** e **8 seguem `incompleta`**, com o
custo subestimado.

## O que a NFC-e 7237 resolveu

Ingredientes cadastrados, com compra lançada:

| Ingrediente | Compra | Entrou nas receitas |
|---|---|---|
| Óleo de Soja | 900 ml — R$ 6,95 | 4, 7, 9, 12 |
| Essência de Baunilha | 30 ml — R$ 6,29 | 1, 3, 6 |
| Açúcar Refinado | 1 kg — R$ 5,79 | 1, 4, 5, 6, 11 (no lugar do cristal) |
| Paçoca | 300 g — R$ 10,29 | 3 |
| Emulsificante (Sorvetina) | 200 g — R$ 13,89 | 1 |
| Bicarbonato de Sódio | 28 g — R$ 1,99 | 7 |
| Fubá | 500 g — R$ 1,99 | — (a quantidade da receita 4 está cortada na foto) |
| Chocolate em Pó 50% | 200 g — R$ 13,49 | — (só nas versões mescladas de 10 e 11) |

Compras novas de ingredientes que já existiam: Leite Condensado (395 g,
R$ 5,47) e Margarina com Sal (250 g, R$ 4,99).

Os outros itens da nota (requeijão, uva, torrada, sabonete, biscoito,
maionese, atum e papel toalha) não foram cadastrados, porque nenhuma receita
usa.

---

## Situação por receita

| # | Receita | Status | Custo | O que ainda falta |
|---|---|---|---|---|
| 1 | Pão de Ló Branco | ✅ completa | R$ 7,00 | — (água não é item de estoque) |
| 2 | Recheio de Ameixa com Coco | incompleta | R$ 24,62 | compra de **Coco Ralado** e **Amido de Milho** |
| 3 | Bolo Caseiro de Baunilha com Amendoim | ✅ completa | R$ 25,37 | — |
| 4 | Bolo Caseiro de Fubá ⚠️ | incompleta | R$ 8,65 | quantidade do **fubá** e do **fermento** (cortadas na foto) |
| 5 | Bolo 2 Amores — Massa de Chocolate | incompleta | R$ 8,50 | **Chocolate em pó 70%** — 50 g |
| 6 | Bolo 2 Amores — Massa Branca | ✅ completa | R$ 11,65 | — |
| 7 | Massa Base para Bolo de Prestígio | incompleta | R$ 7,04 | **Cacau em pó** — ~28 g |
| 8 | Recheio de Prestígio | incompleta | R$ 18,39 | compra de **Coco Ralado**; **cacau em pó** e **chocolate meio amargo** (calda e cobertura) |
| 9 | Massa Básica para 5 Bolos de 19 cm | ✅ completa | R$ 26,87 | — |
| 10 | Massa Base que Rende 4 Bolos de 16 cm | incompleta | R$ 19,44 | **Chocolate granulado** (versão mesclada) |
| 11 | Massa Base de Bolo Caseiro Artesanal | incompleta | R$ 6,12 | nada na versão simples; a versão mesclada usa o chocolate 50% já cadastrado |
| 12 | Massa Básica para 1 Bolo | ✅ completa | R$ 5,25 | — |
| 13 | Massa Base Caseira (4 ovos) ⚠️ | incompleta | R$ 7,08 | escolher **óleo ou margarina**; quantidades de farinha, fermento e baunilha (cortadas na foto) |

⚠️ = a foto da apostila corta a lista de ingredientes.

As receitas 10 e 11 continuam marcadas como incompletas por causa das versões
mescladas. A versão simples de cada uma já está completa.

## Ainda a cadastrar

| Ingrediente | Receitas |
|---|---|
| **Cacau em pó** | 7, 8 |
| **Chocolate em pó 70%** | 5 |
| **Chocolate meio amargo** | 8 |
| **Chocolate granulado** | 10 |

## Compras a lançar

| Ingrediente | Receitas |
|---|---|
| **Coco Ralado** | 2, 8 |
| **Amido de Milho** | 2 |

## Estimativas usadas

- Receita 1: "1/2 colher" de baunilha foi lida como colher de sopa (≈ 7,5 ml),
  e 1/2 colher de sopa de emulsificante como ≈ 7 g.
- 1 colher (sopa) de baunilha ≈ 15 ml; 1/2 xícara de óleo = 120 ml;
  1 colher (café) de bicarbonato ≈ 3 g.

## Substituições em uso

- **Açúcar Cristal** onde a fonte pede só "açúcar": receitas 3, 7, 9, 10, 12, 13.
- **Margarina com Sal** no lugar de "margarina gelada" ou "margarina ou
  manteiga": receitas 3, 5, 6, 10, 11.
- **Paçoca** no lugar de "amendoim triturado ou paçoca": receita 3.

---

# Apostilas novas (25/09/2026)

As 104 fotos de `~/Pictures/Receitas/Nova Receitas` são três apostilas. Delas
saíram **97 receitas novas**, em `db/seeds/nova_apostila_recipes.rb`:

- 1ª apostila: 7 pães de ló, 2 caldas, 15 recheios e 15 Fatias (categoria "Montagem")
- 2ª apostila: 22 recheios
- 3ª apostila: 36 ganaches e cremes, com rendimento em gramas

O Pão de Ló Branco e o Recheio de Ameixa com Coco já estavam cadastrados. A
página "Ganache de Chocolate Meio Amargo" (IMG_2153) repete a "Recheio de Ganache
de Chocolate" (IMG_2142) e foi cadastrada uma vez só. Nenhum ingrediente novo foi
criado: o que falta está no `notes` de cada receita e na tabela abaixo.

**8 completas:** Pão de Ló de Chocolate, Pão de Ló de Ninho, Calda Básica Neutra,
Calda de Leite Condensado, Nhá Benta de Leite Ninho, Nhá Benta de Chocolate,
Mousse de Doce de Leite e Recheio de Ameixa.

**89 incompletas.** Todas as 15 Fatias estão entre elas, porque a apostila diz
quais receitas compõem cada fatia, mas não quanto de cada uma.

Critérios usados:

- Manteiga não foi trocada por margarina.
- "Creme de leite fresco" não foi trocado pelo creme de leite de caixinha. Quando a fonte aceita
  "fresco ou chantilly", foi usado o Creme de Chantilly.

## Ingredientes a cadastrar (por número de receitas que desbloqueiam)

| Ingrediente | Receitas |
|---|---|
| **Creme de leite fresco** | 18 (quase toda a 2ª apostila) |
| **Chocolate branco** | 15 |
| **Manteiga sem sal** (e "manteiga") | 16 |
| **Chocolate meio amargo** | 11 |
| **Açúcar de confeiteiro** | 12 |
| **Cream cheese** | 9 |
| **Morango** | 8 (mais "frutas vermelhas" em 1) |
| **Nutella / creme de avelã** | 8 |
| **Chocolate ao leite** | 5 (mais o "blend" do Creme Alpino) |
| **Pasta de pistache / pistache** | 7 |
| **Limão** (suco, casca, siciliano) | 5 |
| **Ovomaltine** (pó e Rocks) | 4 |
| **Canela em pó** | 3 |
| Nozes, suco de maracujá, pasta de avelã, amêndoas, gelatina sem sabor | 2–3 cada |
| Cacau Black, corante vermelho, cenoura, Alpino (barra e pó), café, café solúvel, chocolate em barra, amendoim, pasta de amendoim, suco em pó de morango, Oreo, menta, ricota, iogurte grego, mascarpone, biscoito, geleia/pasta de frutas vermelhas, Kinder Bueno, Ferrero Rocher, Raffaello, pasta de amêndoas, avelã, pêssego, manga, goiabada, nata, noz-moscada, cravo, coco queimado, damasco, leite de coco | 1 cada |

Além disso, **Coco Ralado** e **Amido de Milho** (já cadastrados, sem compra)
seguram mais 8 receitas novas.

## Falta um único ingrediente

Com a compra certa, estas passam a completas:

| Receita | Falta |
|---|---|
| Pão de Ló Black | cacau em pó Black |
| Pão de Ló de Cenoura | cenoura |
| Pão de Ló Red Velvet | corante vermelho (e definir a quantidade) |
| Recheio de Brigadeiro Gourmet | chocolate meio amargo |
| Ganache Meio Amargo | chocolate meio amargo |
| Ganache ao Leite | chocolate ao leite |
| Ganache Branca | chocolate branco |
| Recheio de Ninho Trufado | chocolate branco |
| Creme Alpino | chocolate blend |
| Recheio de Churros | canela |
| Recheio de Ninho | manteiga sem sal |
| Recheio de Nozes | nozes (e compra de amido) |
| Recheio de Nutella Cremosa | Nutella |
| Recheio de Oreo | Oreo |
| Recheio de Damasco | damasco |

## Estimativas usadas

A tabela de medidas da própria apostila (p. 8–9) é a base:

| Medida | Equivalência |
|---|---|
| xícara | 240 ml |
| c. sopa | 15 ml |
| c. chá | 5 ml |
| açúcar | xícara = 180 g; c. sopa = 12 g |
| chocolate em pó | c. sopa = 6 g |
| farinha | c. sopa = 7,5 g |

Estimativas próprias:

| Item | Valor usado |
|---|---|
| lata de creme de leite | 300 g |
| lata de doce de leite | 395 g |
| gema | 1 ovo |
| leite Ninho | c. sopa ≈ 6 g |
| "1/2 colher" de fermento nos pães de ló | 5 g |

## Nomes alterados por colisão

| Nome na apostila | Nome cadastrado |
|---|---|
| Recheio de Morango (2ª) | Recheio de Morango Fresco |
| Recheio de Chocolate com Café (2ª) | Recheio de Chocolate Meio Amargo com Café |
| Recheio de Nutella Cremoso (2ª) | Recheio de Nutella Batido |
| Ganache de Nutella (3ª) | Ganache de Nutella com Chocolate ao Leite |
