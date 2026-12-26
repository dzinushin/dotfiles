# путь задан в HOMEBREW_BUNDLE_FILE (zsh/.zshrc), поэтому --file не нужен:
#   brew bundle                               установить недостающее и обновить то, что в списке
#   brew bundle check --verbose --no-upgrade  чего не хватает (без --no-upgrade — ещё и доступные обновления)
#   brew bundle cleanup                       что стоит сверх списка; удаляет только с --force
# поставил пакет руками — допиши строку в свой раздел, иначе cleanup --force его удалит.
# trusted: true — доверие к пакету стороннего тапа (Homebrew 7 не грузит недоверенные), а не к тапу целиком

tap "hotchpotch/trn", "https://github.com/hotchpotch/trn"
tap "jwt-rs/jwt-ui"
tap "jzaleski/jzaleski"
tap "kardolus/chatgpt-cli"
tap "mike-engel/jwt-cli"
tap "mongodb/brew", trusted: { formulae: ["mongodb-community", "mongodb-database-tools"] }
tap "rs/tap"
tap "teddychan/tap"
tap "umputun/apps"

# основа
brew "git"
brew "tig"
brew "gh"
brew "gitea-cli" # gt — CLI для Gitea
brew "stow"
brew "direnv"
brew "macvim"
brew "midnight-commander"
brew "go"
brew "tmux"
brew "zellij"
brew "murex" # оболочка с типизированными конвейерами
brew "bash" # 5.x для bin/ppg и bin/sdk-prune: в macOS bash 3.2
brew "zsh-autosuggestions" # подключаются в конце zsh/.zshrc
brew "zsh-syntax-highlighting"
brew "moor"
brew "bat"
brew "eza"
brew "tree"
brew "watch"
brew "p7zip"
brew "htop"
brew "duf"
brew "dust"
brew "coreutils"
brew "wget"
brew "fnm" # версии node; по .nvmrc переключается при cd, см. zsh/.zshrc
brew "redis"
brew "lazygit"
brew "fastfetch"
brew "yt-dlp" # замена youtube-dl
brew "yazi"
brew "zoxide"
brew "duti" # приложения по умолчанию для типов файлов
brew "wifi-password"
brew "mas" # Mac App Store из командной строки
brew "pipx"

# поиск
brew "the_silver_searcher"
brew "fd"
brew "ripgrep"
brew "fzf"
brew "ast-grep"

# python: версии ставит pyenv, см. init.sh
brew "python"
brew "pyenv"

# json/yaml/markdown
brew "jq"
brew "yq"
brew "xq"
brew "jless"
brew "md-tui"

# сеть и HTTP
brew "mtr"
brew "nmap"
brew "gping"
brew "somo"
brew "whosthere"
brew "xh"
brew "rs/tap/curlie", trusted: true
brew "hurl"
brew "caddy"
brew "cadaver" # клиент WebDAV
brew "mkcert"
brew "showcert"

# neovim
brew "neovim"
brew "tree-sitter-cli"
# не LSP-серверы, а обычные CLI-инструменты — нужны и вне редактора (CI, pre-commit).
# bash-language-server подхватывает shellcheck из PATH и показывает его диагностику
brew "shellcheck"
brew "shfmt"
brew "gopls"

# java/kotlin: JDK, gradle и kotlin ставит sdkman, см. post_init.sh
brew "ktlint"

# ИИ
brew "kardolus/chatgpt-cli/chatgpt-cli", trusted: true
brew "aichat"
brew "opencode"
brew "herdr"
brew "umputun/apps/revdiff", trusted: true
cask "claude"
cask "claude-code@latest"
cask "codex"
cask "chatgpt"
cask "copilot-cli"

# перевод в терминале
brew "translate-shell"
brew "hotchpotch/trn/trn", trusted: true

# облака и контейнеры
cask "yandex-cloud-cli"
brew "awscli"
brew "s3cmd"
brew "skopeo"
brew "container"
cask "docker-desktop"

# k8s
brew "kubectl"
brew "kubectx"
brew "k9s"
brew "krew"
brew "minikube"
brew "helm"

# базы данных
brew "libpq", link: true # psql, pg_dump без сервера; keg-only, поэтому link
brew "pgcli"
brew "pg_activity" # top для PostgreSQL: ppg <окружение> <БД> --exec pg_activity
brew "pspg" # пейджер для таблиц psql, включается в postgresql/.psqlrc
cask "pgadmin4"
cask "pgen"
brew "sleek" # форматирование SQL
brew "sqlfluff"
brew "lazysql"
brew "mongodb/brew/mongodb-community"
cask "studio-3t-community"

# kafka
brew "kcat"
brew "kafkactl"

# git и секреты
brew "gitleaks"
brew "jzaleski/jzaleski/apg", trusted: true # генератор паролей

# jwt
brew "mike-engel/jwt-cli/jwt-cli", trusted: true
brew "jwt-rs/jwt-ui/jwt-ui", trusted: true

# медиа, документы, прочее
brew "ffmpeg"
brew "imagemagick" # magick: картинки не в PNG в nvim (snacks.image)
cask "vlc"
brew "qrtool"
brew "poppler"
brew "plantuml"
brew "transmission-cli"
cask "transmission"

# терминалы и редакторы
cask "ghostty"
cask "umputun/apps/agterm", trusted: true
cask "kitty"
cask "zed"
cask "jetbrains-toolbox"
cask "jdk-mission-control"
cask "visual-studio-code"
cask "sublime-text"

# браузеры
cask "google-chrome"
cask "firefox"
cask "brave-browser"
cask "zen"
cask "yandex"
# chromium-gost отключён в Homebrew: не проходит проверку macOS Gatekeeper.

# связь
cask "slack"
cask "telegram"
cask "zoom"
cask "kontur-talk"
cask "holst"

# система и утилиты
cask "lulu" # бесплатный файрвол
cask "thaw" # менеджер строки меню
cask "teddychan/tap/ice-2", trusted: true
cask "raycast"
cask "keepassxc"
cask "localsend"
cask "netnewswire"
cask "cyberduck"
cask "dbeaver-community"
cask "realvnc-connect-viewer"
cask "android-file-transfer"
cask "openmtp"
cask "etcher" # запись образов на USB и SD-карты
cask "rar"
cask "yandex-disk"

# шрифты
cask "font-fira-code"
cask "font-monofur-nerd-font"
cask "font-jetbrains-mono"
cask "font-jetbrains-mono-nerd-font"
cask "font-iosevka"
# https://github.com/ryanoasis/nerd-fonts?tab=readme-ov-file#option-2-homebrew-fonts
cask "font-hack-nerd-font"
