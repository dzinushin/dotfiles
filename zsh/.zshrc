export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"

# без дублей в PATH и fpath. FPATH экспортирует brew shellenv (~/.zprofile), поэтому вложенная оболочка
# (tmux, :terminal в nvim) получает fpath, уже дополненный oh-my-zsh: убираем его каталоги, иначе omz
# добавит их ещё раз, а .zcompdump будет пересобираться при каждом переходе между уровнями
typeset -U path fpath
fpath=(${fpath:#$ZSH/*})

plugins=(
  aliases
  catimg
  direnv
  docker
  gh
  git
  gitignore
  golang
  gradle
  helm
  httpie
  kube-ps1
  kubectl
  redis-cli
  sublime
  ssh
  vi-mode
  fzf
)

# отключаем авто-проверку обновлений oh-my-zsh (ускоряет старт)
zstyle ':omz:update' mode disabled

# Не показывать Kubernetes в промпте, пока текущий контекст не выбран.
KUBE_PS1_HIDE_IF_NOCONTEXT=true
# пробел после kube-ps1 — в его суффиксе: когда он скрыт, в конце промпта не остаётся лишнего пробела
KUBE_PS1_SUFFIX=') '

source $ZSH/oh-my-zsh.sh

PROMPT=$PROMPT'$(kube_ps1)'

export EDITOR='nvim'

# brew bundle без --file берёт этот Brewfile
export HOMEBREW_BUNDLE_FILE=~/dotfiles/Brewfile

[[ -f ~/.aliases ]] && source ~/.aliases
[[ -f ~/.zsh_functions ]] && source ~/.zsh_functions

# все файлы из ~/local_env. (-.N): симлинки на файлы тоже, а пустой или отсутствующий каталог —
# без ошибки nomatch, которая оборвала бы остаток .zshrc. не оборачивать в функцию: typeset
# в подключаемых файлах стал бы локальным
for file in "$HOME/local_env"/*(-.N); do
  source "$file"
done
unset file

# >>> agterm agent-status >>>
if [ -d "$HOME/.config/agterm" ]; then
  source $HOME/.config/agterm/agent-status/shell/integration.sh
fi
# <<< agterm agent-status <<<

export PATH=~/bin:$PATH

export GOPATH=$HOME/go
export PATH=$GOPATH/bin:$PATH
export PATH=${HOME}/.krew/bin:$PATH

# pyenv: вывод init кэшируется — сам init (bash-скрипт) стоит ~100 мс на каждом старте. в имени кэша
# версия pyenv из пути в Cellar: после brew upgrade кэш создаётся заново
if (( $+commands[pyenv] )); then
  export PYENV_ROOT="$HOME/.pyenv"
  # $PYENV_ROOT/bin есть только при git-clone установке; при Homebrew бинарь в /opt/homebrew/bin
  [[ -d "$PYENV_ROOT/bin" ]] && export PATH="$PYENV_ROOT/bin:$PATH"
  _pyenv_init=${XDG_CACHE_HOME:-$HOME/.cache}/pyenv-init-${${commands[pyenv]:A}:h:h:t}.zsh
  if [[ ! -s $_pyenv_init ]]; then
    mkdir -p ${_pyenv_init:h}
    pyenv init - --no-rehash zsh >| $_pyenv_init
  fi
  source $_pyenv_init
  unset _pyenv_init
fi

# sdkman — после всех правок PATH, чтобы его candidates стояли впереди. плагин sdk oh-my-zsh
# не включаем: с декабря 2026 он тоже грузит sdkman, и тот инициализировался бы дважды
export SDKMAN_DIR="$HOME/.sdkman"
[[ -s "$SDKMAN_DIR/bin/sdkman-init.sh" ]] && source "$SDKMAN_DIR/bin/sdkman-init.sh"

# fnm: node по умолчанию (fnm default) в PATH у интерактивной оболочки и её потомков — он нужен
# и LSP-серверам из mason (#!/usr/bin/env node); --use-on-cd переключает версию по .nvmrc при cd
if (( $+commands[fnm] )); then
  eval "$(fnm env --use-on-cd --shell zsh)"
fi

# zoxide: после всех хуков chpwd/precmd (требование zoxide doctor); плагины ниже хуков не ставят
if (( $+commands[zoxide] )); then
  eval "$(zoxide init zsh)"
fi

# плагины из brew (обновляются brew upgrade); syntax-highlighting — последним, как требует его документация
for p in zsh-autosuggestions zsh-syntax-highlighting; do
  f=${HOMEBREW_PREFIX:-/opt/homebrew}/share/$p/$p.zsh
  [[ -r $f ]] && source $f
done
unset p f
