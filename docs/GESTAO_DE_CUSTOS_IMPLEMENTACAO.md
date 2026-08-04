# Gestão de Custos — o que foi implementado

Documento de continuidade da fase 1 de `GESTAO_DE_CUSTOS.md`.
Commit: `d5a9902` — *Add cost management to the admin panel* (118 arquivos, +6012 linhas).

---

## Estado atual

A cadeia completa **Ingredientes → Compras → Receitas → Produtos → Encomenda → Custos indiretos → Margem → Preço sugerido** está funcionando no painel administrativo, com lista de compras e congelamento do custo histórico.

**Suíte:** 333 exemplos, 0 falhas (eram 117 antes). Rubocop, Brakeman, bundler-audit e importmap audit limpos.

### Escopo entregue

| Entregue | Adiado (fase 2) |
|---|---|
| Cadastro de ingredientes com perda e fator de cocção | Estoque (entradas/saídas/inventário) |
| Compras com preço unitário derivado automaticamente | Versionamento de receitas |
| Conversão de unidades (kg/g, l/ml, discretas) | Produtos configuráveis com opcionais |
| Receitas, inclusive **receitas compostas** | Dashboard de indicadores |
| Composição de produtos (por pessoa / por unidade vendida) | |
| Custos indiretos em 4 tipos | |
| Itens estruturados na encomenda | |
| Cálculo de custo + preço sugerido (margem ou markup) | |
| Lista de compras com perda embutida | |
| Snapshot do custo (pedidos antigos não mudam) | |

---

## Como usar (fluxo do proprietário)

1. **Custos → Ingredientes** — cadastre com unidade base, `perda %` e `fator de cocção`.
2. **Custos → Compras** — informe exatamente como comprou (12 kg por R$ 720). O sistema deriva **R$ 60,00/kg**.
3. **Custos → Receitas** — crie a receita com rendimento (ex.: rende 10 porções) e, na tela de composição, adicione ingredientes **ou outras receitas**.
4. **Produtos → [produto] → Composição** — ligue receitas/ingredientes ao produto escolhendo a base de cálculo:
   - **Por pessoa** — multiplica pela quantidade de pessoas da encomenda ("300 g de carne por pessoa").
   - **Por unidade vendida** — multiplica só pela quantidade do produto ("1 saco de carvão").
5. **Custos → Custos indiretos** — gás, transporte, embalagens, taxa de cartão.
6. **Configurações → Custos** — método de preço (última compra ou média das N últimas) e margem/markup padrão.
7. **Encomendas → [encomenda] → Calcular custos** — informe pessoas e margem. Sai custo de ingredientes, indiretos, custo total, **preço sugerido** e link para a **lista de compras**.

### Resultado verificado com os seeds

Buffet Básico, 50 pessoas, margem 40%, taxa de cartão 5%:

```
Ingredientes:      1144.60
Custos indiretos:   327.69
Custo total:       1472.29
Preço sugerido:    2453.82
Margem realizada:    40.00%   ← exata, com a taxa absorvida

LISTA DE COMPRAS
  Arroz       5.0 kg       R$ 32.00    ← 50 pessoas ÷ rendimento 10 = 5 receitas
  Picanha    17.6471 kg    R$ 1058.83  ← 15 kg + 15% de perda
  Vinagre     0.5 l        R$ 2.50
  Tomate      2.2222 kg    R$ 15.56    ← 2 kg + 10% de perda
  Cebola      1.1364 kg    R$ 5.11
  Sal         0.65 kg      R$ 2.60
  Carvão      1.0 pacote   R$ 28.00
```

Confere com os exemplos do documento original.

---

## Arquitetura

### Tabelas novas

