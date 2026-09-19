# Auditoria SOLID — 19/09/2026

Auditoria de design de objetos conduzida pelo agente `solid-ruby-rails-expert`
(`.claude/agents/solid-ruby-rails-expert.md`).

**Ambiente:** Rails 8.1.3 / Ruby 3.4.7, RSpec, estilo Omakase.
**Arquivos auditados:** `app/services/costing/explosion.rb`, `app/models/recipe.rb`.
**Nada foi modificado** — as duas auditorias foram somente leitura.

Comando de verificação (a suíte roda dentro do container, o Postgres não responde do host):

```bash
docker exec -e RAILS_ENV=test \
  -e DATABASE_URL="postgres://postgres:postgres@postgres:5432/rosescake_test" \
  rosescake_app bundle exec rspec
```

---

## Resumo

| # | Achado | Arquivo | Risco | Status |
|---|---|---|---|---|
| 1 | Extrair concern `RecipeGraph` | `app/models/recipe.rb` | Baixo | Pendente |
| 2 | Extrair concern `AttachableImage` | `recipe.rb` + `site_setting.rb` | Baixo-médio | Pendente |
| — | `Costing::Explosion` | `app/services/costing/explosion.rb` | — | Nenhuma ação |

---

## 1. [SRP] `Recipe` acumula quatro eixos de mudança independentes

**Onde:** `app/models/recipe.rb:1-161`

**Sintoma:** quatro responsabilidades sem relação entre si dividem o mesmo arquivo:

1. Validação de upload de imagem — `ALLOWED_IMAGE_TYPES`, `MAX_IMAGE_SIZE`, `acceptable_image`
2. Travessia de grafo BFS — `descendant_recipe_ids`, `ancestor_recipe_ids`, `affected_product_ids`
3. Configuração de busca — os dois `ransacker`, `ransackable_attributes`, `ransackable_associations`
4. Custo — `ingredient_lines`, `total_cost`, `cost_per_yield`

**Custo real (verificado por `grep`):** os três métodos de grafo são consumidos
exclusivamente **de fora** da classe — `app/jobs/recipe_status_cascade_job.rb`,
`app/controllers/admin/recipes_controller.rb`,
`app/controllers/admin/recipe_status_changes_controller.rb` e `app/models/recipe_item.rb`
(validação de ciclo). Nenhum outro método de `Recipe` os chama internamente.

Consequência prática: trocar o BFS por uma CTE recursiva, ou resolver o N+1 da query,
obriga a reler 161 linhas que incluem validação de imagem e ransackers — nada disso tem
relação com a mudança. O inverso também vale: mexer na regra de imagem passa pelo BFS.

**Refatoração proposta:** extrair `app/models/concerns/recipe_graph.rb` com os três
métodos, espelhando a estrutura de `app/models/concerns/costing_status.rb`
(`extend ActiveSupport::Concern`). Sem scope ou constante compartilhada — só os métodos de
instância, já que hoje não existe um segundo model que precise de travessia de grafo.

API pública inalterada: `recipe.descendant_recipe_ids` continua funcionando via `include`.

**Risco:** baixo — puro `include`, nenhuma assinatura muda. Já existe cobertura em
`spec/models/recipe_spec.rb:85-186` (BFS vazio, multi-nível, terminação contra ciclo).

**Verificação:**

```bash
docker exec -e RAILS_ENV=test \
  -e DATABASE_URL="postgres://postgres:postgres@postgres:5432/rosescake_test" \
  rosescake_app bundle exec rspec \
  spec/models/recipe_spec.rb \
  spec/models/recipe_item_spec.rb \
  spec/jobs/recipe_status_cascade_job_spec.rb
```

Mais qualquer request spec de `admin/recipes` e `admin/recipe_status_changes` que exercite
`affected_product_ids`.

---

## 2. [SRP/DRY] Regra de imagem duplicada entre `Recipe` e `SiteSetting`

**Onde:** `app/models/recipe.rb:10-13,150-160` vs `app/models/site_setting.rb:4-5,21-31`

**Sintoma:** `ALLOWED_IMAGE_TYPES`, `MAX_IMAGE_SIZE` e a validação (tipo + tamanho, mesmas
mensagens em português) estão copiados literalmente nos dois models. O comentário em
`recipe.rb:10-11` já admite a duplicação: *"Mesmas regras do banner em SiteSetting, para
que os dois uploads do admin recusem as mesmas coisas."*

**Custo real:** "tamanho máximo" e "tipos aceitos" são decisões de produto, não detalhes
técnicos — mudam. Hoje, mudar qualquer uma exige editar dois arquivos e duas mensagens de
erro em sincronia, e **nenhum teste garante que os dois lados concordem**. É duplicação de
regra de negócio, não de estrutura incidental: dois usos reais hoje, não uma abstração
especulativa.

**Refatoração proposta:** concern `app/models/concerns/attachable_image.rb` parametrizada
pelo nome do anexo:

```ruby
attachable_image :image        # em Recipe
attachable_image :hero_banner  # em SiteSetting
```

Constantes e validação migram para a concern. Mensagens de `errors.add` preservadas
literalmente — elas são texto visível no admin.

**Risco:** baixo-médio — mexe em validação ativa nos dois models.

**Antes de aplicar:** verificar se `spec/models/site_setting_spec.rb` cobre o caso tão bem
quanto `spec/models/recipe_spec.rb` (tipo inválido, tamanho excedido, anexo ausente). Se
não cobrir, escrever a spec primeiro e vê-la passar contra o código atual.

