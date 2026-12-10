#!/bin/bash
# после init.sh: oh-my-zsh с плагинами и sdkman с JVM-инструментами; повторный запуск ничего не ломает
set -e

# --keep-zshrc: ~/.zshrc — ссылка на dotfiles/zsh/.zshrc, установщик не должен её подменять
[ -d ~/.oh-my-zsh ] || sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended --keep-zshrc

plugins=${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins
[ -d "$plugins/zsh-autosuggestions" ] || git clone https://github.com/zsh-users/zsh-autosuggestions "$plugins/zsh-autosuggestions"
[ -d "$plugins/zsh-syntax-highlighting" ] || git clone https://github.com/zsh-users/zsh-syntax-highlighting.git "$plugins/zsh-syntax-highlighting"

# rcupdate=false: загрузка sdkman уже есть в .zshrc
[ -d ~/.sdkman ] || curl -s "https://get.sdkman.io?rcupdate=false" | bash
# shellcheck source=/dev/null
source ~/.sdkman/bin/sdkman-init.sh
for c in java kotlin gradle maven mcs springboot; do
  [ -e ~/.sdkman/candidates/$c/current ] || yes | sdk install $c
done
