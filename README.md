My dotfiles

examples of dofiles:
 - https://github.com/sobolevn/dotfiles

## Brewfile

Пакеты brew перечислены в `Brewfile` ([brew bundle](https://docs.brew.sh/Brew-Bundle-and-Brewfile)), `init.sh` ставит их первым шагом.

```sh
brew bundle --file=~/dotfiles/Brewfile                  # установить недостающее
brew bundle check --verbose --file=~/dotfiles/Brewfile  # чего не хватает
brew bundle cleanup --file=~/dotfiles/Brewfile          # что стоит сверх списка (удаляет только с --force)
```

Поставил пакет руками — допиши его в `Brewfile`, иначе `cleanup --force` его удалит.
`brew bundle dump` здесь не подходит: перезапишет файл без разделов и комментариев,
а при установленном krew без инициализированного индекса падает.