**Verificação:**

```bash
docker exec -e RAILS_ENV=test \
  -e DATABASE_URL="postgres://postgres:postgres@postgres:5432/rosescake_test" \
  rosescake_app bundle exec rspec \
  spec/models/recipe_spec.rb spec/models/site_setting_spec.rb
```

---

## `Costing::Explosion` — nenhuma ação recomendada

Auditoria completa do arquivo não encontrou nada que peça refatoração.

**O `case component; when Ingredient; when Recipe`** (`explosion.rb:71-77`) é o candidato
óbvio a OCP e **deve ficar como está**. O comentário no topo da classe explica por quê: é
*"the single walker over the composition graph [...] so the cost and the shopping list can
never drift apart"*.

Distribuir o despacho para `Ingredient#explode` / `Recipe#explode` pulverizaria em dois
models a lógica centralizada de propósito, e cada model passaria a carregar vocabulário
hoje exclusivo do walker: `IngredientLine`, `measured_cooked`, `stack`/`path` de recursão.
São dois ramos e um `else []` de guarda, sem sinal de crescimento.

**Condição para reavaliar:** um terceiro tipo de componente entrar no grafo (um "kit", um
insumo comprado pronto). Aí o `case` cresceria a cada tipo novo e a inversão se pagaria.

**Interação com o achado nº 1:** se algum dia esse despacho for distribuído, isso
adicionaria responsabilidade de composição a `Recipe` — e reabriria o problema de SRP
descrito acima. Os dois achados precisam ser considerados juntos.

Outros eixos:

- **SRP** — a classe *parece* fazer muita coisa (conversão de unidade, fator de cocção,
  desperdício, multiplicador por pessoa, detecção de ciclo, precificação), mas tudo é
  faceta de um eixo só: *transformar uma composição na lista plana de ingredientes que ela
  consome, com custo e proveniência*. Nenhum método privado tem motivo de mudança
  independente dos outros.
- **DIP** — `PriceBook` injetado por parâmetro com default em `for_recipe`, `for_product`,
  `for_order` e `initialize`. É o padrão de referência do projeto: permite ao
  `Admin::RecipesController#index` compartilhar **uma** instância para a página inteira,
  já que o cache de preço unitário é por instância.
- **LSP** — `Ingredient` e `Recipe` honram o contrato que o walker espera, sem
  `NotImplementedError` nem comportamento surpresa. Isso é pré-condição para o `case`
  continuar sendo a escolha certa.

---

## Deixar como está

O que parece violação e não é, com o motivo.

### Em `recipe.rb`

- **`USABLE_STATUSES` + `#usable?`** — regra de negócio de uma linha, documentada com o
  porquê ("incompleta não pode ENTRAR numa nova composição"). Não há lugar melhor.
- **`descendant_recipe_ids` / `ancestor_recipe_ids` separados** — unificar num
  `traverse(direction:)` trocaria dois métodos claros e testados individualmente por uma
  abstração com parâmetro de controle, sem eliminar duplicação real: as queries são
  espelhos semânticos (`recipe_id` ↔ `component_id`), não código idêntico.
- **`ingredient_lines`, `total_cost`, `cost_per_yield` no model** — são a fachada pública
  de custo, todas já recebem `price_book` injetado com default, seguindo o padrão DIP do
  projeto (replicado em `Product#estimated_cost`). Extrair quebraria a simetria com
  `Product` sem ganho.
- **Os dois `ransacker` + allowlist** — Ransack 4 exige que vivam no model pesquisável;
  não há outro lugar sem inventar indireção. O comentário em `recipe.rb:69-71` documenta a
  decisão consciente de excluir `notes`/`instructions` da busca — preservar.
- **`#used_in` (`parent_recipes.to_a`)** — dá nome de domínio ("onde esta receita é usada")
  a uma query que, sem o método, ficaria espalhada pelas views com `.to_a` repetido.

### Em `explosion.rb`

- **O `case` sobre tipo** — ver seção acima.
- **`PriceBook` injetado com default** — já é o padrão DIP correto. Nada a inverter.
- **`product_multiplier` privado** — regra pequena (fixed vs. per_person), usada uma vez,
  com comentário ao lado. Virar objeto próprio não facilita mudança nenhuma.
- **`ingredient_line` / `recipe_lines` privados** — são os dois ramos do mesmo `case`,
  cada um com a aritmética do seu tipo. Separar só adicionaria indireção.
- **`IngredientLine` como `Data.define` aninhado** — value object pequeno, usado só por
  `Explosion`. Sem segundo consumidor, não há motivo para promovê-lo a arquivo próprio.

---

## Protocolo ao aplicar

1. Spec cobrindo o comportamento **antes** de mexer; se não houver, escrever e ver passar
   contra o código atual.
2. Um princípio por vez, um commit lógico por vez.
3. Rodar a suíte dentro do container, antes e depois.
4. Preservar os comentários explicativos — este repo os usa para registrar decisões.
5. Não tocar na aritmética BigDecimal nem nos `round(..., ROUNDING)`: o contrato de
   arredondamento é resultado observável, não detalhe de implementação.
6. `bin/rubocop` no fim.

**Ordem sugerida:** achado nº 1 (`RecipeGraph`) primeiro — risco menor e spec já existe.
