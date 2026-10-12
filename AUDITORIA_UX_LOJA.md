# Auditoria UX — página principal da loja (10/10/2026)

Feita pelo agente `ux-rails-expert` (`.claude/agents/ux-rails-expert.md`), só leitura:
nenhuma edição no app, nenhuma mudança no banco. A suíte não foi rodada e o app não foi
aberto no navegador — os achados de layout mobile vêm da leitura do CSS e precisam ser
confirmados a 375px. Os `arquivo:linha` são do `main` logo após o merge do #44.

**Escopo:** `root` → `pages#home` (`pages/home.html.erb`), `layouts/application`, `_navbar`,
`_footer`, `shared/_cart_drawer` e `_cart_summary`, `categories/_category_section`,
`products/*`, `orders/new|index|show`, Stimulus `cart_drawer`, `add_to_cart` e `carousel`,
`CartItemsController`, `Cart`, `SiteSetting` e o login que a encomenda exige. Painel admin
fora do escopo.

**Jornadas:**
- **J1:** primeira visita pelo celular, vinda do Instagram/WhatsApp, querendo saber o que a
  confeitaria faz, preços e como encomendar.
- **J2:** cliente que já comprou e volta para encomendar de novo.
- **J3:** quem quer um bolo personalizado (pedido de orçamento) em vez de produto do cardápio.

**Contagem:** Fazer agora 6 · Planejar 4 · Talvez 4 · + 4 perguntas de regra de negócio.

