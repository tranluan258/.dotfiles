-- Oil: your previous setup + craftzdog's float/preview/LSP rename handling
require("oil").setup({
  columns = { "icon" },
  keymaps = {
    ["<M-h>"] = "actions.select_split",
    ["q"] = { "actions.close", mode = "n" },
  },
  view_options = { show_hidden = true },
  skip_confirm_for_simple_edits = true,
  float = {
    border = "rounded",
    max_width = 200,
    win_options = { winblend = 0 },
  },
  preview_win = { update_on_cursor_moved = true },
  lsp_file_methods = {
    enabled = true,
    timeout_ms = 1000,
    autosave_changes = true,
  },
})

require("harpoon"):setup({
  settings = { save_on_toggle = true },
})

require("persistence").setup()
