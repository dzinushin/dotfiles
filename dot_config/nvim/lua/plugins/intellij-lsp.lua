-- Java/Kotlin через intellij-server (движок IDEA по LSP, pre-alpha); бандл ~380 МБ
-- скачивается при первом старте, после 30-дневного триала нужна подписка Ultimate
-- (:IntellijLspLicense login)
local jvm_markers = {
  "pom.xml",
  "build.gradle",
  "build.gradle.kts",
  "settings.gradle",
  "settings.gradle.kts",
}

return {
  "JetBrains/intellij-lsp.nvim",
  -- без ft = { "java", "kotlin" }: импорт проекта стартует до открытия первого файла.
  -- вместо этого — только когда рабочий каталог внутри JVM-проекта: иначе сервер (и его
  -- скачивание) поднимается в любом каталоге.
  -- не cond: lazy проверяет его один раз на старте, и :cd в проект из открытого nvim
  -- (даже с ZR) плагин не подгружал. setup() после VimEnter плагин поддерживает сам:
  -- сразу проверяет cwd и стартует импорт
  lazy = true,
  init = function()
    vim.api.nvim_create_autocmd({ "VimEnter", "DirChanged" }, {
      group = vim.api.nvim_create_augroup("IntellijLspLoad", {}),
      callback = function()
        if vim.fs.root(vim.uv.cwd(), jvm_markers) then
          require("lazy").load({ plugins = { "intellij-lsp.nvim" } })
          -- плагин загружен, дальше за каталогами следит он сам
          return true
        end
      end,
    })
  end,
  dependencies = { "mfussenegger/nvim-dap" }, -- только для run/debug
  opts = {
    -- JDK для анализа проектов без своего toolchain, не для запуска сервера
    default_sdk = vim.fn.expand("~/.sdkman/candidates/java/current"),
    -- accept_eula не выставлен: при первом старте спросит один раз и запомнит
    region = "europe",
    data_sharing = "none",
  },
}
