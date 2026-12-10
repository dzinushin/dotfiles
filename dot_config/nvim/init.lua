-- netrw выключен целиком, и обязательно до загрузки плагинов: иначе на `nvim <каталог>`
-- он на VimEnter успевает нарисовать свой листинг, а neo-tree подменяет буфер уже
-- поверх — окно моргает. Собственный `autocmd! FileExplorer *` из neo-tree тут не
-- спасает: netrwPlugin.vim грузится после init.lua и регистрирует автокоманды заново
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1
-- по той же причине выключен встроенный обзор каталогов dir (0.13): он, как netrw,
-- рисует листинг на VimEnter и вдобавок очищает augroup FileExplorer
vim.g.loaded_nvim_dir_plugin = 1

require("config.options")
require("config.lazy")
require("config.keymaps")
require("config.autocmds")
