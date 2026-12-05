vim.api.nvim_create_user_command("ToggleFormatter", function()
  Tluan.editor.toggle_formatter()
end, { desc = "Toggle format-on-save for current buffer" })
