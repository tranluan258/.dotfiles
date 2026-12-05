local icons = Tluan.icons
local lualine_utils = require("tluan.utils.lualine")
local lazygit_utils = require("tluan.utils.lazygit")

-- Colorscheme (switch to craftzdog's: require("solarized-osaka").setup({ transparent = true }) + colorscheme solarized-osaka)
require("tokyonight").setup({
  style = "moon",
  light_style = "day",
})
vim.cmd.colorscheme("tokyonight")

require("mini.icons").setup()
require("mini.icons").mock_nvim_web_devicons()

-- Custom tabline (only shown when >1 tab)
require("tluan.utils.tabline").setup()
vim.o.showtabline = 1
vim.o.tabline = "%!v:lua.require('tluan.utils.tabline').render()"

require("snacks").setup({
  bigfile = { enabled = true },
  quickfile = { enabled = true },
  image = { enabled = true },
  indent = { enabled = true },
  scroll = { enabled = false },
  notifier = { enabled = true, timeout = 3000 },
  statuscolumn = { enabled = true },
  words = { enabled = true },
  explorer = { enabled = true },
  picker = {
    enabled = true,
    sources = {
      files = { hidden = true },
      grep = { hidden = true },
    },
  },
  lazygit = {
    enabled = true,
    configure = true,
    config = {
      -- Open files picked in lazygit in the window it was launched from
      os = {
        edit = lazygit_utils.edit_command(),
        editAtLine = lazygit_utils.edit_command({ at_line = true }),
      },
    },
    theme = {
      activeBorderColor = { fg = "WarningMsg", bold = true },
    },
  },
  styles = {
    notification = { wo = { wrap = true } },
  },
  dashboard = {
    enabled = true,
    width = 60,
    preset = {
      keys = {
        { icon = " ", key = "f", desc = "Find File", action = ":lua Snacks.dashboard.pick('files')" },
        { icon = " ", key = "n", desc = "New File", action = ":ene | startinsert" },
        { icon = " ", key = "g", desc = "Find Text", action = ":lua Snacks.dashboard.pick('live_grep')" },
        { icon = " ", key = "r", desc = "Recent Files", action = ":lua Snacks.dashboard.pick('oldfiles')" },
        {
          icon = " ",
          key = "c",
          desc = "Config",
          action = ":lua Snacks.dashboard.pick('files', {cwd = vim.fn.stdpath('config')})",
        },
        { icon = " ", key = "s", desc = "Restore Session", action = ":lua require('persistence').load()" },
        { icon = "󰏗 ", key = "U", desc = "Update Plugins", action = ":lua vim.pack.update()" },
        { icon = " ", key = "q", desc = "Quit", action = ":qa" },
      },
      header = [[
                                                
    I'm just a chill guy who uses Neovim, btw.  
                                                
                          @@@ @@@@              
                          @  @@@ @              
                       @@@@ @@@@@               
                @@@@@@@   @@   @@               
        @@@@@@@      @@@ @@@    @               
      @@@@@@@@        @@  @@@    @              
      @@@@@@@@                   @              
      @@@@@@@@                   @              
      @@@@@@@@                   @              
       @@@@@@@              @   @              
         @@@@         @@@@@@@    @              
             @@@@@     @@@@     @@              
                 @@@        @@@@  @             
                @    @@@@@@@       @            
                @@             @    @           
                 @               @  @           
                @              @    @           
                 @@@@@@@@   @@@@    @           
                  @  @@@@@@     @@@@            
                  @     @@@       @@            
                   @     @        @@            
                   @     @        @@            
                   @     @        @             
                   @     @    @@   @            
                  @@@@@@@@ @      @@            
                 @    @@@@@@@@@@@@@@            
                 @      @@      @@@             
                  @@@@@   @@@@@@@               
]],
    },
    sections = {
      { section = "header", indent = 1, padding = 1 },
      { pane = 2, section = "keys", indent = 1, padding = 1, gap = 1 },
    },
  },
})

-- Debug helpers & toggles (were in your snacks init)
_G.dd = function(...)
  Snacks.debug.inspect(...)
end
_G.bt = function()
  Snacks.debug.backtrace()
end
Snacks.toggle.option("spell", { name = "Spelling" }):map("<leader>us")
Snacks.toggle.option("wrap", { name = "Wrap" }):map("<leader>uw")
Snacks.toggle.option("relativenumber", { name = "Relative Number" }):map("<leader>uL")
Snacks.toggle.diagnostics():map("<leader>ud")
Snacks.toggle.line_number():map("<leader>ul")
Snacks.toggle.option("conceallevel", { off = 0, on = vim.o.conceallevel > 0 and vim.o.conceallevel or 2 }):map("<leader>uc")
Snacks.toggle.treesitter():map("<leader>uT")
Snacks.toggle.option("background", { off = "light", on = "dark", name = "Dark Background" }):map("<leader>ub")
Snacks.toggle.inlay_hints():map("<leader>uh")
Snacks.toggle.indent():map("<leader>ug")
Snacks.toggle({
  name = "Format on Save (buffer)",
  get = function()
    return not vim.b.disable_autoformat
  end,
  set = function(state)
    vim.b.disable_autoformat = not state
  end,
}):map("<leader>uF")

require("tiny-cmdline").setup({
  position = { y = "20%" },
})

require("which-key").setup({
  preset = "helix",
  spec = {
    { "<leader>b", group = "buffer" },
    { "<leader>c", group = "code" },
    { "<leader>d", group = "diff" },
    { "<leader>f", group = "file/find" },
    { "<leader>g", group = "git" },
    { "<leader>gh", group = "hunks" },
    { "<leader>q", group = "quit/session" },
    { "<leader>s", group = "search/split" },
    { "<leader>t", group = "tab/test" },
    { "<leader>u", group = "ui/toggle" },
    { "<leader>x", group = "diagnostics/quickfix" },
    { "<leader>y", group = "yank" },
    { "[", group = "prev" },
    { "]", group = "next" },
    { "g", group = "goto" },
  },
})

require("trouble").setup()

require("lualine").setup({
  options = {
    theme = "auto",
    globalstatus = true,
    section_separators = { left = "", right = "" },
    component_separators = { left = "", right = "" },
    disabled_filetypes = { statusline = { "dashboard", "snacks_dashboard" } },
    refresh = {
      events = {
        "WinEnter",
        "BufEnter",
        "BufWritePost",
        "SessionLoadPost",
        "FileChangedShellPost",
        "VimResized",
        "Filetype",
        "CursorMoved",
        "CursorMovedI",
        "ModeChanged",
        "RecordingEnter",
        "RecordingLeave",
      },
    },
  },
  sections = {
    lualine_a = { { "mode", separator = { left = "" }, right_padding = 2 } },
    lualine_b = { "branch" },
    lualine_c = {
      lualine_utils.root_dir(),
      { "filetype", icon_only = true, separator = "", padding = { left = 1, right = 0 } },
      {
        lualine_utils.pretty_path({
          length = 0,
          relative = "cwd",
          modified_hl = "MatchParen",
          directory_hl = "",
          filename_hl = "Bold",
          modified_sign = "",
          readonly_icon = " 󰌾 ",
        }),
      },
    },
    lualine_x = {
      lualine_utils.macro_recording(),
      {
        "diagnostics",
        symbols = {
          error = icons.diagnostics.Error,
          warn = icons.diagnostics.Warn,
          info = icons.diagnostics.Info,
          hint = icons.diagnostics.Hint,
        },
      },
      {
        "diff",
        symbols = {
          added = icons.git.added,
          modified = icons.git.modified,
          removed = icons.git.removed,
        },
        source = function()
          local gitsigns = vim.b.gitsigns_status_dict
          if gitsigns then
            return { added = gitsigns.added, modified = gitsigns.changed, removed = gitsigns.removed }
          end
        end,
      },
    },
    lualine_y = { { "progress", separator = " ", padding = { left = 1, right = 1 } } },
    lualine_z = { { "location", separator = { right = "" }, left_padding = 2 } },
  },
})

require("incline").setup({
  window = {
    margin = { vertical = 0, horizontal = 1 },
    zindex = 10,
  },
  hide = { cursorline = "smart" },
  render = function(props)
    local filename = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(props.buf), ":t")
    if vim.bo[props.buf].modified then
      filename = "[+] " .. filename
    end
    local icon, hl = MiniIcons.get("file", filename)
    return { { icon, group = hl }, { " " }, { filename } }
  end,
})

require("codediff").setup({
  explorer = {
    width = 50,
    auto_open_on_cursor = true,
    view_mode = "tree",
    line_stats = { enabled = true },
  },
  diff = {
    compact = true,
    compact_context_lines = 8,
    compact_sync_folds = true,
  },
})

vim.diagnostic.config({
  underline = true,
  update_in_insert = false,
  virtual_text = { spacing = 4, source = "if_many", prefix = "●" },
  severity_sort = true,
  float = { source = "if_many" },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = icons.diagnostics.Error,
      [vim.diagnostic.severity.WARN] = icons.diagnostics.Warn,
      [vim.diagnostic.severity.HINT] = icons.diagnostics.Hint,
      [vim.diagnostic.severity.INFO] = icons.diagnostics.Info,
    },
  },
})
