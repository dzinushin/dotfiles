# Backlog

Идеи по конфигу nvim и документации, отложенные на потом. Сверху — что полезнее.

## Конфиг

- **`.ideavimrc` в dotfiles** — те же клавиши в IDEA через IdeaVim: `<leader>ff`/`fg`,
  `grr`/`gra`/`grn`/`gri`, `]d`/`[d`, `<leader>sv`/`sh`, `<C-q>`, `<C-h>`/`<C-l>` и т.д.
  как действия IDEA, чтобы мышечная память не расходилась между редакторами.
  Образец — `PakhomovAlexander/config.ideavim` из README.
- **intellij-lsp: двойное включение дополнения.** `LspAttach` в `plugins/lsp.lua` вызывает
  `vim.lsp.completion.enable(..., { autotrigger = true })` и для клиента intellij-lsp, который
  включает его сам по своей опции `autotrigger`. Сейчас безвредно; если `autotrigger = false`
  в плагине понадобится — пропускать его клиент в `LspAttach` по `client.name`.
- **lazygit для текущего файла** — `Snacks.lazygit.log_file()` на `<leader>gL`
  (история файла, Show History в IDEA).

## К релизу 0.14 (в майлстоуне — 01.04.2027)

Сверено 31.12.2026. Что меняется — `:h news` после обновления или
[news](https://neovim.io/doc/user/news/), сроки —
[майлстоуны](https://github.com/neovim/neovim/milestones).

- **До обновления — `:Lazy update`.** В 0.14 удалены вызовы LSP-клиента через точку
  (`client.stop()` вместо `client:stop()`). Они есть в коде nvim-lspconfig, mini.nvim, snacks,
  lazydev и telescope-file-browser; часть может быть ветками для старых версий, не проверено.
- **После обновления** — `:checkhealth vim.deprecated` и цвета lazygit (`<leader>gg`):
  `:terminal` переходит на libghostty с другой палитрой, свои цвета — `g:terminal_color_x`.
- **Уйти от `vim.opt`** — в 0.14 его хотят объявить нежелательным, к 1.0 убрать
  ([#20451](https://github.com/neovim/neovim/issues/20451)). Здесь он в `config/options.lua`
  (`messagesopt`, `fillchars`, `wildoptions`) и `config/lazy.lua` (`rtp`). Не спешить: сначала
  посмотреть, чем предложат заменить `:append()`.

## Документация

- **Оглавление `docs/README.md`** — список docs и шпаргалок переезжает из главного
  README; `<leader>ec` открывает сначала его.
- **Сверить клавиши lazygit в `cheatsheet/git.md`** — писались по памяти, не по
  исходникам; проверить по `?` в lazygit.
- **Актуальность `cheatsheet/intellij-lsp.md`** — плагин в pre-alpha, клавиши и команды
  могут меняться: после `:Lazy update` сверять с `:help intellij-lsp`.
