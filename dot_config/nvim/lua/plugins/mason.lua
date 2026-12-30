-- репозиторий mason переехал: williamboman/* -> mason-org/* (mason 2.x)
return {
  {
    "mason-org/mason.nvim",
    opts = {},
  },
  {
    "mason-org/mason-lspconfig.nvim",
    dependencies = {
      "mason-org/mason.nvim",
      "neovim/nvim-lspconfig",
    },
    opts = {
      -- набор под то, что реально правится в nvim (по v:oldfiles — markdown,
      -- shell, dotfiles и конфиги); Java и Kotlin обслуживает intellij-lsp
      -- (plugins/intellij-lsp.lua), он ставит свой сервер сам.
      -- marksman  — переходы по [[wiki-ссылкам]], поиск битых ссылок, аутлайн заголовков
      -- bashls    — подхватывает shellcheck из PATH и показывает его диагностику
      -- yamlls    — валидация по схемам (docker-compose, GitHub Actions, k8s)
      -- jsonls    — валидация по схемам SchemaStore (см. plugins/lsp.lua)
      ensure_installed = {
        "lua_ls",
        "marksman",
        "bashls",
        "yamlls",
        "jsonls",
        "taplo",
      },
      -- mason-lspconfig 2.x сам поднимает установленные серверы через vim.lsp.enable
      automatic_enable = true,
    },
  },
}
