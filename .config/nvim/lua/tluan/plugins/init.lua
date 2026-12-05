-- Plugin manager: native vim.pack (Neovim 0.12+). Lockfile: nvim-pack-lock.json
-- Update: :lua vim.pack.update()   Remove unused: :lua vim.pack.del({ "name" })
local gh = function(x)
  return "https://github.com/" .. x
end

vim.pack.add({
  -- Deps
  { src = gh("nvim-lua/plenary.nvim") },
  { src = gh("nvim-neotest/nvim-nio") },
  -- UI
  { src = gh("folke/tokyonight.nvim") },
  { src = gh("craftzdog/solarized-osaka.nvim") },
  { src = gh("nvim-mini/mini.icons") },
  { src = gh("folke/snacks.nvim") },
  { src = gh("folke/which-key.nvim") },
  { src = gh("folke/trouble.nvim") },
  { src = gh("nvim-lualine/lualine.nvim") },
  { src = gh("b0o/incline.nvim") },
  { src = gh("esmuellert/codediff.nvim") },
  { src = gh("rachartier/tiny-cmdline.nvim") },
  -- Editor
  { src = gh("stevearc/conform.nvim") },
  { src = gh("nvim-treesitter/nvim-treesitter"), version = "main" },
  { src = gh("nvim-treesitter/nvim-treesitter-textobjects"), version = "main" },
  { src = gh("nvim-treesitter/nvim-treesitter-context") },
  { src = gh("windwp/nvim-ts-autotag") },
  { src = gh("nvim-mini/mini.pairs") },
  { src = gh("nvim-mini/mini.diff") },
  { src = gh("rafamadriz/friendly-snippets") },
  { src = gh("saghen/blink.cmp"), version = vim.version.range("^1") },
  { src = gh("folke/todo-comments.nvim") },
  { src = gh("folke/flash.nvim") },
  { src = gh("MagicDuck/grug-far.nvim") },
  { src = gh("lewis6991/gitsigns.nvim") },
  { src = gh("linrongbin16/gitlinker.nvim") },
  { src = gh("brenoprata10/nvim-highlight-colors") },
  -- LSP
  { src = gh("neovim/nvim-lspconfig") },
  { src = gh("mason-org/mason.nvim") },
  { src = gh("WhoIsSethDaniel/mason-tool-installer.nvim") },
  { src = gh("b0o/SchemaStore.nvim") },
  { src = gh("mfussenegger/nvim-jdtls") },
  -- Util
  { src = gh("stevearc/oil.nvim") },
  { src = gh("ThePrimeagen/harpoon"), version = "harpoon2" },
  { src = gh("folke/persistence.nvim") },
  -- Test
  { src = gh("nvim-neotest/neotest") },
  { src = gh("nvim-neotest/neotest-jest") },
  { src = gh("fredrikaverpil/neotest-golang") },
}, { confirm = false })

-- Optional machine-local plugins (gitignored): lua/tluan/plugins/local.lua
if #vim.api.nvim_get_runtime_file("lua/tluan/plugins/local.lua", false) > 0 then
  require("tluan.plugins.local")
end

require("tluan.plugins.ui")
require("tluan.plugins.lsp") -- mason first: puts tree-sitter CLI & servers on PATH
require("tluan.plugins.treesitter")
require("tluan.plugins.editor")
require("tluan.plugins.util")
require("tluan.plugins.java")
require("tluan.plugins.test")
require("tluan.plugins.keymaps")
