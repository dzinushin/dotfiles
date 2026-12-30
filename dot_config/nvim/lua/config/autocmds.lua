-- close help by 'q'
local help_group = vim.api.nvim_create_augroup("HelpWindow", {})
vim.api.nvim_create_autocmd("FileType", {
  group = help_group,
  pattern = "help",
  callback = function(args)
    vim.keymap.set("n", "q", "<cmd>q<cr>", { buf = args.buf })

    -- help открывается горизонтальным сплитом и подчиняется 'splitbelow',
    -- из-за которого уезжает под текущее окно. возвращаем дефолтное место —
    -- сверху на всю ширину и высотой в 'helpheight'.
    -- условия: buftype отсекает help-файл, открытый как обычный буфер или
    -- в превью telescope, а полная ширина — осознанный `:vert help`
    if
      vim.bo[args.buf].buftype == "help"
      and vim.api.nvim_get_current_buf() == args.buf
      and vim.api.nvim_win_get_width(0) == vim.o.columns
    then
      vim.cmd("wincmd K")
      vim.cmd("resize " .. vim.o.helpheight)
    end
  end,
})

-- шпаргалки из docs/ закрываются по q, как help. шаблон по хвосту пути ловит и
-- ~/.config/nvim/docs, и тот же каталог через симлинк в ~/dotfiles
local docs_group = vim.api.nvim_create_augroup("NvimDocs", {})
vim.api.nvim_create_autocmd("BufRead", {
  group = docs_group,
  pattern = "*/nvim/docs/*.md",
  callback = function(args)
    vim.keymap.set("n", "q", "<cmd>bd<cr>", { buf = args.buf, desc = "close doc" })
  end,
})

-- меню дополнения в `:`, `/` и `?` всплывает по мере набора (:help cmdline-autocompletion)
local cmdline_group = vim.api.nvim_create_augroup("CmdlineAutocomplete", {})
vim.api.nvim_create_autocmd("CmdlineChanged", {
  group = cmdline_group,
  pattern = { ":", "/", "?" },
  callback = function()
    vim.fn.wildtrigger()
  end,
})

-- скопированный и вставленный текст подсвечивается на 200 мс
local highlight_yank_group = vim.api.nvim_create_augroup("HighlightYank", {})
vim.api.nvim_create_autocmd({ "TextYankPost", "TextPutPost" }, {
  group = highlight_yank_group,
  callback = function()
    vim.hl.hl_op({
      higroup = "IncSearch",
      timeout = 200,
    })
  end,
})

-- читаемый markdown: мягкий перенос по словам с сохранением отступа списка
local markdown_group = vim.api.nvim_create_augroup("MarkdownReading", {})
vim.api.nvim_create_autocmd("FileType", {
  group = markdown_group,
  pattern = { "markdown", "text" },
  callback = function(args)
    vim.wo[0][0].wrap = true
    vim.wo[0][0].linebreak = true
    vim.wo[0][0].breakindent = true
    vim.wo[0][0].showbreak = "↳ "
    -- не разрывать строку автоматически при наборе
    vim.bo[args.buf].textwidth = 0
    vim.wo[0][0].conceallevel = 0
    -- со пустым foldtext свёрнутая секция выглядит как обычный заголовок,
    -- поэтому состояние фолда показываем маркером в foldcolumn (⌄ / ›)
    vim.wo[0][0].foldcolumn = "auto:1"

    local map = function(lhs, rhs)
      vim.keymap.set({ "n", "x" }, lhs, rhs, { expr = true, buf = args.buf, silent = true })
    end
    map("j", "v:count == 0 ? 'gj' : 'j'")
    map("k", "v:count == 0 ? 'gk' : 'k'")

    -- прыжки по заголовкам (]] / [[) своих не держим: ядро даёт их само —
    -- normal из ftplugin/markdown.lua, visual из ftplugin/markdown.vim.
    -- ядерные ловят ещё и setext-заголовки (подчёркнутые === / ---),
    -- а свои перекрывали только normal и умели один ATX
  end,
})
