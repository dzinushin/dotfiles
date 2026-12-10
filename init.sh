#!/bin/sh

cd "$(dirname "$0")" || exit 1

# сразу после установки Homebrew его ещё нет в PATH: ~/.zprofile подключится только в новом терминале
[ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv sh)"

# пакеты brew: список в Brewfile
brew bundle --file=Brewfile

# install python
PYVER="3.13.3"
pyenv install --skip-existing $PYVER && pyenv global $PYVER


# VS Code config file
#cp ./vscode/settings.json "$HOME/Library/Application Support/Code/User/"

# how delete:
#   stow -D <pkg-name> -t $HOME
# for example:
#   stow -D bindir -t $HOME
stow git -t $HOME
stow zsh -t $HOME
stow bindir -t $HOME
stow vim -t $HOME
stow mongo -t $HOME
stow zed -t $HOME/.config/zed
# каталоги в ~/.config (nvim, ghostty, tmux, yazi, git/ignore); цель и исключения — в dot_config/.stowrc
(cd dot_config && stow .)