| Tabela | Papel |
|---|---|
| `ingredients` | nome, categoria, `base_unit`, `waste_percentage`, `cooking_factor`, ativo |
| `purchases` | ingrediente, quantidade, unidade, valor pago, fornecedor, data |
| `recipes` | nome, categoria, `yield_quantity`/`yield_unit`, tempo, modo de preparo |
| `recipe_items` | **polimórfico**: componente é `Ingredient` **ou** `Recipe` + `measured_cooked` |
| `product_components` | igual, com `basis` (`fixed` \| `per_person`) |
| `indirect_costs` | nome, `kind`, valor |
| `order_items` | encomenda → produto (nullable) + snapshot de nome/preço/unidade |

Colunas adicionadas em `orders`: `people_count`, `pricing_mode`, `pricing_value`, `ingredient_cost`, `indirect_cost_total`, `total_cost`, `suggested_price`, `cost_breakdown` (jsonb), `cost_calculated_at`.
Em `site_settings`: `costing_method`, `costing_average_count`, `default_pricing_mode`, `default_pricing_value`.

### Motor de custo — `app/services/costing/`

```
Costing::PriceBook    cache de custo unitário por execução + coletor de avisos
Costing::Explosion    ÚNICO caminhador do grafo (.for_recipe/.for_product/.for_order)
Costing::OrderCost    agrega, aplica indiretos e margem, grava o snapshot
Costing::ShoppingList agrupa a MESMA explosão por ingrediente
```

`app/models/measurement_unit.rb` é um PORO (ao lado de `Cart`) com a tabela de conversão.

**Por que um único caminhador:** se a lista de compras percorresse o grafo separadamente do custo, as duas divergiriam com o tempo. `ShoppingList` consome exatamente as linhas que `OrderCost` somou.

---

## Cinco decisões que você precisa conhecer antes de mexer

### 1. `measured_cooked` é por linha, não por ingrediente

O `1 kg de arroz` de uma ficha técnica é peso **cru**. O `300 g de carne assada por pessoa` de um buffet é peso **pronto**. Sem essa flag, ou o arroz era dividido indevidamente pelo fator de cocção, ou o fator nunca poderia ser usado.

```
quantidade escrita
  → se measured_cooked: ÷ cooking_factor    (volta ao peso cru)
  → ÷ (1 - perda/100)                       (peso a comprar)
```

Ambos são no-op por padrão (`cooking_factor` 1.0, `waste` 0).

### 2. Perda entra na quantidade, não como percentual global

Desvio consciente da sequência do documento original, que lista "Desperdício" como etapa depois dos indiretos. Colocar a perda na quantidade é o que faz **custo e lista de compras concordarem** e permite perda por ingrediente (10% tomate, 15% carne), como o próprio documento exige.

### 3. Imposto e taxa de cartão incidem sobre o preço, não sobre o custo

Por isso `IndirectCost::KINDS` tem **dois** tipos percentuais. Aplicar taxa sobre o preço é circular com a margem, então o preço é resolvido em **forma fechada**:

```
margem:  preço = custo / (1 - margem - taxas)
markup:  preço = custo × markup / (1 - taxas)
```

Sem iteração ⇒ reexecuções idênticas bit a bit. **Margem é fração do preço de venda; markup é multiplicador do custo** — `custo × 1.4` daria 28,6% de margem, não 40%.

### 4. Todo número do `cost_breakdown` é gravado como String

jsonb guarda número JSON e `JSON.parse` devolve **Float**: `BigDecimal("720.10")` voltaria `720.1`. Há spec de regressão dedicado. **Se você adicionar campos ao breakdown, use `.to_s("F")` e releia com `BigDecimal`.**

### 5. Cada unidade discreta é sua própria dimensão

`compatible?("caixa", "unidade")` é `false`. Uma caixa de ovos não é um ovo, e não existe fator universal entre elas — a conversão precisa falhar em vez de devolver o mesmo número.

---

## Contrato numérico (não quebre isso)

```ruby
Costing::MONEY_SCALE    = 2   # colunas decimal(10,2)
Costing::QUANTITY_SCALE = 4   # quantidades da lista de compras
Costing::RATE_SCALE     = 10  # custos unitários, multiplicadores, nº de receitas
Costing::ROUNDING       = :half_up
```

