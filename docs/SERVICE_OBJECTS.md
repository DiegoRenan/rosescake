# Service objects no Rosescake

Decisão de 12/10/2026. Define quando um fluxo vira service object, como ele é escrito e
por que o projeto não usa gem para isso. O agente `service-object-rails-expert`
(`.claude/agents/service-object-rails-expert.md`) segue este documento.

## Fontes

- **Honeybadger, "Refactoring your Rails app with service objects".** Aproveitamos:
  - uma classe base `ApplicationService` com `self.call`, para chamar `Foo.call(...)`;
  - um método público só (`call`);
  - uma responsabilidade por service;
  - erros tratados dentro do service ou levantados como erro próprio;
  - pastas por namespace em `app/services/`.

  Não aproveitamos os nomes terminados em "-er" (`BookCreator`), porque o projeto nomeia
  comandos pelo que fazem, nem a gem `business_process` citada no artigo, que está sem
  versão desde 2015.
- **Gem `rails-patterns` (Selleo/pattern), como é usada no boleoto.** Exemplo:
  `Remittances::Dispatch::Api::Jd::ChangeRequest < Patterns::Service`. Aproveitamos a
  ideia de nome de comando (`ActivateUser`) e o service que coordena vários passos. A gem
  não entra (ver abaixo).

## Gem ou não?

| Gem | Situação em out/2026 | Por que não |
|---|---|---|
| `rails-patterns` 0.11.0 | Última versão em fev/2022. Depende de `virtus` (descontinuada, última versão em 2021) e `ruby2_keywords` | O `Patterns::Service` cabe em ~30 linhas. Traz Form, Calculation e Rule, que o projeto não usa, e uma dependência morta. O `.call(...).result` acrescenta um passo sem ganho |
| `active_interaction` 5.5.0 | Mantida (fev/2025) | Entradas tipadas e validações próprias duplicam strong params e validações do model |
| `interactor` 3.2.0 | Mantida (jul/2025) | O `context` aberto, estilo OpenStruct, esconde o que entra e o que sai |
| `light-service` 0.21 | Mantida (fev/2026) | Organizers e actions são cerimônia demais para o tamanho do projeto |
| `dry-monads` / `dry-transaction` | Ativas | O estilo funcional (`Success`/`Failure`, do-notation) é estranho ao Rails Omakase |

**Decisão: nenhuma gem.** A base é `app/services/application_service.rb`, que tem uma
linha de comportamento:

```ruby
class ApplicationService
  def self.call(...) = new(...).call
end
```

**Quando reabrir:** se surgirem muitos services cujas entradas não são models nem params
já permitidos (integrações, importações) e cada um passar a validar a própria entrada à
mão, vale reavaliar o `active_interaction`.

## Quando criar um service

- O fluxo tem **vários passos que atravessam models**. Exemplo: o checkout poda o
  carrinho, monta o pedido, salva e atualiza a conta.
- O fluxo combina **transação com job ou efeito externo** (e-mail, API).
- A mesma regra é usada por **mais de um ponto de entrada** (controller e job, dois
  controllers).

## Quando não criar

- **Regra de um model só:** vira método no model (`Cart#add_order`,
  `User#fill_contact_from`).
- **Método privado de controller que só organiza a resposta HTTP:** fica onde está.
- **Um `update` com validação**, mesmo que venha seguido de redirect.
- **Cálculo puro sobre dados já carregados:** objeto de valor no namespace do domínio
  (`Costing::PriceBook`, `Costing::YieldEstimate`), não service.

## Convenção

- **Herança:** de `ApplicationService`. Chama-se com `Namespace::Nome.call(...)`.
- **Nome:**
  - Comandos com efeito: verbo + objeto, dentro de um namespace no plural
    (`Orders::PlaceOrder`, `Recipes::MarkIncomplete`).
  - Cálculos: substantivo (`Costing::OrderCost`, `Costing::ProductPrice`).
  - Sem sufixo `Service`, sem `-er`/`Manager`.
  - O namespace plural evita colisão com o model (`Orders` × `Order`).
- **Entrada:** kwargs no `initialize`. Recebe objetos já prontos (o model, o `Cart`, os
  params já permitidos), nunca `params` cru, `session`, `flash` ou `request`. A camada
  HTTP é do controller.
- **API:** um método público só, `call`. Os colaboradores ficam em `attr_reader` privado.
- **Resultado:**
  - O service devolve um `Data` próprio (`Result`) com o que o chamador precisa.
  - Quando há mais de um desfecho esperado, inclui um `status` e predicados
    (`placed?`, `empty_cart?`).
  - Não há `result`/`success?` genéricos na base.
- **Falhas:**
  - **Esperadas** (formulário inválido, carrinho vazio): vão no `Result`.
  - **Excepcionais** (dado inconsistente): `raise` de um erro do namespace, herdando de
    `<Namespace>::Error`. Os erros que o controller deve mostrar como alerta ficam
    listados numa constante, como `Costing::RESCUABLE`.
- **Transação e jobs:**
  - A transação fica dentro do service.
  - O `perform_later` pode ficar dentro da transação, porque o Rails 8.1 só enfileira
    depois do commit.
  - O job recebe ids, não records.
- **Dependências:** o que tem estado caro entra por parâmetro com default
  (`price_book: PriceBook.new`), como o projeto já faz.
- **Comentários:** o service começa com um comentário dizendo o que faz e por que existe.
  Os comentários de decisão que vierem do código antigo acompanham a lógica.

## Testes

- O service tem spec própria em `spec/services/<namespace>/`, chamando `.call` direto e
  cobrindo cada desfecho do `Result`.
- A request spec continua cobrindo o HTTP. Ao extrair um service de um controller, ela tem
  que passar **sem mudança**: é a rede de segurança da extração.

## Exemplos no código

- `app/services/orders/place_order.rb`: comando com `Result`, `status` e predicados. O
  controller (`OrdersController#create`) só ramifica e cuida da sessão.
- `app/services/costing/order_cost.rb`: cálculo com `Result`, erro do namespace e
  `RESCUABLE` tratado em `Admin::CostCalculationsController`.

## Candidatos mapeados

- **`Recipes::MarkIncomplete`**
  - Origem: `Admin::RecipeStatusChangesController#create`, que faz a transação mais o
    `RecipeStatusCascadeJob`.
  - Ganho: pequeno. Vale fazer quando outro ponto precisar marcar receita incompleta.
- **`RecipeItems::AddWithConversion`**
  - Origem: `Admin::RecipeItemsController#save_item`, que grava o item e a medida
    caseira na mesma transação.
  - Esforço: médio, porque está acoplado à re-renderização da tela da receita.

## Deixar como está

- **`Cart#add_order` e `Cart#drop_unavailable_items`:** regras do carrinho, sobre os
  dados dele.
- **`Admin::CostCalculationsController`:** salva os parâmetros do cálculo e já delega ao
  `Costing::OrderCost`.
- **`Admin::OrderItemsController#create`:** um build com um save.
- **`CartItemsController#weight_problem`:** checagem de entrada da requisição.
- **`Costing::PriceBook`, `YieldEstimate`, `Explosion`, `ShoppingList` e
  `PriceSolver`:** objetos de valor, walker e fábricas, que não são comandos. O
  `Explosion` centraliza o percurso do grafo de propósito (ver o comentário no topo da
  classe).
