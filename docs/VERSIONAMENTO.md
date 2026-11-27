# Versionamento

O Rosescake segue [versionamento semântico](https://semver.org/lang/pt-BR/) (`vX.Y.Z`) a
partir da `v1.0.0`. Antes disso o projeto não tinha versões publicadas.

Ninguém escolhe o número da versão à mão. O
[release-please](https://github.com/googleapis/release-please) calcula a versão a partir das
**mensagens de commit**, por isso o formato delas importa.

A versão em uso fica em `lib/rosescake/version.rb` (`Rosescake::VERSION`). O `GET /up`
devolve essa versão em `version` e o SHA do commit implantado em `revision`:

```json
{ "status": "up", "version": "1.0.0", "revision": "6a58e5b…" }
```

O `revision` vem da variável `KAMAL_VERSION`, que o Kamal define no container. Fora do Kamal
ele é `null`.

## Mensagens de commit

Formato ([Conventional Commits](https://www.conventionalcommits.org/pt-br/)):

```
type(scope): description in the imperative, in English, without a final period

Optional free-form body explaining why.
```

Exemplos:

```
fix(cart): keep the minimum quantity when updating an item
feat(admin): export the shopping list as PDF
chore(deps): bump rails from 8.1.4 to 8.1.4.1
```

O cabeçalho tem no máximo 100 caracteres. O escopo é opcional, mas ajuda a ler o CHANGELOG.
Alguns sugeridos: `shop`, `cart`, `orders`, `admin`, `recipes`, `costing`, `deploy`, `deps`.

### Tipo → versão

| Tipo | Quando usar | Versão | Entra no CHANGELOG |
|------|-------------|--------|--------------------|
| `feat` | funcionalidade nova | minor (`1.1.0`) | Funcionalidades |
| `fix` | correção de bug | patch (`1.0.1`) | Correções |
| `perf` | ganho de desempenho | patch | Desempenho |
| `revert` | desfaz um commit anterior | patch | Reversões |
| `refactor`, `docs`, `test`, `build`, `ci`, `chore`, `style` | o resto | nenhuma | não |

O Dependabot abre PRs como `chore(deps)`, que não geram versão. Se a atualização corrige uma
vulnerabilidade, use `fix(deps)` no título e no commit.

### Quebra de compatibilidade (major)

Leva `!` depois do tipo (`feat!: …`, `fix(deploy)!: …`) ou um rodapé `BREAKING CHANGE: …`
no corpo, e gera uma versão **major** (`2.0.0`). O Rosescake não tem API pública, então
quebra é o que:

- exige ação manual no deploy, como uma variável de ambiente ou um secret novo e obrigatório;
- apaga dados ou tem uma migração que não dá para reverter;
- remove ou muda URLs públicas, como os links de produtos já compartilhados.

Commit fora do formato não quebra nada, mas fica fora do CHANGELOG e não gera versão. Os
commits anteriores à `v1.0.0` não seguem o padrão e ficam fora (`bootstrap-sha` no
`release-please-config.json`).

### Validação

- **CI:** o job `commits` do `ci.yml` roda `bin/commit-msg` em todos os commits do PR e no
  **título do PR**. Com merge ou rebase, cada commit chega ao branch de destino como foi
  escrito; no squash de um PR com vários commits, a mensagem vem do título do PR. PRs do
  Dependabot ficam de fora; os novos já saem com `chore(deps):` e `ci:`
  (`.github/dependabot.yml`). Um PR antigo dele, com título `Bump …`, precisa ter a
  mensagem corrigida para `chore(deps): …` no squash.
- **Local (opcional):** instale o hook para o git recusar a mensagem já no `git commit`:

  ```bash
  ln -sf ../../bin/commit-msg .git/hooks/commit-msg
  ```

  O script é Ruby puro, sem gems, e roda com qualquer Ruby do host.

Para corrigir commits já feitos num branch, use `git rebase -i origin/develop` e troque `pick`
por `reword` nos commits fora do padrão. Depois, `git push --force-with-lease`.

## Fluxo de uma release

O trabalho entra na `develop` (branch padrão) e vai para a `main` quando for para publicar:

1. **PR para a `develop`**, com commits no formato acima. Use **Squash and merge**.
2. **PR `develop → main`**, com o título `chore: promote develop to main`. Use **merge
   commit**, nunca squash: cada commit precisa chegar à `main` para o release-please
   calcular a versão e montar o CHANGELOG. O título `chore` não aparece no CHANGELOG.
3. O push na `main` dispara o workflow **Release** (`.github/workflows/release.yml`):
   - se houver `feat`, `fix`, `perf`, `revert` ou quebra de compatibilidade desde a última
     release, o release-please abre (ou atualiza) o PR **`chore(main): release X.Y.Z`**.
     Esse PR muda o `CHANGELOG.md`, o `.release-please-manifest.json` e o
     `lib/rosescake/version.rb`;
   - sem esses commits, não acontece nada.
4. **Revise e mergeie o PR de release** na `main`.
5. O merge dispara o **Release** de novo, que:
   - cria a tag `vX.Y.Z` e a GitHub Release com as notas do CHANGELOG;
   - no job **back-merge**, faz o merge da `main` na `develop`
     (`chore: merge release vX.Y.Z back into develop`). Sem isso, a `develop` continuaria
     mostrando a versão anterior.
6. Se o job **back-merge** falhar (conflito), faça o merge da `main` na `develop` à mão.

O PR de release pode ficar aberto. Cada novo push na `main` atualiza o mesmo PR, que vai
acumulando as mudanças até alguém mergear.

## Deploy

O deploy continua manual, com `bin/kamal deploy`. Para colocar no ar exatamente uma release,
faça o checkout da tag antes (`git checkout vX.Y.Z`). Depois, confira `version` e `revision`
em `https://adornosabores.com/up`.

## Configuração no GitHub

O workflow **Release** usa um GitHub App do próprio repositório, porque um PR aberto com o
`GITHUB_TOKEN` não dispara o CI.

1. Em *Settings → Developer settings → GitHub Apps*, crie o App (sem webhook) com as
   permissões de repositório **Contents**, **Pull requests** e **Issues** em *Read and
   write*.
2. Gere uma chave privada e instale o App no repositório. Se a `develop` ganhar proteção
   de branch, libere o App nela, para o back-merge continuar funcionando.
3. Em *Settings → Secrets and variables → Actions* do repositório, grave a variável
   `RELEASE_APP_CLIENT_ID` (**Client ID** do App, não o App ID) e o secret
   `RELEASE_APP_PRIVATE_KEY` (conteúdo do `.pem`).

## Casos especiais

**Forçar um número de versão.** Coloque `Release-As: X.Y.Z` no corpo de um commit, de
qualquer tipo:

```
chore: force version 2.0.0

Release-As: 2.0.0
```

**Hotfix.** Não há atalho direto para a `main`: a correção é um commit `fix:` que passa por
`develop → main` como qualquer outro e gera a versão patch no passo 3.

**Não edite à mão** o `CHANGELOG.md`, o `.release-please-manifest.json` ou o
`lib/rosescake/version.rb`. Quem mantém esses arquivos é o PR de release. Se o CHANGELOG
precisar de ajuste, edite-o dentro do próprio PR de release, antes do merge.
