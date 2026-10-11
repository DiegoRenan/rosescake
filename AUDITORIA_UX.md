# Auditoria UX — painel admin (03/10/2026)

Feita pelo agente `ux-rails-expert` (`.claude/agents/ux-rails-expert.md`), só leitura:
nenhuma edição no app, nenhuma mudança no banco. A suíte não foi rodada e o app não foi
aberto em viewport de celular — os achados de layout mobile vêm da leitura do CSS e
precisam ser confirmados a 375px.

**Escopo:** layout admin, `app/views/admin/**`, `app/controllers/admin/**`, Stimulus,
`costing_helper`.

**Contagem:** Fazer agora 7 · Planejar 6 · Talvez 4 · + 2 perguntas de regra de negócio.

**Achados de referência do prompt, conferidos:** menu mobile ausente — vale;
`redirect_to ... alert:` nos controllers de composição — vale;
`options_compatible_with` sem uso — vale; "Custo por `yield_unit`" cru — vale
(`recipes/show.html.erb:65`); "Inquéritos" — vale; `step: "0.0001"` — vale (vírgula
parcialmente mitigada, ver achado 11); status de custeio — vale e é pior que o previsto
(achado 3).

---

## Andamento (atualizado em 03/10/2026)

Os `arquivo:linha` dos achados abaixo são de quando a auditoria foi feita; os já
corrigidos mudaram o código em volta, então confira antes de usar como referência.

**Feito**