- Tudo é `BigDecimal`. **Nenhum `Float`, nenhum `.to_f`.**
- Divisão não-exata é arredondada em exatamente dois pontos: `unit_cost` e `batches`.
- Custos de linha são arredondados a 2 casas e **os totais são a soma das linhas já arredondadas** — assim a tabela que o admin vê fecha com o total exibido.
- `purchases` sempre ordenado por `purchased_on DESC, id DESC` — nunca `.last`, nunca `created_at`.
- `batches` é **fracionário e nunca arredondado para cima**: 47 pessoas ÷ rendimento 10 = 4,7. Compra-se ingrediente, não fornada.

---

## Rotas novas

```
GET|POST|PATCH|DELETE  /admin/ingredients
GET|POST|PATCH|DELETE  /admin/purchases            (?ingredient_id= filtra)
GET|POST|PATCH|DELETE  /admin/recipes
GET                    /admin/recipes/:id           composição
POST|DELETE            /admin/recipes/:id/items
GET|POST|PATCH|DELETE  /admin/indirect_costs
GET                    /admin/products/:id          composição (?people_count= simula)
POST|DELETE            /admin/products/:id/components
POST|DELETE            /admin/orders/:id/items
POST                   /admin/orders/:id/cost_calculation
GET                    /admin/orders/:id/shopping_list
```

Todos herdam `Admin::BaseController`: `policy_scope` no `index`, `authorize` em todo o resto.
`CostCalculationsController` e `ShoppingListsController` autorizam a **`Order`** (não existe policy própria).

---

## Avisos que o sistema emite

O custo **nunca** é silenciosamente subestimado. Aparecem em `cost_breakdown["warnings"]` e num banner vermelho:

| Código | Significado |
|---|---|
| `missing_purchase` | Ingrediente sem nenhuma compra: entrou com custo zero |
| `product_removed` | Produto apagado do catálogo: linha não pôde ser custeada |
| `product_not_composed` | Produto sem composição cadastrada |
| `missing_people_count` | Há custo indireto por pessoa, mas nº de pessoas não informado |

Um componente `per_person` **sem** `people_count` levanta `Costing::MissingPeopleCountError` (não dá para inventar a quantidade). Os controllers capturam `Costing::RESCUABLE` e viram alerta, nunca 500.

---

## Próximos passos

### Curto prazo — dívidas conhecidas desta fase

1. **Filtrar o select de unidade pela dimensão do componente.**
   Hoje o formulário de composição oferece todas as unidades e a validação rejeita as incompatíveis com mensagem clara. Filtrar exige JavaScript, e o admin não usa Stimulus hoje. *Onde:* `app/views/admin/recipes/_add_item_form.html.erb` e `app/views/admin/products/show.html.erb`. Já existe `MeasurementUnit.options_compatible_with(code)` pronto para isso.

2. **N+1 na explosão de árvores profundas.**
   `Costing::Explosion` emite uma query por sub-receita distinta. O `PriceBook` cacheia os preços, então o impacto é pequeno nesta escala, mas um `includes` mais agressivo ou uma CTE recursiva resolveria se as receitas crescerem.

3. **Índices únicos case-sensitive.**
   `ingredients.name` e `recipes.name` são únicos no banco de forma sensível a maiúsculas, mas a validação é insensível. Uma corrida poderia inserir "Sal" e "sal". Um índice em `LOWER(name)` fecharia.

4. **`products.price` × `min_quantity`.**
   Inconsistência **pré-existente**, não introduzida aqui: `CartItem#subtotal` é por unidade, mas `Product#display_unit` mostra "por 50 unidades". Deliberadamente não mexido. `order_items.quantity` é exatamente a quantidade do carrinho, para que custo e receita usem o mesmo número.

5. **Clique no navegador.**
   Todas as telas novas são renderizadas por request specs, e o cálculo foi verificado ponta a ponta — mas ninguém abriu o app no navegador ainda. Vale um passe visual em `bin/dev`.

### Fase 2 — o que ficou de fora do documento original

