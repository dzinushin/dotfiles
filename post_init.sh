#!/bin/bash
# после init.sh: oh-my-zsh и sdkman с JVM-инструментами; повторный запуск ничего не ломает
set -e

# плагины zsh-autosuggestions и zsh-syntax-highlighting ставит Brewfile
# --keep-zshrc: ~/.zshrc — ссылка на dotfiles/zsh/.zshrc, установщик не должен её подменять
[ -d ~/.oh-my-zsh ] || sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended --keep-zshrc

# rcupdate=false: sdkman загружает zsh/.zshrc, установщику его менять не нужно
[ -d ~/.sdkman ] || curl -s "https://get.sdkman.io?rcupdate=false" | bash
# shellcheck source=/dev/null
source ~/.sdkman/bin/sdkman-init.sh
for c in java kotlin gradle maven mcs springboot; do
  [ -e ~/.sdkman/candidates/$c/current ] || yes | sdk install $c
done
