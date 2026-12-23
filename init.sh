#!/bin/sh
set -e

cd "$(dirname "$0")" || exit 1

# сразу после установки Homebrew его ещё нет в PATH: ~/.zprofile подключится только в новом терминале
[ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv sh)"

# пакеты brew: список в Brewfile
brew bundle --file=Brewfile

# install python
PYVER="3.13.18"
pyenv install --skip-existing $PYVER && pyenv global $PYVER

# node через fnm (из Brewfile): последний релиз линии, он же default; уже установленную версию fnm пропускает
NODEVER="26"
fnm install $NODEVER && fnm default $NODEVER


# how delete:
#   stow -D <pkg-name> -t $HOME
# for example:
#   stow -D vim -t $HOME
stow git -t "$HOME"
stow zsh -t "$HOME"
stow vim -t "$HOME"
stow postgresql -t "$HOME"
# каталог назначения stow сам не создаёт, на чистой машине его ещё нет
mkdir -p "$HOME/.config/zed"
stow zed -t "$HOME/.config/zed"
# каталоги в ~/.config (nvim, ghostty, tmux, yazi, git/ignore); цель и исключения — в dot_config/.stowrc
(cd dot_config && stow .)
