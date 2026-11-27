# Changelog

Mantido pelo [release-please](https://github.com/googleapis/release-please) a partir das
mensagens de commit ([Conventional Commits](https://www.conventionalcommits.org/pt-br/)).
Não edite à mão: o PR de release atualiza este arquivo junto com
`lib/rosescake/version.rb`.

## [1.2.0](https://github.com/DiegoRenan/rosescake/compare/v1.1.0...v1.2.0) (2026-11-27)


### Funcionalidades

* **admin:** update the dashboard boards live and count only open orders ([ef53bee](https://github.com/DiegoRenan/rosescake/commit/ef53bee20b5a5207223bae7182ad4d5022004b44))
* **admin:** update the dashboard boards live and count only open orders ([c68fb79](https://github.com/DiegoRenan/rosescake/commit/c68fb79042cdbc90fd45653da45d6f277553ff9b))
* clearer navigation and phone layouts in the admin and the shop ([5cbcc75](https://github.com/DiegoRenan/rosescake/commit/5cbcc750ac6f37a634c06c717591043c5eb8452b))
* clearer navigation and phone layouts in the admin and the shop ([316ea1c](https://github.com/DiegoRenan/rosescake/commit/316ea1c67f7cada8c45f87e4c0b6146c7619a757))
* **products:** add tags to products ([14f3ff9](https://github.com/DiegoRenan/rosescake/commit/14f3ff9e3048b4a1432b6d125350bccf3b105eb7))
* **products:** add tags to products ([c596dad](https://github.com/DiegoRenan/rosescake/commit/c596dadc24340e3f7b13e312ee3b344e1bb1485d))


### Correções

* **admin:** make compositions and category lists work on small screens ([2047973](https://github.com/DiegoRenan/rosescake/commit/2047973527794f6219f03414b07e3d2c42bb66b0))
* **admin:** make compositions and category lists work on small screens ([803916d](https://github.com/DiegoRenan/rosescake/commit/803916d45d6e70d2af65889ccafb81db6734bb43))

## [1.1.0](https://github.com/DiegoRenan/rosescake/compare/v1.0.1...v1.1.0) (2026-11-27)


### Funcionalidades

* **admin:** show the version in the admin footer ([bb7b82c](https://github.com/DiegoRenan/rosescake/commit/bb7b82c0c017a244337066ee622bd04b849b2c28))
* **admin:** show the version in the admin footer ([178f766](https://github.com/DiegoRenan/rosescake/commit/178f766550880e5b5c357c224b571472a327cafb))

## [1.0.1](https://github.com/DiegoRenan/rosescake/compare/v1.0.0...v1.0.1) (2026-11-27)


### Correções

* **deps:** update vulnerable gems ([16bfa10](https://github.com/DiegoRenan/rosescake/commit/16bfa105f1c860cb5d1a7ec16a0ca870736806c1))
* **deps:** update vulnerable gems ([2e0e444](https://github.com/DiegoRenan/rosescake/commit/2e0e44430a3c98efdafa9e280949daa102f83d5e))
* **deps:** upgrade Ruby to 3.4.13 ([41b7ae3](https://github.com/DiegoRenan/rosescake/commit/41b7ae30bd05ff4483b6739cc31b3b7ceb73403f))

## 1.0.0

* Adota versionamento semântico (SemVer). Até aqui o Rosescake não tinha versões
  publicadas; a partir desta, cada release tem versão própria, `vX.Y.Z`.
* `GET /up` responde em JSON e informa `version` e `revision`.
