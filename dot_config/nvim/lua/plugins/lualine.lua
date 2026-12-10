return {
  "nvim-lualine/lualine.nvim",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  init = function()
    -- без этого «recording @q» появляется только по таймеру lualine (раз в секунду).
    -- в RecordingLeave reg_recording() ещё возвращает регистр — обновляем на следующем тике
    vim.api.nvim_create_autocmd({ "RecordingEnter", "RecordingLeave" }, {
      group = vim.api.nvim_create_augroup("LualineRecording", {}),
      callback = function()
        vim.schedule(function()
          require("lualine").refresh()
        end)
      end,
    })
  end,
  opts = {
    -- один статусбар на всё окно: в сплитах он дублировался, а neo-tree
    -- получал третий поверх собственного winbar с Files/Buffers/Git.
    -- laststatus = 3 lualine выставляет сам, в options.lua его держать не нужно
    options = { globalstatus = true },
    sections = {
      lualine_b = {
        "branch",
        {
          "diff",
          -- без source компонент заводит свои автокоманды и считает ханки
          -- подпроцессом `git diff`; mini.diff уже посчитал то же самое в процессе
          source = function()
            local s = vim.b.minidiff_summary
            if s then
              return { added = s.add, modified = s.change, removed = s.delete }
            end
          end,
        },
        "diagnostics",
      },
      -- path = 1: относительный путь. голого имени мало там, где по дереву
      -- разложены одноимённые файлы (lua/config/*.lua, lua/plugins/*.lua)
      lualine_c = { { "filename", path = 1 } },
      -- дефолтный statusline 0.12 показывает прогресс LSP и флаг 'busy',
      -- но lualine его подменяет целиком — возвращаем оба.
      -- encoding и fileformat убраны: всегда utf-8 и unix.
      -- счётчик апдейтов оживляет молчаливый checker из config/lazy.lua
      lualine_x = {
        -- при cmdheight=0 (ui2, config/options.lua) «recording @q» больше негде увидеть
        function()
          local reg = vim.fn.reg_recording()
          return reg ~= "" and ("recording @" .. reg) or ""
        end,
        -- набираемая команда (showcmdloc = "statusline" в config/options.lua)
        "%S",
        { require("lazy.status").updates, cond = require("lazy.status").has_updates },
        function() return vim.ui.progress_status() end,
        function() return vim.bo.busy > 0 and "◐" or "" end,
        "filetype",
      },
      -- позиция в файле уже есть в lualine_z (строка:колонка) и в номерах строк
      lualine_y = {},
    },
  },
}