| Achado | O que foi feito | PR |
|---|---|---|
| 1. Menu no celular | Botão de menu no header abre os mesmos grupos do aside | #27 |
| 2. Tabelas cortadas | Cada tabela do admin num `overflow-x-auto` próprio (o card mantém `overflow-hidden` por causa do combobox) | #30 |
| 3. Status de custeio | Selo ao lado do título da receita e do produto; aviso acima de "Usar como preço de venda" quando o produto não está completo | #32 |
| 4. Unidade crua e "Inquéritos" | `MeasurementUnit.name_for` (singular/plural) no `quantity_with_unit` e nos pontos que mostravam o código; "Pedidos de orçamento" em todo o admin | #32 |
| 5. Compra de nota fiscal | "Salvar e lançar outra" com data e fornecedor preservados (#32); unidade filtrada pelo ingrediente (#31); ingrediente escolhido no combobox com busca (`_component_combobox` ganhou `attribute:`, com foco no botão ao abrir o form) | #31, #32, #43 |
| 8. Medida caseira sem conversão | Pergunta "Quanto pesa 1 colher de sopa de Farinha?" na própria receita; salva a exceção e o item juntos | #28 |
| 9. Erro de composição apaga o digitado | Itens de receita, componentes de produto, itens de encomenda e medidas caseiras re-renderizam com 422, valores preservados e erro junto do form | #29 |
| 10. Unidade sempre "kg" | `unit_select_controller.js` deixa só as unidades compatíveis com o item e marca a nativa (receita, produto, compra) | #31 |
| 6. Dashboard sem pendências | Card conta só pedidos de orçamento pendentes; ele e o aviso de encomendas pendentes linkam a lista filtrada (`?status=pending`, com "Ver todos"); atalhos "Nova compra" e "Nova receita" | #34 |
| 7. Contraste | `text-stone-400` → `text-stone-500` em texto informativo; ficam em 400 ícones, placeholders, "Remover" e o rótulo do menu (fundo escuro) | #34 |
| 12. Medidas caseiras no celular | Linhas em duas colunas abaixo de `sm` (rótulo em cima, quantidade e unidade lado a lado, "Salvar" largo); `p-4 sm:p-8` | #34 |
| 14. Destaque do menu | Acende por prefixo do path (`/admin/products/3/edit` acende Produtos); Dashboard só nele mesmo; Configurações também em `/admin/site_settings` e `/admin/measure_conversions` | #34 |
| 15. Contato do pedido de orçamento | `mailto:`, `tel:` e WhatsApp (`wa.me`, +55 quando falta) na lista e no detalhe (`ContactHelper`) | #34 |
| Medidas caseiras no plural | `KitchenMeasure.name_for`: "2 colheres de sopa", "1 xícara" | #34 |
| 16. Identidade de Configurações | H1 "Configurações" no padrão das telas admin (sem o container da loja), atalhos para Banner, Custos e Medidas caseiras, cada um numa seção com âncora; erros do formulário no topo | #35 |
| 17. Alvos de toque | Abaixo de `sm`, ações de tabela e de card (Composição, Editar, Remover, Compras) com `min-h-11` e mais espaço entre si; o toggle Ativo de Produtos vira pílula de 44px | #35 |
| 13. Custo da encomenda desatualizado | Coluna `orders.items_changed_at`, preenchida por `belongs_to :order, touch: :items_changed_at` ao adicionar, mudar ou remover item (`updated_at` não serve: mudar o status também o altera). Quando é posterior a `cost_calculated_at`, aviso âmbar "Itens alterados desde o último cálculo" no painel de custos, no detalhamento e na lista de compras, com link para recalcular | #36 |
| 11. Entrada numérica | Quantidades de item de receita, componente de produto, rendimento, compra e medidas caseiras aceitam "1/2", "1 1/2", "½", vírgula e ponto de milhar (`QuantityInput`, aplicado no setter pelo concern `FractionalQuantity`); campos de texto via `quantity_field`, que mostra o salvo como "0,5" e, se não der para ler, devolve o digitado com o erro. Teclado decimal (`inputmode="decimal"`, sem "/" no iOS) só na compra e nas medidas caseiras | #41 |

**Conferência no navegador (11/10/2026, 375px)**

Funcionam como previsto: menu mobile, combobox com busca, filtro de unidades (Leite Integral →
só l/ml e medidas caseiras, litro marcado), medidas caseiras empilhadas e ações de tabela com
44px. A passada achou quatro problemas, corrigidos no branch `admin-mobile-fixes`:

- **Página inteira rolando de lado:** a coluna `flex-1` do layout não tinha `min-w-0` e crescia
  até a largura da tabela mais larga (Compras ficava com 882px numa tela de 360), então o
  `overflow-x-auto` do #30 nunca rolava. Agora a tabela rola dentro do próprio card.
- **Telas de detalhe** (produto, receita, encomenda, pedido de orçamento): mesmo problema no
  `grid lg:grid-cols-3`; ganharam `grid-cols-1` abaixo de `lg`.
- **Nova compra:** "Cancelar" saía da tela; a linha de botões quebra.
- **Campos sem borda:** 61 campos em 13 telas usavam `border-stone-300` contando com o
  `@tailwindcss/forms`, que o Tailwind v4 do app não carrega; pareciam texto solto em qualquer
  largura. Ganharam `border bg-white px-3 py-2`, como o `_search_form`.

**Falta**

- Alvos de toque menores, fora do escopo do #35: "← Voltar" (17px), "Calcular" no painel de
  preço (20px) e pílulas de filtro (32px).

---

## Fazer agora

### 1. [Navegação] Painel admin sem menu no celular
**Para quem:** confeiteira, no celular
**Jornada:** quer lançar a compra da nota fiscal → abre o admin → cai no dashboard → o
header mobile só tem "Rosescake admin" e "Sair".
**Onde:** `app/views/layouts/admin.html.erb:22` (aside `hidden md:flex`), `:32-49`
(`nav_groups` preso no aside), `:70-74` (header mobile)
**Custo real:** a tarefa mais frequente (Compras) é impossível no aparelho em que ela
acontece. Só se chega por URL ou pelos cards do dashboard, que não linkam Compras,
Receitas, Ingredientes nem Configurações.
**Proposta:** botão de menu no header abrindo os mesmos `nav_groups` (Stimulus no padrão
do `cart_drawer_controller.js`); extrair `nav_groups` para um parcial usado pelo aside e
pelo drawer. Alvos ≥ 44px.
**Esforço:** baixo
**Verificação:** request spec do layout; abrir a 375px e chegar em Compras em 2 toques.

### 2. [Mobile] Tabelas cortadas no celular
**Para quem:** confeiteira, no celular
**Jornada:** abre Compras (7 colunas), Produtos (6), Encomendas, Custos indiretos → quer
tocar em "Editar"/"Remover", que ficam na última coluna.
**Onde:** `purchases/index.html.erb:18-20`, `products/index.html.erb:10-12`,
`orders/_items.html.erb:1`, `indirect_costs/index.html.erb:13`,
`recipes/show.html.erb:11-14`, `products/show.html.erb:11-14` — padrão
`overflow-hidden` + `table w-full`.
**Custo real:** a coluna de ação fica cortada/ilegível (confirmar a 375px, mas é o
resultado esperado pelo CSS).
**Proposta:** `overflow-hidden` → `overflow-x-auto` nesses wrappers. Uma classe por tela.
**Esforço:** baixo
**Verificação:** 375px, ação alcançável por rolagem lateral.

### 3. [Visibilidade] Status de custeio invisível onde se decide
**Para quem:** confeiteira, ao precificar
**Jornada:** abre a receita ou o produto para montar composição e preço → não vê se o
custo é confiável.
**Onde:** `status_badge` só aparece em `recipes/_recipe_card.html.erb:29`,
`products/index.html.erb:29` e `recipe_status_changes/new.html.erb:28`. Ausente em
`recipes/show.html.erb` e `products/show.html.erb` — onde está o botão "Usar como preço
de venda" (`:152`).
**Custo real:** aplica um preço sugerido sem ver que o produto está "em revisão" ou
"incompleto" porque uma receita mudou em segundo plano.
**Proposta:** `status_badge(@product)` / `status_badge(@recipe)` ao lado do `<h1>`; em
produto não completo, uma linha acima do preço sugerido ("Custo em revisão — confira
antes de usar").
**Esforço:** baixo
**Verificação:** request spec: show de produto `review` contém o rótulo.

### 4. [Linguagem] Código de unidade cru e "Inquéritos"
**Para quem:** confeiteira
**Jornada:** lê "Custo por porcao" (sem til), "2 pacote", "5 unidade"; hesita.
**Onde:** `recipes/show.html.erb:65` (`yield_unit` cru); `costing_helper.rb`
`quantity_with_unit` só traduz medida caseira, o resto cai no código; também
`purchases/index.html.erb:39,44`, `orders/_items.html.erb:26`,
`ingredients/_ingredient_card.html.erb:39`. "Inquéritos" (pt-PT, tradução literal):
`admin.html.erb:38`, `dashboard/index.html.erb:9`, `inquiries/index.html.erb:1-3,32`,
`inquiries/show.html.erb:1,3`, `inquiries_controller.rb:14`,
`config/locales/pt-BR.yml:63`.
**Custo real:** ruído em toda leitura de custo; ela não reconhece o próprio menu.
**Proposta:** `quantity_with_unit` usar `MeasurementUnit.fetch(unit).label` (ou um helper
`unit_label`) nesses pontos; renomear para "Pedidos de orçamento".
**Esforço:** baixo
**Verificação:** helper spec + request spec do menu; `grep -rn Inquérito` zerado.

### 5. [Eficiência] Lançar compra de nota fiscal
**Para quem:** confeiteira, com a nota na mão
**Jornada:** nota com 10 itens → cada um: "Nova compra" → escolher ingrediente num
`<select>` simples longo → quantidade, unidade, valor, data, fornecedor → salvar → volta
para a lista → repete.
**Onde:** `purchases_controller.rb:21` (redireciona para a lista),
`purchases/_form.html.erb:15` (select sem busca), `:32` (unidade não filtrada), `:41,47`
(data e fornecedor redigitados)
**Custo real:** 10 itens = 10 ciclos, data/fornecedor redigitados, ingrediente achado por
rolagem. Item errado = preço de custo errado.
**Proposta:** botão "Salvar e lançar outra" voltando ao form com data e fornecedor
preservados e foco no ingrediente; combobox com busca no ingrediente (generalizar
`_component_combobox`); unidade filtrada pelo ingrediente.
**Esforço:** baixo (salvar e lançar outra); médio (combobox)
**Verificação:** request spec: create com o novo botão redireciona para `new` com
`purchased_on` e `supplier`.

### 6. [Visibilidade] Dashboard não mostra o que está pendente
**Para quem:** confeiteira
**Jornada:** abre o dashboard para saber o que precisa de atenção.
**Onde:** `dashboard/index.html.erb:9` (card de inquiries mostra o **total**,
`dashboard_controller.rb:12`), `:18-22` (encomendas pendentes sem link),
`dashboard_controller.rb:11`
**Custo real:** pedido de orçamento novo indistinguível de 50 antigos — orçamento sem
resposta é venda perdida.
**Proposta:** mostrar pedidos de orçamento **pendentes** com link para a lista
filtrada; tornar o aviso de encomendas pendentes um link; atalhos "Nova compra" e "Nova
receita".
**Esforço:** baixo
**Verificação:** `spec/requests/admin/dashboard_spec.rb`.

### 7. [Acessibilidade] Informação necessária em `text-stone-400`
**Para quem:** confeiteira
**Jornada:** conferir a conversão "≈ 24 g", o custo/última compra de um ingrediente.
**Onde:** `recipes/_item_row.html.erb:16`, `ingredients/_ingredient_card.html.erb:36,39,46`,
`purchases/index.html.erb:44`, `site_settings/edit.html.erb:39,65,81`
**Custo real:** contraste < 4.5:1 em texto que ela precisa ler para detectar erro de
conversão; no celular sob luz de cozinha, não lê.
**Proposta:** `text-stone-400` → `text-stone-500` (mínimo) onde o texto é informativo;
`stone-400` só para dica decorativa e placeholder.
**Esforço:** baixo
**Verificação:** inspeção visual.

---

## Planejar

### 8. [Medidas caseiras] "1 colher de sopa de farinha" obriga a sair da receita
**Para quem:** confeiteira, transcrevendo apostila
**Jornada:** escolhe Farinha, 2, "Colher de sopa" → "Adicionar item" → padrão de c. sopa é
15 ml e farinha é kg → alerta no topo "cadastre em Configurações…"
(`recipe_items_controller.rb:12`) → vai a Configurações → rola até "Nova exceção"
(`_measure_conversions.html.erb:61-87`) → reescolhe ingrediente e medida → volta → redigita
o item.
**Onde:** `recipe_item.rb:55-58` (validação correta), `_measure_conversions.html.erb:61-87`,
`measure_conversions_controller.rb:14`
**Custo real:** receita com 8 secos em colher = até 8 idas a Configurações, perdendo o item
digitado a cada uma.
**Proposta:** no erro "sem conversão", mini-form junto do formulário ("Quanto pesa 1
colher de sopa de Farinha?"), ingrediente e medida pré-preenchidos, em Turbo Frame; salva
a exceção e reenvia o item sem sair da tela. Alternativa barata: link no erro para
`edit_admin_site_settings_path(ingredient_id:, measure:)` com a exceção pré-preenchida e
retorno à receita.
**Esforço:** médio
**Verificação:** request spec: item sem conversão responde 422 com o mini-form; a exceção
criada ali permite o item.

### 9. [Erros] Erro de composição apaga o que foi digitado
**Para quem:** confeiteira (receita, produto, encomenda)
**Jornada:** escolhe no combobox, digita quantidade e unidade, erra algo → redirect com
`alert` → erro no topo, formulário vazio.
**Onde:** `recipe_items_controller.rb:12`, `product_components_controller.rb:12`,
`order_items_controller.rb:23`, `measure_conversions_controller.rb:14,22,30`. Compras,
ingredientes e produtos já fazem certo (`render :new, status: :unprocessable_entity`).
**Custo real:** refazer combobox, quantidade e unidade; qualquer erro custa o item inteiro.
**Proposta:** 422 com Turbo Stream/`render` substituindo só o formulário, erro junto do
campo, valores preservados (o combobox lê o `<select>` escondido).
**Esforço:** médio (4 controllers + 1 parcial de erro)
**Verificação:** request spec por controller: 422, unidade preservada, mensagem no corpo.

### 10. [Erros] Unidade sempre "kg" e select com opção impossível
**Para quem:** confeiteira, transcrevendo receita
**Jornada:** todo item novo começa em "Quilograma (kg)"; para leite/ovos/medida caseira
sempre troca; quando esquece, erro de unidade incompatível.
**Onde:** `recipes_controller.rb:37` e `products_controller.rb:18` (`unit: "kg"`),
`recipes/_add_item_form.html.erb:15`, `products/show.html.erb:75`,
`purchases/_form.html.erb:32`. `MeasurementUnit.options_compatible_with`
(`measurement_unit.rb:63`) existe e ninguém usa.
**Custo real:** um clique a mais por item e uma classe inteira de erro evitável.
**Proposta:** ao escolher o componente, um Stimulus atualiza o select com a unidade nativa
como padrão e só as compatíveis (+ medidas caseiras para ingrediente). O servidor continua
validando.
**Esforço:** médio
**Verificação:** request spec do endpoint de opções + verificação manual.

### 11. [Eficiência] Entrada numérica: "1/2" e vírgula
**Para quem:** confeiteira, copiando da apostila
**Jornada:** apostila diz "1/2 xícara", "1 1/2 colher"; o campo é `number_field` com
`step: "0.0001"` e não aceita "1/2" → converte de cabeça; "1/3" vira 0,3333.
**Onde:** `recipes/_add_item_form.html.erb:10`, `products/show.html.erb:70`,
`purchases/_form.html.erb:27`, `_measure_conversions.html.erb:20,43,77` e demais
`step: "0.0001"`.
**Custo real:** erro de transcrição/arredondamento que vira preço; spinner de 0,0001
inútil. Vírgula: aceita pelo navegador em pt-BR, mas confirmar no teclado numérico do iOS.
**Proposta:** `text_field` com `inputmode="decimal"` + parser que aceite "1/2", "1 1/2" e
vírgula (concern de atributo, sem tocar no cálculo); reexibir normalizado ("0,5").
**Esforço:** médio
**Verificação:** model spec do parser; request spec com "1/2".

### 12. [Mobile] Tabela de medidas caseiras não cabe a 375px
**Para quem:** confeiteira, no celular
**Jornada:** Configurações → Medidas caseiras → corrigir o peso de uma colher.
**Onde:** `_measure_conversions.html.erb:18,38` (`grid-cols-[1fr_6rem_6rem_auto]`) dentro
de `p-8` e do container `px-4` (`edit.html.erb:2`)
**Custo real:** ~280px úteis − 2×6rem − "Salvar" − gaps deixa < 60px para "1 colher de
sopa de Farinha"; campos espremidos ou estourando.
**Proposta:** empilhar abaixo de `sm` (`grid-cols-1 sm:grid-cols-[...]`); `p-4 sm:p-8`.
**Esforço:** baixo/médio
**Verificação:** 375px.

### 13. [Encomenda] Custo calculado fica desatualizado em silêncio
**Para quem:** confeiteira, ao orçar
**Jornada:** calcula custos → adiciona/remove item → detalhamento e lista de compras
continuam com o cálculo antigo.
**Onde:** `order_item.rb` (sem callback), `order_items_controller.rb:20-33`,
`orders/_cost_panel.html.erb:38-41` ("Os valores ficam congelados até você recalcular")
**Custo real:** o aviso existe só em texto pequeno e cinza; se esquecer, orça e compra sem
o item novo.
**Proposta:** quando os itens mudarem depois de `cost_calculated_at`, mostrar "Itens
alterados desde o último cálculo — recalcule". Remoção não deixa timestamp: precisa de
`touch: true` no `belongs_to :order` + comparação, ou um `cost_stale` explícito.
**Esforço:** médio
**Verificação:** request spec: item adicionado após o cálculo exibe o aviso.

---

## Talvez

### 14. [Navegação] Menu não destaca telas internas
`admin.html.erb:56` usa `current_page?(path)` exato — em `/admin/products/3` ou
`/admin/recipes/5/edit` nada acende. Destacar por prefixo do path. Esforço baixo.

### 15. [Contato] Telefone/e-mail do pedido de orçamento sem link
`inquiries/index.html.erb:21`, `inquiries/show.html.erb:9`. No celular ela copia e cola o
número. `tel:`, `mailto:` e `wa.me` com o número normalizado. Esforço baixo.

### 16. [Configurações] Página sem identidade de painel
`site_settings/edit.html.erb:1,5`: título/h1 "Banner do site", mas a página também guarda
Custos e Medidas caseiras; `:2` usa o container da loja (`container mx-auto py-12`,
`font-display`). H1 "Configurações" com três seções e o espaçamento das telas admin.
Esforço baixo.

### 17. [Toque] Alvos de ação pequenos e juntos
`products/index.html.erb:36-44` (toggle `py-1 text-xs`), `:47-51` e
`purchases/index.html.erb:48-51` (Editar/Remover lado a lado, `ml-3`). Toque errado em
Remover (mitigado pelo `turbo_confirm`). `min-h-11` e mais espaço no mobile. Esforço baixo.

---

## Perguntas de regra de negócio

1. **Status de custeio manual, desligado de "Sem compras".** A receita nasce `complete`
   (default de `CostingStatus`) mesmo sem itens ou com ingrediente sem compra; o card do
   ingrediente avisa "Sem compras" (`_ingredient_card.html.erb:15`) e a receita continua
   "Completa". Intencional? Se não, derivar o status ou ao menos avisar.
   **Resposta (10/10/2026):** não. A receita nasce **incompleta** (default da coluna
   `recipes.status`); o status continua manual, e a confeiteira marca "Completa" quando
   os ingredientes tiverem compra. Produto continua nascendo completo.
2. **Encomenda sem nome/telefone do cliente.** `orders` só liga a `users`, que tem só
   e-mail (`schema.rb:258-272`); `inquiries` tem `name` e `phone`. Coletar telefone no
   checkout?
   **Resposta (10/10/2026):** sim. O checkout pede **nome (obrigatório)** e **telefone
   (opcional)**, gravados na encomenda (`orders.customer_name`/`customer_phone`) e
   preenchidos com os da última encomenda do cliente. No admin, lista e detalhe mostram o
   nome com `mailto:`, `tel:` e WhatsApp (`ContactHelper`). Encomendas antigas ficam sem
   nome e continuam editáveis (a presença só é exigida ao criar).
   A conta do cliente também ganhou **nome (obrigatório no cadastro)** e **telefone
   (opcional)**; o checkout preenche a partir da conta e completa o que a conta não tiver.

---

## Deixar como está

- **`turbo_confirm` ao remover** (item de receita, composição, compra, ingrediente,
  categoria, exceção) — fricção intencional em ação destrutiva; o confirm da categoria
  ("e seus produtos") já diz o custo.
- **Tela de confirmação de status da receita** (`recipe_status_changes/new`) — lista os
  produtos afetados antes de rebaixá-los e salva o resto da edição antes
  (`recipes_controller.rb:60-66`).
- **Conversão na linha da receita** (`_item_row.html.erb:15-17`, "≈ 24 g") — permite
  conferir a medida caseira; só o contraste sobe (achado 7).
- **Erro em formulários de página inteira** (compras, ingredientes, produtos, receitas) —
  já usam `render ..., status: :unprocessable_entity` com valores preservados; é o padrão
  que o achado 9 leva aos demais.
- **`_component_combobox`** — `role="combobox"`/`listbox`, teclado, busca sem acento,
  Enter que não envia o form. Referência de acessibilidade; falta reuso (achado 5).
- **"Usar como preço de venda"** (`products/show.html.erb:151-155`) — só aparece quando o
  sugerido difere, mostra a base (margem/markup) e é reversível; dispensa confirmação.
  Só ganha o selo de status (achado 3).
- **Flash sem auto-dismiss no admin** — erro de custo não deve sumir em 5 segundos.
- **Filtros de status/categoria/busca que se somam** (`_status_filter`,
  `_category_pills`, `_search_form`) — preservam a query string; `<details>` recolhe
  grupos sem JS.
- **Avisos de composição vazia e "Custo subestimado"** (`products/show.html.erb:56-58,171-180`,
  `recipes/show.html.erb:74-83`) — dizem o que fazer e onde está o buraco.
- **Produto novo inativo e com preço 0** (`products_controller.rb:26`) — evita produto de
  R$ 0,00 na loja, com o texto explicando.
