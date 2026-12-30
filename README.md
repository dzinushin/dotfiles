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

После `init.sh` — `~/dotfiles/post_init.sh`: oh-my-zsh и sdkman с java, kotlin, gradle, maven, mcs, springboot.
Уже установленное он пропускает, так что запускать повторно можно.

## Python

Версии ставит pyenv, основная записана в `init.sh` (`PYVER`). Правило: **после каждого обновления Python проверить,
кто держится на старых версиях, перевести их на новую и только потом старые удалить.** Иначе venv ломаются молча,
а старые версии копятся.

```sh
# 1. новая версия: поменять PYVER в init.sh, затем
pyenv install 3.13.18 && pyenv global 3.13.18

# 2. кто на чём держится: venv и .python-version проектов, утилиты pipx, пакеты самой старой версии
fd -HI -t f '^(pyvenv\.cfg|\.python-version)$' ~ -E Library -E .Trash -E .pyenv -X grep -HE '^home = |^[0-9]'
pipx list
~/.pyenv/versions/<старая>/bin/python -m pip list --not-required

# 3. когда на старую ничего не ссылается
pyenv uninstall <старая>
```

- **venv** не обновляется, а пересоздаётся: сохранить `pip freeze`, отложить старый `.venv`, создать новый, поставить
  те же версии, прогнать тесты и только потом удалить старый.
- **`.python-version` в git** — общий файл проекта: ради своей машины его не менять, версию оставить.
- **Python из Homebrew** для venv и pipx лучше не брать: обновления внутри 3.14 они переживают, но ломаются, когда
  из Homebrew уходит вся ветка (так было с `python@3.13`). Для pipx это видно в `pipx list` — `invalid interpreter`,
  чинит `pipx reinstall <пакет> --python ~/.pyenv/versions/<новая>/bin/python`.

## stow

`init.sh` раскладывает ссылками пакеты `git`, `zsh`, `vim`, `postgresql` в `$HOME`, `zed` в `~/.config/zed`
и каталог `dot_config` в `~/.config` (цель и исключения — в `dot_config/.stowrc`). Корневой `.stowrc`
не даёт разложить `.claude` и `.DS_Store`. Снять пакет: `stow -D <пакет> -t $HOME`, `dot_config` —
`cd dot_config && stow -D .`.

## Скрипты

Свои скрипты лежат в `bin/` и попадают в `PATH` прямо оттуда (`zsh/.zshrc`), без stow:
новый скрипт доступен сразу, достаточно бита исполнения.

## Raycast

Основные клавиши, управление окнами, quicklinks, свои скрипты и перенос на новую машину — `docs/raycast.md`.

## kitty

Сочетания под конфиг и best practices — `docs/kitty.md`.

## Внешние носители

Флешки и диски на macOS: посмотреть, отформатировать, записать ISO, извлечь — `docs/macos-disks.md`.

## Тесты

`tests/ppg_test.sh` — тесты `bin/ppg` (справка: `ppg --help`), `tests/gitea-clone-org_test.sh` — тесты `bin/gitea-clone-org`.
