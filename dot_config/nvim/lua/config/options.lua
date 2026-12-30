vim.g.mapleader = " "
vim.g.maplocalleader = " "

vim.o.scrolloff = 10 -- minimal number of screen lines to keep above and below the cursor.

-- indentation options
vim.o.expandtab   = true -- use spaces instead of tabs
vim.o.tabstop     = 2    -- number of spaces that a tab counts for
vim.o.shiftwidth  = 2    -- number of spaces to use for indentation
vim.o.softtabstop = 2    -- number of spaces for a tab key press

vim.o.smarttab = true
-- smartindent намеренно не включаем: он игнорируется везде, где выставлен
-- indentexpr (то есть во всех treesitter-филетайпах), а в остальных известен
-- тем, что утаскивает '#' в нулевую колонку
vim.o.autoindent = true


vim.o.cursorline = true -- highlight current line
vim.o.showmode = false -- don't show the mode, since it's already in the status line

-- ui2 (0.13, экспериментальный): сообщения во всплывающем окне, без «Press ENTER».
-- строки команд нет (cmdheight=0): набираемая команда появляется поверх окон,
-- длинный вывод сворачивается с [+x], целиком — g< или :messages.
-- запись макроса («recording @q») и набираемые команды (2d, "a, zq) из-за этого
-- показывает lualine: набор уходит в элемент %S строки состояния
require("vim._core.ui2").enable({ msg = { targets = "msg" } })
vim.o.cmdheight = 0
vim.o.showcmdloc = "statusline"
vim.opt.messagesopt:append({ "timeout:4000" })

-- колонка знаков всегда на месте: иначе значки mini.diff и диагностики
-- то появляются, то исчезают, и текст дёргается по горизонтали
vim.o.signcolumn = "yes"


-- line numbering
vim.o.number = true
vim.o.relativenumber = true

-- global yanking with the OS clipboard
vim.o.clipboard = "unnamedplus"

-- команды normal и visual в русской раскладке: ш — это i, вв — dd, <leader>аа — <leader>ff.
-- таблица под Apple «Russian» (не «PC»): ё лежит на клавише \.
-- только кириллица и №: $ % ^ & * @ в этой раскладке дают другие ASCII-знаки, и их замена
-- сломала бы английскую. текст в insert, аргументы f/r и команды после `:` не переводятся
local ru, en = "йцукенгшщзфывапролдячсмитьхъжэбюё", "qwertyuiopasdfghjklzxcvbnm[];',.\\"
local RU, EN = "ЙЦУКЕНГШЩЗФЫВАПРОЛДЯЧСМИТЬХЪЖЭБЮЁ№", 'QWERTYUIOPASDFGHJKLZXCVBNM{}:"<>|#'
local function esc(s)
  return vim.fn.escape(s, [[;,."|\]])
end
vim.o.langmap = esc(ru) .. ";" .. esc(en) .. "," .. esc(RU) .. ";" .. esc(EN)

-- новое окно появляется там, куда смотрит взгляд: снизу и справа
vim.o.splitbelow = true
vim.o.splitright = true

-- case-insensitive searching UNLESS \C or one or more capital letters in the search term
vim.o.ignorecase = true -- set to ignore case
vim.o.smartcase = true -- ignore case only when there's no Uppercase char

-- история undo переживает закрытие файла; каталог (stdpath("state")/undo)
-- nvim заводит сам
vim.o.undofile = true


-- foldmethod/foldexpr выставляются пер-буферно в plugins/treesitter.lua:
-- глобальный treesitter-foldexpr ломает фолды там, где парсера нет
vim.o.foldenable = true
-- всё развёрнуто при открытии файла, но zc/za работают сразу, без :set foldenable
vim.o.foldlevel = 99
vim.o.foldlevelstart = 99
-- пустой foldtext (0.10+) оставляет подсветку свёрнутой строки вместо серой заглушки
vim.o.foldtext = ""
-- vim.opt — только для дописывания в списочные опции (здесь и в messagesopt выше):
-- у него есть :append(), а через vim.o пришлось бы переписывать всю строку целиком
vim.opt.fillchars:append({ fold = " ", foldopen = "⌄", foldclose = "›", foldsep = " " })


-- автодополнение без плагинов (0.12): меню всплывает по мере набора,
-- источники и их приоритет задаёт 'complete'
vim.o.autocomplete = true
-- '.' — текущий буфер, 'o' — omnifunc (на LspAttach его занимает LSP, поэтому
-- LSP-кандидаты приходят и на голом префиксе, а не только после точки),
-- 'w'/'b' — другие окна и буферы; ^N ограничивает число кандидатов от источника
vim.o.complete = ".^10,o,w^5,b^5"
-- noselect здесь обязателен: без него первый кандидат не показывается в меню,
-- а вставляется в текст по мере набора ("vim." -> "vim.F"). Под 'autocomplete' он
-- включается сам, но меню поднимает ещё и vim.lsp.completion с autotrigger —
-- для него noselect нужно задать явно
-- nearest (0.12) сортирует кандидатов по близости к курсору
vim.o.completeopt = "menu,menuone,noselect,popup,fuzzy,nearest"
vim.o.pumborder = "rounded"

-- то же меню в командной строке: поднимает его wildtrigger() из config/autocmds.lua.
-- noselect — <CR> выполняет набранное, а не первый пункт; lastused — свежие буферы сверху
vim.o.wildmode = "noselect:lastused,full"
vim.opt.wildoptions:append("fuzzy")

vim.o.pummaxwidth = 60
-- без предела длинный список (`:h a`) закрывает весь экран
vim.o.pumheight = 12

-- одна рамка на все плавающие окна: hover, signature help, диагностика, floats плагинов.
-- задавать border в каждом vim.diagnostic/lsp-вызове больше не нужно
vim.o.winborder = "rounded"

-- диагностика по умолчанию видна только значком в signcolumn и подчёркиванием —
-- текст ошибки показываем под строкой с курсором (virtual_lines, 0.11)
-- с 0.13 current_line обновляется по CursorHold, то есть через 'updatetime' после
-- остановки курсора: на дефолтных 4000 мс текст ошибки запаздывает на 4 секунды
vim.o.updatetime = 250
vim.diagnostic.config({
  virtual_lines = { current_line = true },
  severity_sort = true,
  float = { source = "if_many" },
})
