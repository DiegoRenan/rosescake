# README

This README would normally document whatever steps are necessary to get the
application up and running.

## Versionamento e commits

O projeto segue [versionamento semântico](https://semver.org/lang/pt-BR/) (`vX.Y.Z`) a partir
da `v1.0.0`. A versão em uso fica em `lib/rosescake/version.rb` e aparece no `GET /up`
(`version` e `revision`).

Ninguém escolhe o número à mão: o [release-please](https://github.com/googleapis/release-please)
calcula a versão a partir das mensagens de commit, que seguem
[Conventional Commits](https://www.conventionalcommits.org/pt-br/), em inglês, no imperativo e
sem ponto final:

```
fix(cart): keep the minimum quantity when updating an item
feat(admin): export the shopping list as PDF
```

`fix` gera patch, `feat` gera minor e `!` ou `BREAKING CHANGE` marca quebra de compatibilidade.
O CI valida os commits e o título de cada PR com `bin/commit-msg`. Para validar já no
`git commit`, instale o hook: `ln -sf ../../bin/commit-msg .git/hooks/commit-msg`.

Os PRs entram na `develop` e vão para a `main` pelo PR `chore: promote develop to main`. A cada
push na `main`, o release-please abre ou atualiza o PR `chore(main): release X.Y.Z`; o merge dele
cria a tag e a GitHub Release, e a `main` volta para a `develop`. O que mudou em cada versão está
no [CHANGELOG](CHANGELOG.md).

Fluxo completo, configuração e casos especiais em [Versionamento](docs/VERSIONAMENTO.md).

Things you may want to cover:

* Ruby version

* System dependencies

* Configuration

* Database creation

* Database initialization

* How to run the test suite

* Services (job queues, cache servers, search engines, etc.)

* Deployment instructions

* ...
