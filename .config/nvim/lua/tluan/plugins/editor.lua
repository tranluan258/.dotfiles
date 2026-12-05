-- Completion (your previous keymap preset + craftzdog's cmdline completion)
require("blink.cmp").setup({
  snippets = { preset = "default" },
  appearance = {
    nerd_font_variant = "mono",
    kind_icons = Tluan.icons.kinds,
  },
  keymap = {
    preset = "default",
    ["<Up>"] = { "select_prev", "fallback" },
    ["<Down>"] = { "select_next", "fallback" },
    ["<C-space>"] = {
      function(cmp)
        cmp.show({ providers = { "lsp", "buffer", "snippets", "path" } })
      end,
    },
    ["<CR>"] = {
      function(cmp)
        if cmp.snippet_active() then
          return cmp.accept()
        else
          return cmp.select_and_accept()
        end
      end,
      "snippet_forward",
      "fallback",
    },
  },
  completion = {
    accept = { auto_brackets = { enabled = true } },
    menu = {
      border = "single",
      scrollbar = true,
      draw = {
        treesitter = { "lsp" },
        columns = { { "kind_icon" }, { "label", "label_description", gap = 1 } },
      },
    },
    documentation = {
      auto_show = true,
      auto_show_delay_ms = 200,
      window = { border = "padded", max_width = 60, max_height = 20 },
    },
    ghost_text = { enabled = false },
  },
  sources = {
    default = { "lsp", "path", "snippets", "buffer" },
  },
  cmdline = {
    enabled = true,
    keymap = {
      preset = "cmdline",
      ["<Right>"] = false,
      ["<Left>"] = false,
    },
    completion = {
      list = { selection = { preselect = false } },
      menu = {
        auto_show = function()
          return vim.fn.getcmdtype() == ":"
        end,
      },
      ghost_text = { enabled = true },
    },
  },
})

require("mini.pairs").setup({
  modes = { insert = true, command = true, terminal = false },
})

require("mini.diff").setup({
  view = {
    style = "sign",
    signs = { add = "", change = "", delete = "" }, -- gitsigns owns the sign column
  },
  mappings = { goto_next = "", goto_prev = "" }, -- ]h [h come from gitsigns
})

require("todo-comments").setup()
require("gitsigns").setup()
require("gitlinker").setup()
require("flash").setup()
require("grug-far").setup({ headerMaxWidth = 80 })

-- Formatting (format on save; <leader>uF or :ToggleFormatter per buffer)
local web = { "prettierd", "prettier", stop_after_first = true }
require("conform").setup({
  default_format_opts = {
    timeout_ms = 3000,
    async = false,
    quiet = false,
    lsp_format = "fallback",
  },
  formatters_by_ft = {
    javascript = web,
    typescript = web,
    javascriptreact = web,
    typescriptreact = web,
    json = web,
    jsonc = web,
    css = web,
    scss = web,
    less = web,
    html = web,
    markdown = web,
    ["markdown.mdx"] = web,
    yaml = web,
    graphql = web,
    lua = { "stylua" },
    sh = { "shfmt" },
    go = { "goimports", "gofumpt" },
    java = { "google-java-format" },
  },
  formatters = {
    -- IntelliJ google-java-format plugin, "AOSP" style (4-space indent).
    -- Java is never formatted on save (see plugins/java.lua); <leader>cf formats the file,
    -- or only the selected lines in visual mode, so diffs stay small.
    ["google-java-format"] = {
      args = { "--aosp", "-" },
      range_args = function(_, ctx)
        return { "--aosp", "--lines", ctx.range.start[1] .. ":" .. ctx.range["end"][1], "-" }
      end,
    },
  },
  format_on_save = function(bufnr)
    if vim.b[bufnr].disable_autoformat then
      return
    end
    return { timeout_ms = 500, lsp_format = "fallback" }
  end,
})

-- Inline colour previews
vim.lsp.document_color.enable(false)
require("nvim-highlight-colors").setup({
  render = "background",
  enable_tailwind = true,
})
