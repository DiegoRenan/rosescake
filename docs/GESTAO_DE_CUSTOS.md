# Sistema de Gestão de Custos para Buffet e Confeitaria

## Objetivo

Desenvolver um sistema para gestão de custos de produção de buffets, doces, bolos, salgados e demais produtos alimentícios.

O principal objetivo é permitir que o proprietário saiba exatamente:

- Quanto custa produzir cada item;
- Quanto custa um buffet completo;
- Quanto deve comprar de cada ingrediente;
- Quanto cobrar do cliente para obter a margem de lucro desejada.

O sistema deverá ser flexível o suficiente para atender tanto pequenos eventos quanto grandes buffets.

---

# Conceitos

O sistema será baseado em três conceitos conhecidos da indústria alimentícia:

- Ficha Técnica de Produção (FTP)
- Bill of Materials (BOM)
- Engenharia de Receitas

---

# Arquitetura

A estrutura deverá ser composta em níveis.

```
Categoria
    ↓

Produto Comercial
(Buffet Churrasco)

    ↓

Receitas
(Carne, Arroz, Vinagrete)

    ↓

Ingredientes

    ↓

Compras
```

Exemplo

```
Buffet Churrasco

├── Carne
│      ├── Picanha
│      └── Tempero
│
├── Arroz
│      ├── Arroz
│      └── Tempero
│
├── Vinagrete
│      ├── Tomate
│      ├── Cebola
│      ├── Vinagre
│      └── Tempero
│
└── Mandioca
       └── Mandioca
```

Uma receita poderá ser utilizada em diversos produtos.

---

# Cadastro de Ingredientes

Cada ingrediente deverá possuir:

- Nome
- Categoria
- Unidade Base
    - KG
    - g
    - Litro
    - ml
    - Unidade
    - Caixa
    - Pacote
    - Lata
- Estoque mínimo
- Observações

Exemplo

| Ingrediente | Unidade Base |
|------------|--------------|
| Picanha | KG |
| Arroz | KG |
| Tomate | KG |
| Vinagre | Litro |
| Ovo | Unidade |
| Leite | Litro |

---

# Cadastro de Compras

Nunca será informado diretamente o preço por KG.

O usuário informa exatamente como comprou.

Exemplo

| Ingrediente | Quantidade Comprada | Unidade | Valor Pago |
|------------|---------------------|---------|------------|
| Picanha | 12 | KG | 720 |
| Arroz | 5 | KG | 32 |
| Vinagre | 5 | Litros | 25 |
| Ovos | 30 | Unidade | 27 |

O sistema calcula automaticamente

```
Preço Unitário
```

Exemplo

```
720 / 12

= 60,00 por KG
```

ou

```
32 / 5

= 6,40 por KG
```

Sempre utilizar o preço da compra mais recente ou um custo médio configurável.

---

# Conversão de Unidades

O sistema deve possuir um conversor automático.

Exemplo

```
1 KG = 1000 g

1 Litro = 1000 ml
```

Assim será possível cadastrar

Compra

```
Leite

12 Litros
```

Receita

```
250 ml
```

Sem necessidade de cálculos manuais.

---

# Cadastro de Receitas

Cada receita representa uma preparação.

Exemplos

- Arroz Branco
- Vinagrete
- Brigadeiro
- Massa de Bolo
- Creme
- Carne Assada

Cada receita deverá possuir

- Nome
- Categoria
- Tempo de preparo
- Rendimento
- Unidade de rendimento
- Observações
- Modo de preparo

---

## Rendimento

Ao invés de informar quantidade por pessoa, utilizar rendimento.

Exemplo

Receita

```
Arroz Branco
```

Rende

```
10 porções
```

Ingredientes

| Ingrediente | Quantidade |
|------------|------------|
| Arroz | 1 kg |
| Água | 2 litros |
| Tempero | 50 g |

Pedido

```
50 pessoas
```

O sistema calcula

```
50 / 10

=

5 receitas
```

Multiplicando automaticamente todos os ingredientes.

Isso torna o sistema muito mais flexível.

---

# Receitas compostas

Uma receita pode utilizar outra receita.

Exemplo

```
Bolo

├── Massa
├── Recheio
├── Cobertura
```

Cada uma delas é outra receita.

Assim, alterar um recheio atualiza automaticamente todos os bolos.

---

# Produtos Comerciais

São os itens vendidos.

Exemplos

- Buffet Churrasco
- Buffet Feijoada
- Kit Festa
- Bolo de Casamento

Um produto comercial pode possuir

- várias receitas
- ingredientes diretos
- opcionais
- adicionais

---

# Produtos Configuráveis

Exemplo

Buffet Churrasco

Carne

O cliente escolhe

- Picanha
- Alcatra
- Contra-filé

O sistema recalcula automaticamente o custo.

Outro exemplo

```
Refrigerante

Escolher

- Coca
- Pepsi
- Guaraná
```

---

# Quantidade por Pessoa

Cada receita pode informar

```
Quantidade por pessoa
```

ou

```
Quantidade fixa
```

Exemplo

Buffet

```
Carne

300 g por pessoa
```

Tomate

```
40 g por pessoa
```

Ou

```
1 saco de carvão
```

independente da quantidade de pessoas.

---

# Custos Indiretos

Além dos ingredientes, considerar

- Gás
- Energia
- Água
- Carvão
- Embalagens
- Transporte
- Funcionários
- Aluguel
- Limpeza
- Impostos
- Taxas de cartão

Esses custos podem ser