**Pontos de partida conferidos:** menu sem versão mobile — vale (`_navbar.html.erb:12` e
`:20`, `hidden md:flex`; abaixo de `md` sobram o logo e o Carrinho); link "Minha conta" —
fica no mesmo `hidden md:flex`, então também some no celular (PR #45); nome e telefone no
checkout — valem e estão bem feitos (ver "Deixar como está").

---

## Andamento (atualizado em 12/10/2026)

Os `arquivo:linha` dos achados abaixo são de quando a auditoria foi feita; os já
corrigidos mudaram o código em volta.

**Feito**

| Achado | O que foi feito | PR |
|---|---|---|
| — | Link "Minha conta" no menu da loja | #45 |
| 1. Menu no celular | Botão de menu abre um drawer com os mesmos links do topo (parciais `_shop_nav_links` e `_shop_account_links`); o controller do admin virou `nav-drawer` e serve os dois | #46 |
| 2. Cardápio | `container`, `<h1>` e título da aba ("Cardápio" ou a categoria), pílulas de categoria com "Todos" e a atual marcada | #46 |
| 3. Conta no caminho da encomenda | "Como funciona" com o passo "Entre ou crie sua conta"; login e cadastro avisam que é para finalizar a encomenda quando o Devise guarda o form de pedido para a volta. O (c) não se aplica: com `:confirmable` sem acesso antes de confirmar, quem não confirmou nem chega logado | #46 |
| 4. Retorno ao adicionar | Selo e total do drawer trocados por parciais nos streams (o total não era atualizado); o drawer abre ao adicionar | #46 |
| 5. Rótulo do preço | "por unidade · mínimo 25" (ou só "por bolo" com mínimo 1), em `stone-500` | #46 |
| 6. Contatos | Seção "Contato" em Configurações (WhatsApp, Instagram, Facebook); o rodapé monta os links, abre em nova aba e omite o que estiver em branco | #46 |
| 7. Bolo personalizado | Formulário público de orçamento (`/inquiries/new`), sem exigir conta, que cai em Admin > Pedidos de orçamento; preenche nome, e-mail e telefone de quem está logado; descrição obrigatória ao criar, `rate_limit` e campo-armadilha contra robôs. Link no hero, no CTA final, no rodapé e no carrinho vazio do pedido. Sem e-mail para a dona (decisão de 12/10) | #54 |
| 9. Carrinho | Botões de 44px no celular (carrinho, cartão do produto, fechar, remover); o `−` para no 1 e remover fica só no "×"; drawer com `role="dialog"`, `aria-modal`, foco no "Fechar", Tab preso no painel e foco devolvido a quem abriu; o timer não esconde mais o painel reaberto; a caixa "Li e estou ciente" do kg ocupa a linha inteira (44px) | #54 |
| 8. Pedir de novo | Botão "Pedir de novo" na encomenda (`POST /orders/:id/repeat`), que põe os itens no carrinho com os preços de hoje e leva ao pedido; avisa quais preços mudaram e o que ficou de fora (produto fora do cardápio ou peso não mais oferecido). Encomendas antigas, sem itens estruturados, não mostram o botão | #55 |
| 12. Carrossel | Só a partir de `lg` (abaixo disso os cartões já mostram as categorias); slides inativos com `inert` e `aria-hidden`; para enquanto o ponteiro ou o foco está dentro; botão de pausar/retomar; não anda com `prefers-reduced-motion`; nomes das categorias em `<h3>` sob o `<h2>` da seção | #56 |
| 13. Contraste e alt | Unidade e carrinho vazio, tamanho mínimo da senha: `stone-400` → `stone-500`; rótulo do hero sem banner em `rose-600`; `alt=""` no banner | #54 |
| 14. Consultas | Lista de categorias do rodapé em cache de fragmento (refeita quando uma categoria muda); carrinho busca todos os produtos e imagens numa consulta | #56 |

**Falta**

- Achados 10 e 11 (dependem da dona).
- O menu da loja não destaca a página atual.
- **Preencher os contatos** em Configurações > Contato (a dona): até lá o rodapé mostra só o
  e-mail.
- Pergunta 2 (prazo, entrega e pagamento, para o achado 10) e a segunda parte da 1
  ("em alta" manual?).

**Conferência no navegador (11/10/2026, 375px):** menu, cardápio (título, pílulas, categoria
marcada), carrinho (drawer abre ao adicionar, selo mostra "1", total atualiza) e rodapé
funcionam, sem rolagem lateral em nenhuma tela. Ficou de fora o destaque da página atual
no menu da loja (em "Falta"); os botões do carrinho e a caixa do kg entraram no achado 9.

**Conferência no navegador (12/10/2026, 375px):** orçamento como visitante (envio sem
descrição volta com o erro e mantém o digitado; o válido volta à home com o aviso),
carrinho (botões de 44px, `−` desativado no 1, foco no "Fechar" ao abrir, Tab preso, Esc
fecha e devolve o foco ao "Adicionar" ou ao botão do carrinho, reabrir logo após fechar
não some), caixa do kg marcada tocando no texto, sem rolagem lateral.

---

## Fazer agora

### 1. [Navegação] Loja sem menu no celular
**Para quem:** cliente novo (J1) e recorrente (J2), no celular
**Jornada:** abre o link do Instagram no celular → vê o logo e um botão "Carrinho" → quer
entrar na conta, ver o histórico ou achar o contato → não há como. Só o carrinho e os
botões do hero (`home.html.erb:25-28`) levam adiante.
**Onde:** `app/views/layouts/_navbar.html.erb:12` (Início/Cardápio/Encomendas), `:20-32`
(Painel Admin, Minhas Encomendas, Minha conta, Sair, Entrar, Criar conta), todos em
`hidden md:flex`, sem alternativa abaixo de `md`.
**Custo real:** o cliente que volta (J2) não tem caminho para "Minhas Encomendas" nem
"Minha conta" no celular, que é onde chega o tráfego de Instagram/WhatsApp. Quem precisa
entrar para encomendar (achado 3) só encontra Entrar/Criar conta depois de clicar em
"Fazer Encomenda" e ser redirecionado. Os links existem no rodapé
(`_footer.html.erb:23-30`), mas só depois de rolar a home inteira, e lá não há "Minha
conta" nem "Sair".
**Proposta:** botão de menu (hambúrguer) à esquerda do carrinho abaixo de `md`, abrindo um
painel com os mesmos itens do desktop (Início, Cardápio, Encomendas, Entrar/Criar conta ou
Minhas Encomendas/Minha conta/Sair). Um parcial único de links usado nas duas versões e um
controller Stimulus pequeno no padrão do `cart_drawer_controller.js` — o mesmo desenho do
menu mobile do admin (#27). Itens com `min-h-11`.
**Esforço:** baixo (1 parcial extraído, 1 controller, ajuste no navbar)
**Verificação:** request spec do layout nas variantes logada, visitante e admin logado;
abrir a 375px.

### 2. [Linguagem/erro] "Cardápio" abre uma página sem título, sem filtro e sem espaçamento
**Para quem:** cliente novo (J1) e recorrente (J2)
**Jornada:** na home toca em "Ver Cardápio", numa categoria, em "Ver tudo" ou num produto
em alta → chega em `/products` → vê só uma grade de cartões.
**Onde:** `app/views/products/index.html.erb:1-13`: o arquivo inteiro é um
`turbo_frame_tag "products_grid"`, sem `<h1>`, sem `container`/padding, sem
`content_for :title`, sem pílulas de categoria. O controller calcula `@categories` e
`@selected_category` (`products_controller.rb:3-6`) e a view não os usa.
**Custo real:** quem chega por uma categoria não vê qual está vendo nem consegue trocar sem
voltar à home. Pelo CSS, a grade ocupa a largura inteira, sem as margens
`container mx-auto px-4` das outras telas, e pode encostar nas bordas do celular (a
confirmar a 375px). O `<title>` fica o padrão do layout. É o destino de quase todo clique
da home.
**Proposta:** envolver a grade em `container ... py-12`, com `<h1>` ("Cardápio" ou o nome
da categoria), título da aba e pílulas das categorias (`products_path(category_id:)`, mesmo
padrão do rodapé), incluindo "Todos" e a selecionada destacada. Manter o frame para trocar
só a grade.
**Esforço:** baixo (só view)
**Verificação:** request spec: `GET /products?category_id=X` inclui o nome da categoria e o
link "Todos"; 375px.

### 3. [Fluxo] "Fazer Encomenda" joga o visitante num login sem explicação, e a conta exige confirmação de e-mail
**Para quem:** cliente novo (J1)
**Jornada:** toca em "Fazer Encomenda" (`home.html.erb:25`) → `authenticate_user!`
(`orders_controller.rb:2`) → cai na tela "Entrar" sem dizer por quê → cria a conta → `User`
é `:confirmable` (`user.rb:6`) → para encomendar ainda precisa confirmar o e-mail;
`require_confirmed_email` (`orders_controller.rb:61-65`) redireciona para a home com um
alerta.
**Onde:** `home.html.erb:95-110` ("Como funciona" não cita conta nem confirmação),
`orders_controller.rb:2-3`, mensagem do carrinho em `_cart_drawer.html.erb:37`.
**Custo real:** com o carrinho montado, a pessoa encontra login, cadastro e confirmação por
e-mail entre ela e o pedido; cada passo é um ponto de abandono. O passo 1 do "Como
funciona" diz "Escolha seus produtos" e o 2 "Preencha a encomenda", sem avisar da conta. O
alerta do redirect cai na home, longe do que ela fazia. **A confirmar:** se o carrinho
(guardado em `session`) sobrevive quando o link de confirmação abre em outro navegador (é
comum o app de e-mail abrir o próprio navegador).
**Proposta (sem mexer na regra):** (a) incluir no "Como funciona" um passo "Entre ou crie
sua conta (confirme o e-mail)" ou ajustar o passo 2; (b) na tela de login, quando veio de
"Fazer Encomenda", uma linha "Entre para finalizar sua encomenda; seu carrinho fica
guardado"; (c) ao barrar e-mail não confirmado, voltar para a tela de pedido ou de conta,
não para a home.
**Esforço:** baixo (a, b); médio (c)
**Verificação:** request spec do redirect; manual: cadastro → confirmação em outro
navegador → o carrinho continua?

### 4. [Visibilidade] Selo do carrinho não aparece ao adicionar o primeiro item
**Para quem:** cliente novo (J1) e recorrente (J2)
**Jornada:** toca em "Adicionar" → o servidor responde com Turbo Stream → nada visível
acontece (o drawer não abre, o botão não muda) → o selo continua escondido → a pessoa não
sabe se adicionou.
**Onde:** `_navbar.html.erb:42-45` (o selo nasce com `hidden` quando o carrinho está
vazio); `cart_items_controller.rb:12` (`turbo_stream.update("cart_badge", ...)` troca só o
conteúdo, não tira o `hidden`); o mesmo em `:27` e `:44` — ao esvaziar, o selo mostra "0"
em vez de sumir.
**Custo real:** o primeiro "Adicionar" da sessão não dá retorno visual, e a pessoa tende a
clicar de novo. Cada clique soma `min_quantity` ao carrinho, e o pedido sai com quantidade
e total maiores sem aviso. A causa no código é certa; o efeito na tela, a confirmar.
**Proposta:** trocar por `turbo_stream.replace` de um parcial `shared/_cart_badge` que
decide o `hidden` pelo estado do carrinho (usado também no navbar). Dar retorno ao
"Adicionar": abrir o drawer ou mostrar "Adicionado ✓" por um instante.
**Esforço:** baixo (selo); baixo/médio (retorno do botão)
**Verificação:** request spec: `POST /cart_items` em turbo_stream com carrinho vazio devolve
o selo sem `hidden`; esvaziar devolve o selo escondido.

### 5. [Linguagem] Preço do cartão ambíguo: "R$ 2,50 por 25 unidade"
**Para quem:** cliente novo (J1)
**Jornada:** vê "R$ 2,50" e "por 25 unidade" → não sabe se é por unidade ou pelo pacote de 25.
**Onde:** `_product_card.html.erb:34-35`, `product.rb:32-34`
(`"por #{min_quantity} #{unit}"`), `cart.rb:2-5`.
**Custo real:** o código cobra por unidade (`subtotal = price * quantity`, contador começa
em `min_quantity`, `_product_card.html.erb:51`), mas o rótulo sugere o pacote: quem acha
que 25 doces custam R$ 2,50 leva um susto no carrinho (R$ 62,50). "25 unidade" no singular
soa errado; para mínimo 1, "por 1 unidade" é redundante.
**Proposta:** "R$ 2,50 a unidade · pedido mínimo: 25"; para mínimo 1, só "R$ 2,50 a
unidade". Pluralizar a unidade (como `MeasurementUnit.name_for` no admin). Confirmar antes a
pergunta 1.
**Esforço:** baixo
**Verificação:** spec do `display_unit` (ou helper) para mínimo 1, mínimo 25 e unidades
diferentes.

### 6. [Confiança] Links de WhatsApp, Instagram e Facebook quebrados
**Para quem:** cliente novo (J1) e quem quer bolo personalizado (J3)
**Jornada:** quer perguntar algo antes de encomendar → vai ao rodapé → toca em "WhatsApp" →
abre `wa.me/` sem número. Instagram e Facebook levam à página inicial das redes.
**Onde:** `_footer.html.erb:52` (`https://wa.me/`), `:68` (`https://instagram.com/`), `:73`
(`https://facebook.com/`).
**Custo real:** o único canal de conversa da loja não funciona; o e-mail
`contato@rosescake.com.br` (`:60`) é o único válido. Quem veio do Instagram não chega ao
perfil da confeitaria. Para J3, o WhatsApp seria a rota natural e é um beco sem saída. Os
links também não têm `target="_blank"` nem `rel`.
**Proposta:** guardar WhatsApp, @ do Instagram e URL do Facebook em `SiteSetting` (editáveis
em Configurações) e montar os links a partir deles, escondendo o ícone vazio. Reaproveitar
`ContactHelper#whatsapp_url` (+55). Ver pergunta 2.
**Esforço:** baixo/médio (migração, campos em Configurações, footer)
**Verificação:** request spec do footer com e sem valores configurados.

---

## Planejar

### 7. [Fluxo J3] Não existe caminho para "bolo personalizado / orçamento" na loja
**Para quem:** quem quer um bolo personalizado (J3)
**Jornada:** o hero promete "Encomendas personalizadas com amor" (`home.html.erb:21-22`) → o
único botão é "Fazer Encomenda" (`:25`, `:119`) → cai no checkout, que exige carrinho com
produtos, conta e e-mail confirmado.
**Onde:** `config/routes.rb` (só `admin/inquiries`, nenhuma rota pública);
`app/models/inquiry.rb` tem `name`, `email`, `phone`, `message`, `event_date`.
`orders/new.html.erb:29-34` mostra "Seu carrinho está vazio" mas deixa o formulário
aparecer; com carrinho vazio, `create` redireciona para o cardápio
(`orders_controller.rb:30-31`).
**Custo real:** quem quer algo fora do cardápio não consegue pedir pelo site. "Encomendas
personalizadas" promete um serviço que a interface não oferece — a única jornada sem
desfecho. A tela admin "Pedidos de orçamento" não recebe nada da loja.
**Proposta (depende da pergunta 3):** se a loja recebe orçamento,
`resources :inquiries, only: %i[new create]`, formulário curto (nome, WhatsApp, data,
descrição do bolo), sem exigir conta, e um botão secundário "Pedir um bolo personalizado" no
hero e no CTA final. Se não, trocar a promessa do hero por algo que o site cumpre ("fale
conosco no WhatsApp", com o link do achado 6).
**Esforço:** médio (rota, controller, view, spec, links); baixo só para o texto do hero
**Verificação:** request specs de `new`/`create` (422 preservando o digitado); aviso à dona,
se houver.

### 8. [Eficiência J2] Cliente que volta não consegue "repetir pedido"
**Para quem:** cliente recorrente (J2)
**Jornada:** quer o mesmo do ano passado → "Minhas Encomendas" → vê número, data, status e
total; no detalhe, o conteúdo é um `<pre>` com o resumo → para refazer, procura cada
produto no cardápio e redigita as quantidades.
**Onde:** `orders/index.html.erb:9-26`, `orders/show.html.erb:16-18` (`@order.cart_summary`
em `<pre>`); `routes.rb`: `resources :orders, only: [:index, :show, :new, :create]`.
**Custo real:** é a repetição mais comum numa confeitaria (festa anual, aniversário) e hoje
significa refazer tudo. Nome e telefone pré-preenchidos ajudam no fim do fluxo, não no
começo. No celular o histórico só se alcança pelo URL (achado 1).
**Proposta:** botão "Pedir de novo" em `orders/show` que reabastece o carrinho com os itens
ainda ativos e avisa o que saiu, reaproveitando `Cart#unavailable_product_ids` e
`drop_unavailable_items`. Preços de hoje, com aviso. Ver pergunta 4.
**Esforço:** médio
**Verificação:** request spec com um produto desativado e um com preço alterado.

### 9. [Acessibilidade/Mobile] Carrinho: alvos pequenos, drawer sem semântica e sem foco
**Para quem:** cliente novo e recorrente, no celular
**Jornada:** abre o carrinho no celular → quer mudar a quantidade ou remover → os botões são
pequenos demais para o dedo.
**Onde:** `_cart_summary.html.erb:48`, `:57` (`−`/`+` em `w-7 h-7`, 28px); `:30-32`
("remover" é ícone `w-4 h-4` em `text-stone-300`); `_product_card.html.erb:44-58`
(`−`/`+` com ~36px); `_cart_drawer.html.erb:9-10` (sem `role="dialog"`, `aria-modal`,
`aria-hidden`); `:16` ("X" em `text-stone-400`, sem alvo mínimo);
`cart_drawer_controller.js:6-22` (`open()` não move o foco, sem trap, `close()` não devolve
o foco; `setTimeout` de 300ms não é cancelado — reabrir logo após fechar esconde o painel).
**Custo real:** tocar sem querer no `−` com quantidade 1 remove o item
(`Cart#set_quantity`, `cart.rb:52-54`) sem confirmação. Pior com a mão ocupada, que é o
cenário real. O leitor de tela não anuncia o painel.
**Proposta:** `min-h-11 min-w-11` nos botões do carrinho e do cartão abaixo de `sm`; ícone
de remover em `text-stone-500`; `role="dialog" aria-modal="true" aria-label="Seu carrinho"`;
foco no "fechar" ao abrir e de volta ao botão do navbar ao fechar; cancelar o timer no
`open()`.
**Esforço:** baixo/médio
**Verificação:** 375px e teclado (Tab não sai do painel; Esc fecha e devolve o foco).

### 10. [Informação J1] A home não responde preço, prazo, entrega e pagamento
**Para quem:** cliente novo (J1)
**Jornada:** quer saber quanto custa, com quanta antecedência encomendar, se entregam e como
paga → a home tem frases genéricas ("Doces finos, salgados e buffet completo", `:21-22`) e
4 "Produtos em alta" (`:46-48`); não há prazo, região de entrega, pagamento nem pedido mínimo.
**Onde:** `home.html.erb:89-112` ("Como funciona"), `:114-122` (CTA final);
`orders/new.html.erb:6` só diz "Entraremos em contato para confirmar", sem prazo.
**Custo real:** quem não acha a resposta sai ou manda mensagem — e o WhatsApp está quebrado
(achado 6). O pedido mostra "Total estimado" (`orders/new.html.erb:23`) sem dizer que o
valor pode mudar.
**Proposta (depende das perguntas 2 e 4):** faixa curta com 3–4 fatos ("Encomende com X dias
de antecedência", "Entrega em [região] / retirada", "Pagamento combinado no contato") e, no
"Como funciona", o prazo de retorno. Texto vindo de `SiteSetting` ou escrito pela dona, sem
prometer o que ela não cumpre.
**Esforço:** médio (conteúdo e, se for o caso, campo em Configurações)
**Verificação:** revisão do texto com a dona.

---

## Talvez

### 11. [Conteúdo] "Produtos em alta" não é "em alta" e leva à categoria, não ao produto
`pages_controller.rb:5-6`: `@featured_products` e `@trending_products` são a mesma consulta
(ordem `position, name`, limites 8 e 4); `@featured_products` e `@cart` não são usados na
view. `_trending_card.html.erb:2` linka para `products_path(category_id:)`: quem toca num
bolo cai na lista da categoria e precisa achá-lo de novo. Chamar a seção de "Destaques do
cardápio" (ou criar um marcador `featured` no produto — pergunta 1), levar o cartão ao
cardápio com âncora no produto e remover as variáveis sem uso. Esforço baixo (texto e
âncora) a médio (marcador).

### 12. [Acessibilidade] Carrossel de categorias sem pausa e com slides invisíveis focáveis
`carousel_controller.js:12` troca a cada 5s sem pausa e ignora `prefers-reduced-motion`;
`showCurrent()` (`:25-32`) só alterna classes, sem `aria-hidden`/`inert`, então o Tab visita
links de slides invisíveis (`home.html.erb:73-82`, `_category_section.html.erb:4`). O slide
pode trocar enquanto a pessoa vai tocar nele. No celular, as categorias aparecem duas vezes
(cartões e carrossel, `home.html.erb:66-82`), e cada slide repete um `<h2>`
(`_category_section.html.erb:26`). `aria-hidden` + `inert` nos inativos, pausar em foco ou
hover, respeitar `prefers-reduced-motion`; avaliar esconder o carrossel abaixo de `lg`
(decisão de desenho). Esforço baixo/médio.

### 13. [Contraste/Imagem] Textos informativos em `stone-400` e `alt` do banner
Unidade e quantidade mínima em `text-stone-400` (`_product_card.html.erb:35`,
`_cart_summary.html.erb:40`), também em `products/index.html.erb:9`,
`_cart_summary.html.erb:2` e `_cart_drawer.html.erb:16` — abaixo de 4,5:1 em informação
necessária; no admin a mesma troca para `text-stone-500` já foi feita (#34). O banner
(`home.html.erb:5-9`) tem `alt="Banner Rosescake"`, que não informa nada: como é
decorativo, `alt=""`. Conferir também `rose-500` sobre `rose-50` no hero sem banner (`:13`).
Esforço baixo.

### 14. [Performance] Rodapé consulta categorias em toda página; N+1 no carrinho
`_footer.html.erb:38` faz `Category.ordered.each` na view em toda página;
`_cart_summary.html.erb:9` faz `Product.find_by` por item. Pequeno hoje, invisível para o
cliente. Deixar para quando houver lentidão; se mexer, `includes` no carrinho. Esforço baixo.

---

## Perguntas de regra de negócio

1. **O preço do cartão é por unidade ou por pacote?** O código cobra por unidade
   (`cart.rb:2-5`), com a quantidade mínima como ponto de partida. Confirmar antes de mudar o
   rótulo (achado 5). E "Produtos em alta" deve ser escolha manual da dona (campo
   "destaque" no produto) ou basta chamar de "Destaques" (achado 11)?
   **Resposta (10/10/2026):** por unidade, com o mínimo só como ponto de partida. "Em alta"
   ainda sem resposta.
2. **Quais são os canais oficiais?** Número do WhatsApp, @ do Instagram e Facebook (se
   existirem). E quais informações de prazo, entrega/retirada e pagamento devem aparecer
   para quem chega (achados 6 e 10)?
   **Andamento:** os canais ficaram editáveis em Configurações > Contato; faltam os valores
   e as informações de prazo, entrega e pagamento.
3. **A loja deve receber pedidos de orçamento?** O modelo `Inquiry` e as telas admin
   existem, mas a loja não tem formulário (achado 7). Se sim, para que tipo de pedido (bolo
   personalizado, evento grande) e precisa de conta? Se não, o "Encomendas personalizadas"
   do hero vira "fale pelo WhatsApp".
   **Resposta (10/10/2026):** sim, sem exigir conta. Feito no #54, sem aviso por e-mail
   (o pedido aparece no painel e no contador de pendentes).
4. **Exigir conta com e-mail confirmado para encomendar é decisão firme?** Protege de pedido
   falso e dá histórico (J2), mas é a maior barreira da primeira compra (achado 3). A
   alternativa seria pedir só nome e WhatsApp na primeira encomenda. Relacionado: no "Pedir
   de novo" (achado 8), valem os preços de hoje ou os do pedido original?
   **Resposta (10/10/2026):** continua exigindo conta com e-mail confirmado.
   **Resposta (12/10/2026):** o "Pedir de novo" usa os preços de hoje (feito no #55).

---

## Deixar como está

- **Hero com banner opcional, degradê e `text-shadow`** (`home.html.erb:3-23`) — qualquer
  foto que a dona suba continua legível, e sem banner o hero tem degradê próprio.
  `SiteSetting` valida tipo e tamanho (`site_setting.rb:21-31`).
- **"Fazer Encomenda" (primário) e "Ver Cardápio" (secundário)** (`home.html.erb:24-29`) —
  hierarquia clara, empilham no celular (`flex-col sm:flex-row`), alvos grandes (`py-4`).
  Só falta o caminho do personalizado (achado 7).
- **Drawer do carrinho com Turbo Stream** para quantidade, remoção e total
  (`cart_items_controller.rb`, `_cart_summary.html.erb`) — atualiza no lugar, Esc fecha
  (`application.html.erb:28`), `aria-label` nos botões de quantidade. Os achados 4 e 9 são
  ajustes, não troca.
- **Fallback `format.html { redirect_back ... }`** (`cart_items_controller.rb:15`, `:30`,
  `:46`) — o carrinho funciona sem JavaScript.
- **Nome e telefone pré-preenchidos no checkout** (`orders_controller.rb:16-20`,
  `orders/new.html.erb:56-66`) — quem volta não redigita; telefone rotulado como opcional,
  com `autocomplete`, `placeholder` e `type=tel`.
- **Limpeza de itens indisponíveis com aviso** (`orders_controller.rb:43-55`) — carrinho
  antigo com produto desativado não vira pedido quebrado, e a pessoa sabe o que saiu.
- **Total do pedido pelo preço do carrinho** (`order.rb:36-42`) — coerente com o que a
  pessoa viu ao adicionar; o comentário explica por quê.
- **"Total estimado"** (`orders/new.html.erb:23`, `_cart_drawer.html.erb:32`) — honesto, já
  que a dona confirma depois. Falta dizer isso e quando (achado 10), não esconder o total.
- **Estados vazios** do carrinho e dos pedidos (`_cart_summary.html.erb:2-5`,
  `orders/new.html.erb:29-34`, `orders/index.html.erb:30-33`) — dizem o que fazer e
  oferecem o link para o cardápio.
- **Formulários de login e de pedido** com labels, `required`, `autocomplete` e erros em
  lista (`orders/new.html.erb:43-52`); foco visível
  (`focus-visible:ring-2 focus-visible:ring-rose-500`) nos botões e links principais.
- **Sistema visual** — rosa para ação, `stone` nos neutros, Playfair nos títulos, cartões
  arredondados. Não propor outro.
- **Rodapé** (`_footer.html.erb`) — navegação, categorias e contato; hoje é onde a navegação
  fica acessível no celular. Os links com problema são os do achado 6.
- **"Como funciona" em três passos** (`home.html.erb:96-100`) — boa estrutura para a
  primeira visita; precisa dos fatos que faltam (achados 3 e 10), não de redesenho.
