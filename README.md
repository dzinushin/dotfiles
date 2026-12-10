My dotfiles

examples of dofiles:
 - https://github.com/sobolevn/dotfiles

## Brewfile

Пакеты brew перечислены в `Brewfile` ([brew bundle](https://docs.brew.sh/Brew-Bundle-and-Brewfile)), `init.sh` ставит их первым шагом.
`zsh/.zshrc` задаёт `HOMEBREW_BUNDLE_FILE=~/dotfiles/Brewfile`, поэтому `--file` в командах не нужен.

```sh
brew bundle                               # установить недостающее и обновить то, что в списке
brew bundle check --verbose --no-upgrade  # чего не хватает (без --no-upgrade — ещё и доступные обновления)
brew bundle cleanup                       # что стоит сверх списка; удаляет только с --force
```

Новый пакет: `brew install <имя>` (или `--cask`), затем строка `brew "<имя>"` / `cask "<имя>"` в свой раздел
`Brewfile`. Иначе `brew bundle cleanup --force` его удалит. `brew bundle add` тоже работает, но пишет в конец файла.

Удалить пакет: убрать строку и выполнить `brew bundle cleanup --force` (или просто `brew uninstall`).

Пакет из стороннего тапа — с `trusted: true`, иначе Homebrew 7 откажется его загружать («untrusted tap»):

```ruby
tap "owner/tap"
brew "owner/tap/tool", trusted: true
# зависимости из того же тапа — доверием на строке тапа
tap "mongodb/brew", trusted: { formulae: ["mongodb-community", "mongodb-database-tools"] }
```

Доверие записывается в `~/.homebrew/trust.json` при `brew bundle`. На чистой машине первый прогон падает на
зависимостях из `mongodb/brew` (формулы грузятся раньше, чем пишется доверие), второй проходит.

`brew bundle dump` здесь не подходит: перезапишет файл без разделов, комментариев и `trusted`,
а при установленном krew без инициализированного индекса падает.

Новая машина:

```sh
git clone git@github.com:dzinushin/dotfiles.git ~/dotfiles && ~/dotfiles/init.sh
```

После `init.sh` — `~/dotfiles/post_init.sh`: oh-my-zsh с плагинами и sdkman с java, kotlin, gradle, maven, mcs, springboot.
Уже установленное он пропускает, так что запускать повторно можно.