- fixos
- percentuais
- por pessoa
- por pedido

---

# Perdas

Cada ingrediente pode possuir

```
Percentual de perda
```

Exemplo

Tomate

```
10%
```

Carne

```
15%
```

Assim o sistema compra um pouco mais.

---

# Fator de Cocção

Alguns ingredientes perdem peso.

Exemplo

```
1 KG carne crua

↓

750 g carne assada
```

Cadastrar

```
Fator de Cocção
```

para cálculos mais precisos.

---

# Estoque

Opcionalmente controlar

- Entradas
- Saídas
- Inventário
- Consumo automático

Ao gerar uma produção o estoque deverá ser abatido.

---

# Pedido

Cada pedido possui

- Cliente
- Data
- Quantidade de pessoas
- Produtos
- Observações

Ao salvar

O sistema calcula automaticamente

- Quantidade de ingredientes
- Lista de compras
- Custo
- Preço sugerido

---

# Lista de Compras

O sistema gera automaticamente

| Ingrediente | Quantidade |
|------------|------------|
| Carne | 18 kg |
| Arroz | 5 kg |
| Tomate | 3 kg |
| Vinagre | 500 ml |

Caso haja estoque

Mostrar

```
Necessário comprar

8 kg
```

---

# Formação do Preço

O cálculo deverá seguir a sequência

```
Ingredientes

↓

Receitas

↓

Produto

↓

Pedido

↓

Custos indiretos

↓

Desperdício

↓

Impostos

↓

Margem de lucro

↓

Preço final
```

---

# Margem

Permitir duas formas

## Margem

```
40%
```

ou

## Markup

```
2.8
```

---

# Histórico

Nunca alterar pedidos antigos.

Se o preço da carne mudar amanhã

Os pedidos antigos continuam utilizando o custo calculado na data.

---

# Versionamento das Receitas

Quando uma receita for alterada

Criar uma nova versão.

Assim

Pedido de janeiro

usa

```
Receita versão 1
```

Pedido de fevereiro

usa

```
Receita versão 2
```

---

# Banco de Dados

## Ingredientes

- id
- nome
- categoria
- unidade_base
- fator_coccao
- percentual_perda
- ativo

---

## Compras

- id
- ingrediente_id
- quantidade
- unidade
- valor_pago
- fornecedor
- data

---

## Receitas

- id
- nome
- categoria
- rendimento
- unidade_rendimento
- tempo_preparo
- modo_preparo
- versao

---

## ReceitaIngredientes

- receita_id
- ingrediente_id
- quantidade
- unidade

---

## ReceitaReceitas

Permite receitas compostas.

- receita_pai
- receita_filha
- quantidade

---

## Produtos

- id
- nome
- categoria
- descrição

---

## ProdutoReceitas

- produto_id
- receita_id

---

## ProdutosOpcionais

Permite trocar ingredientes ou receitas.

Exemplo

Carne

```
Picanha

ou

Alcatra
```

---

## Pedidos

- id
- cliente
- data
- quantidade_pessoas

---

## PedidoProdutos

- pedido_id
- produto_id

---

## CustosFixos

- nome
- tipo
- valor

---

# Fluxo do Sistema

```
Cadastrar Ingredientes

↓

Cadastrar Compras

↓

Cadastrar Receitas

↓

Montar Produtos

↓

Receber Pedido

↓

Calcular Ingredientes

↓

Calcular Custos

↓

Gerar Lista de Compras

↓

Aplicar Lucro

↓

Emitir Orçamento
```

---

# Funcionalidades Futuras

## Financeiro

- Contas a pagar
- Contas a receber
- Fluxo de caixa

---

## CRM

- Cadastro de clientes
- Histórico de eventos
- Preferências

---

## Agenda

- Calendário de eventos
- Produção diária

---

## Produção

Gerar ordem de produção

Exemplo

```
Evento sábado

Produzir

- 20 kg arroz
- 15 kg vinagrete
- 40 kg carne
```

---

## Dashboard

Indicadores

- Custo médio
- Lucro por evento
- Ingredientes mais caros
- Receita mais lucrativa
- Produto mais vendido
- Consumo de ingredientes
- Desperdício
- Ticket médio

---

# Requisitos Técnicos

- Arquitetura baseada em composição (BOM - Bill of Materials).
- Receitas reutilizáveis e versionadas.
- Conversão automática entre unidades (kg/g, L/ml etc.).
- Cálculo desacoplado dos preços de compra.
- Suporte a receitas compostas (receitas que utilizam outras receitas).
- Produtos configuráveis com ingredientes ou receitas opcionais.
- Todos os cálculos devem ser determinísticos e reproduzíveis.
- Custos históricos devem ser preservados mesmo após alterações de preços ou receitas.
- Estrutura preparada para futura integração com estoque, compras, financeiro e emissão de notas fiscais.
- Modelo orientado a domínio (DDD), separando claramente Ingredientes, Receitas, Produtos, Pedidos, Produção e Financeiro.

---

# Objetivo Final

O sistema deve permitir que qualquer orçamento seja gerado automaticamente a partir do número de pessoas e das escolhas do cliente, calculando com precisão:

- Quantidade necessária de cada ingrediente.
- Quantidade que precisa ser comprada.
- Custo real de produção.
- Custos indiretos.
- Desperdício.
- Lucro.
- Preço de venda sugerido.

Toda a modelagem deve priorizar reutilização, escalabilidade, rastreabilidade e facilidade de manutenção, permitindo que o negócio cresça sem necessidade de alterar a estrutura principal do sistema.
