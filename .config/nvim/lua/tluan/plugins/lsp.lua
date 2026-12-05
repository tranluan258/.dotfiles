require("mason").setup()
require("mason-tool-installer").setup({
  ensure_installed = {
    -- LSP
    "lua-language-server",
    "vtsls",
    "eslint-lsp",
    "json-lsp",
    "css-lsp",
    "tailwindcss-language-server",
    "gopls",
    "jdtls",
    -- Formatters / tools
    "stylua",
    "prettier",
    "prettierd",
    "shfmt",
    "gofumpt",
    "goimports",
    "google-java-format",
    "tree-sitter-cli", -- required by nvim-treesitter (main) to build parsers
  },
  auto_update = false,
  run_on_start = true,
})

vim.lsp.config("*", {
  capabilities = require("blink.cmp").get_lsp_capabilities({
    workspace = { fileOperations = { didRename = true, willRename = true } },
  }),
})

-- Server settings live in after/lsp/<name>.lua. jdtls is started by nvim-jdtls (plugins/java.lua).
vim.lsp.enable({
  "lua_ls",
  "vtsls",
  "eslint",
  "jsonls",
  "cssls",
  "tailwindcss",
  "gopls",
})

-- Inlay hints off by default (toggle: <leader>uh)
vim.lsp.inlay_hint.enable(false)