**Estoque** (`docs/GESTAO_DE_CUSTOS.md`, seção *Estoque*)
Entradas, saídas, inventário e consumo automático ao gerar produção. A `ShoppingList` já produz a quantidade necessária; faltaria subtrair o que há em estoque para mostrar "necessário comprar: 8 kg". `ingredients.min_stock` foi deliberadamente **não** criada — é um `add_column` de 3 linhas quando chegar a hora.

**Versionamento de receitas** (seção *Versionamento das Receitas*)
Hoje o histórico é garantido pelo snapshot na encomenda: alterar uma receita não mexe em pedido já calculado. Versionar de verdade exigiria `recipe_versions` e um ponteiro na encomenda. O snapshot é o que tornou isso adiável — avalie se o custo/benefício compensa.

**Produtos configuráveis com opcionais** (seções *Produtos Configuráveis* e *ProdutosOpcionais*)
Cliente escolhe entre picanha/alcatra/contra-filé e o custo recalcula. Encaixa como um grupo de opções sobre `product_components`; o `Explosion` já aceita qualquer componente, então o trabalho é de modelagem e UI, não de motor.

**Dashboard** (seção *Dashboard*)
Custo médio, lucro por evento, ingrediente mais caro, receita mais lucrativa, ticket médio. Os dados já existem: `orders.total_cost`, `suggested_price`, `cost_breakdown` e `Order#realized_margin`.

---

## Rodando localmente

O ambiente de desenvolvimento **não tinha banco** para este projeto. As bases foram criadas no Postgres que já roda em container na porta **5433** (usuário/senha `postgres`):

```bash
export DATABASE_URL="postgres://postgres:postgres@localhost:5433/rosescake_development"
bin/rails db:prepare
bin/dev

# testes
RAILS_ENV=test DATABASE_URL="postgres://postgres:postgres@localhost:5433/rosescake_test" bundle exec rspec
```

O `docker-compose.yml` do projeto espera um container próprio (`rosescake_postgres`) também na 5433 — a porta já está ocupada por outro projeto. Se quiser usar o compose, mude a porta publicada.

Admin dos seeds: `admin@rosescake.com.br` / `rosescake123`.

### Correção no CI

`config/ci.rb` ganhou `db:test:prepare` no passo `Tests: Seeds`. Sem isso o seed deixava o banco de teste populado e a execução **seguinte** do rspec falhava contra os dados residuais — bug pré-existente que os seeds de custo agravaram bastante (os `IndirectCost` semeados vazavam para todo cálculo).

---

## Mapa de arquivos

```
app/models/measurement_unit.rb      conversão de unidades (PORO)
app/models/ingredient.rb            perda, fator de cocção, guarda de base_unit
app/models/purchase.rb              #unit_price
app/models/recipe.rb                #descendant_recipe_ids (BFS que não trava em ciclo)
app/models/recipe_item.rb           validação de unidade + guarda de ciclo
app/models/product_component.rb     basis fixed/per_person
app/models/indirect_cost.rb         KINDS
app/models/order_item.rb            snapshot de produto
app/models/order.rb                 .from_cart monta os itens, #legacy?, #realized_margin

app/services/costing.rb             constantes, erros, RESCUABLE
app/services/costing/price_book.rb
app/services/costing/explosion.rb
app/services/costing/order_cost.rb
app/services/costing/shopping_list.rb

app/helpers/costing_helper.rb       component_options, quantity_with_unit
app/helpers/application_helper.rb   #brl

app/views/admin/recipes/show.html.erb    tela de composição (modelo para as demais)
app/views/admin/orders/_cost_panel.html.erb
app/views/admin/orders/_cost_breakdown.html.erb

spec/services/costing/              o motor está coberto aqui — comece por order_cost_spec.rb
```

**Se for mexer no motor, leia primeiro** `spec/services/costing/order_cost_spec.rb`: ele documenta a aritmética de margem/markup/taxas com números conferíveis à mão, e tem os testes de determinismo e de corrupção de jsonb.
