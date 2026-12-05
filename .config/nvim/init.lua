-- Native vim.pack config (Neovim 0.12+), structure follows craftzdog/dotfiles-public.
if vim.loader then
  vim.loader.enable()
end

_G.Tluan = require("tluan.utils")
require("tluan.config.options")
require("tluan.config.keymaps")
require("tluan.config.autocmds")
require("tluan.config.commands")
require("tluan.config.workarounds")
require("tluan.plugins")
