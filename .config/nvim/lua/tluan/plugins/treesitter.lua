local TS = require("nvim-treesitter")

TS.install({
  "bash", "c", "css", "diff", "dockerfile", "gitignore", "go", "gomod", "gosum", "gowork",
  "graphql", "html", "http", "java", "javascript", "jsdoc", "json", "lua", "luadoc", "luap",
  "markdown", "markdown_inline", "printf", "python", "query", "regex", "scss", "sql", "templ",
  "toml", "tsx", "typescript", "vim", "vimdoc", "xml", "yaml",
})

vim.treesitter.language.register("markdown", "mdx")
vim.filetype.add({ extension = { mdx = "mdx" } })

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("TluanTreesitter", { clear = true }),
  callback = function(ev)
    local lang = vim.treesitter.language.get_lang(ev.match)
    if not lang or not vim.treesitter.language.add(lang) then
      return
    end
    if not vim.treesitter.highlighter.active[ev.buf] then
      vim.treesitter.start(ev.buf, lang)
    end
    vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
  end,
})

-- Rebuild parsers when nvim-treesitter itself is installed/updated
vim.api.nvim_create_autocmd("PackChanged", {
  callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if name == "nvim-treesitter" and (kind == "install" or kind == "update") then
      vim.schedule(function()
        vim.cmd("TSUpdate")
      end)
    end
  end,
})

-- Textobjects (af/if, ac/ic, aa/ia) and function motions (]f [f), as in LazyVim
require("nvim-treesitter-textobjects").setup({
  select = { lookahead = true },
  move = { set_jumps = true },
})
local select = require("nvim-treesitter-textobjects.select")
for key, query in pairs({
  af = "@function.outer",
  ["if"] = "@function.inner",
  ac = "@class.outer",
  ic = "@class.inner",
  aa = "@parameter.outer",
  ia = "@parameter.inner",
}) do
  vim.keymap.set({ "x", "o" }, key, function()
    select.select_textobject(query, "textobjects")
  end, { desc = "TS " .. query })
end
local move = require("nvim-treesitter-textobjects.move")
vim.keymap.set({ "n", "x", "o" }, "]f", function()
  move.goto_next_start("@function.outer", "textobjects")
end, { desc = "Next function start" })
vim.keymap.set({ "n", "x", "o" }, "[f", function()
  move.goto_previous_start("@function.outer", "textobjects")
end, { desc = "Prev function start" })
vim.keymap.set({ "n", "x", "o" }, "]a", function()
  move.goto_next_start("@parameter.inner", "textobjects")
end, { desc = "Next parameter" })
vim.keymap.set({ "n", "x", "o" }, "[a", function()
  move.goto_previous_start("@parameter.inner", "textobjects")
end, { desc = "Prev parameter" })

require("treesitter-context").setup({ mode = "cursor", max_lines = 3 })
Snacks.toggle({
  name = "Treesitter Context",
  get = function()
    return require("treesitter-context").enabled()
  end,
  set = function(state)
    require("treesitter-context")[state and "enable" or "disable"]()
  end,
}):map("<leader>ut")

require("nvim-ts-autotag").setup()
