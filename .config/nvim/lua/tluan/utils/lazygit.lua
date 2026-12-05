local M = {}

--- Window lazygit was launched from. Files opened from inside lazygit (`e`)
--- are edited here instead of a new tab. Paired with `os.edit` in plugins/ui.lua.
local origin_win = nil

function M.open()
  origin_win = vim.api.nvim_get_current_win()
  Snacks.lazygit()
end

function M.focus_origin()
  if origin_win and vim.api.nvim_win_is_valid(origin_win) then
    pcall(vim.api.nvim_set_current_win, origin_win)
  end
end

local nvim_server = 'nvim --server "$NVIM"'
local focus_launch_pane = nvim_server
  .. [[ --remote-send '<Cmd>lua require("tluan.utils.lazygit").focus_origin()<CR>']]

--- Builds a lazygit `os.edit` / `os.editAtLine` command (POSIX sh syntax, so it
--- works whether lazygit runs it via sh, bash or zsh).
--- @param opts? { at_line?: boolean }
--- @return string
function M.edit_command(opts)
  local at_line = opts and opts.at_line
  local outside_neovim = at_line and "nvim +{{line}} -- {{filename}}" or "nvim -- {{filename}}"
  local inside_neovim = {
    nvim_server .. ' --remote-send "q"',
    focus_launch_pane,
    nvim_server .. " --remote {{filename}}",
  }
  if at_line then
    inside_neovim[#inside_neovim + 1] = nvim_server .. ' --remote-send ":{{line}}<CR>"'
  end
  return ('if [ -z "$NVIM" ]; then %s; else %s; fi'):format(outside_neovim, table.concat(inside_neovim, "; "))
end

return M
