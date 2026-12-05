-- Plugin keymaps. Your previous bindings are kept; craftzdog extras added where they don't clash.
local map = function(entries)
  for _, e in ipairs(entries) do
    vim.keymap.set(e.mode or "n", e[1], e[2], {
      desc = e.desc,
      silent = e.silent ~= false,
      nowait = e.nowait,
      expr = e.expr,
    })
  end
end

-- stylua: ignore start

-- Snacks: top level / find
map({
  { "<leader><space>", function() Snacks.picker.smart() end, desc = "Smart Find Files" },
  { "<leader>,", function() Snacks.picker.buffers() end, desc = "Buffers" },
  { "\\\\", function() Snacks.picker.buffers() end, desc = "Buffers" },
  { "<leader>/", function() Snacks.picker.grep() end, desc = "Grep" },
  { "<leader>:", function() Snacks.picker.command_history() end, desc = "Command History" },
  { "<leader>n", function() Snacks.notifier.show_history() end, desc = "Notification History" },
  { "<leader>e", function() Snacks.explorer() end, desc = "File Explorer" },
  { "<leader>.", function() Snacks.scratch() end, desc = "Toggle Scratch Buffer" },
  { "<leader>S", function() Snacks.scratch.select() end, desc = "Select Scratch Buffer" },
  { "<leader>z", function() Snacks.zen() end, desc = "Toggle Zen Mode" },
  { "<leader>Z", function() Snacks.zen.zoom() end, desc = "Toggle Zoom" },
  { "<leader>un", function() Snacks.notifier.hide() end, desc = "Dismiss All Notifications" },
  { "<leader>bd", function() Snacks.bufdelete() end, desc = "Delete Buffer" },
  { "<leader>bo", function() Snacks.bufdelete.other() end, desc = "Delete Other Buffers" },
  { "<leader>cR", function() Snacks.rename.rename_file() end, desc = "Rename File" },
  { "<c-/>", function() Snacks.terminal() end, desc = "Toggle Terminal", mode = { "n", "t" } },
  { "<c-_>", function() Snacks.terminal() end, desc = "which_key_ignore", mode = { "n", "t" } },
  { "]]", function() Snacks.words.jump(vim.v.count1) end, desc = "Next Reference", mode = { "n", "t" } },
  { "[[", function() Snacks.words.jump(-vim.v.count1) end, desc = "Prev Reference", mode = { "n", "t" } },
  { "<leader>fc", function() Snacks.picker.files({ cwd = vim.fn.stdpath("config") }) end, desc = "Find Config File" },
  { "<leader>ff", function() Snacks.picker.files() end, desc = "Find Files" },
  { "<leader>fg", function() Snacks.picker.git_files() end, desc = "Find Git Files" },
  { "<leader>fp", function() Snacks.picker.projects() end, desc = "Projects" },
  { "<leader>fr", function() Snacks.picker.recent() end, desc = "Recent" },
  { "<leader>fh", function() Snacks.picker.help() end, desc = "Help Pages" },
})

-- Snacks: git
map({
  { "<leader>gg", function() require("tluan.utils.lazygit").open() end, desc = "Lazygit" },
  { "<leader>gb", function() Snacks.picker.git_branches() end, desc = "Git Branches" },
  { "<leader>gB", function() Snacks.gitbrowse() end, desc = "Git Browse", mode = { "n", "v" } },
  { "<leader>gl", function() Snacks.picker.git_log() end, desc = "Git Log" },
  { "<leader>gL", function() Snacks.picker.git_log_line() end, desc = "Git Log Line" },
  { "<leader>gf", function() Snacks.picker.git_log_file() end, desc = "Git Log File" },
  { "<leader>gs", function() Snacks.picker.git_status() end, desc = "Git Status" },
  { "<leader>gS", function() Snacks.picker.git_stash() end, desc = "Git Stash" },
  { "<leader>gd", function() Snacks.picker.git_diff() end, desc = "Git Diff (Hunks)" },
  { "<leader>gD", function() require("mini.diff").toggle_overlay() end, desc = "Toggle Diff Overlay" },
  { "<leader>gy", "<cmd>GitLink<cr>", desc = "Copy Git Permalink", mode = { "n", "v" } },
})

-- Snacks: search
map({
  { "<leader>sg", function() Snacks.picker.grep() end, desc = "Grep" },
  { "<leader>sB", function() Snacks.picker.grep_buffers() end, desc = "Grep Open Buffers" },
  { "<leader>sw", function() Snacks.picker.grep_word() end, desc = "Visual selection or word", mode = { "n", "x" } },
  { '<leader>s"', function() Snacks.picker.registers() end, desc = "Registers" },
  { "<leader>s/", function() Snacks.picker.search_history() end, desc = "Search History" },
  { "<leader>sa", function() Snacks.picker.autocmds() end, desc = "Autocmds" },
  { "<leader>sb", function() Snacks.picker.lines() end, desc = "Buffer Lines" },
  { "<leader>sc", function() Snacks.picker.command_history() end, desc = "Command History" },
  { "<leader>sC", function() Snacks.picker.commands() end, desc = "Commands" },
  { "<leader>sd", function() Snacks.picker.diagnostics() end, desc = "Diagnostics" },
  { "<leader>sD", function() Snacks.picker.diagnostics_buffer() end, desc = "Buffer Diagnostics" },
  { "<leader>sH", function() Snacks.picker.highlights() end, desc = "Highlights" },
  { "<leader>si", function() Snacks.picker.icons() end, desc = "Icons" },
  { "<leader>sj", function() Snacks.picker.jumps() end, desc = "Jumps" },
  { "<leader>sk", function() Snacks.picker.keymaps() end, desc = "Keymaps" },
  { "<leader>sl", function() Snacks.picker.loclist() end, desc = "Location List" },
  { "<leader>sm", function() Snacks.picker.marks() end, desc = "Marks" },
  { "<leader>sM", function() Snacks.picker.man() end, desc = "Man Pages" },
  { "<leader>sn", function() Snacks.picker.notifications() end, desc = "Notifications" },
  { "<leader>sq", function() Snacks.picker.qflist() end, desc = "Quickfix List" },
  { "<leader>sR", function() Snacks.picker.resume() end, desc = "Resume" },
  { "<leader>su", function() Snacks.picker.undo() end, desc = "Undo History" },
  { "<leader>ss", function() Snacks.picker.lsp_symbols() end, desc = "LSP Symbols" },
  { "<leader>sS", function() Snacks.picker.lsp_workspace_symbols() end, desc = "LSP Workspace Symbols" },
  { "<leader>st", function() Snacks.picker.todo_comments() end, desc = "Todo" },
  { "<leader>sr", function() require("grug-far").open() end, desc = "Search and Replace", mode = { "n", "v" } },
  { "<leader>uC", function() Snacks.picker.colorschemes() end, desc = "Colorschemes" },
})

-- LSP
map({
  { "gd", function() Snacks.picker.lsp_definitions() end, desc = "Goto Definition" },
  { "gD", function() Snacks.picker.lsp_declarations() end, desc = "Goto Declaration" },
  { "gr", function() Snacks.picker.lsp_references() end, nowait = true, desc = "References" },
  { "gI", function() Snacks.picker.lsp_implementations() end, desc = "Goto Implementation" },
  { "gy", function() Snacks.picker.lsp_type_definitions() end, desc = "Goto T[y]pe Definition" },
  { "K", function() vim.lsp.buf.hover() end, desc = "Hover" },
  { "gK", function() vim.lsp.buf.signature_help() end, desc = "Signature Help" },
  { "<c-k>", function() vim.lsp.buf.signature_help() end, desc = "Signature Help", mode = "i" },
  { "<leader>ca", vim.lsp.buf.code_action, desc = "Code Action", mode = { "n", "x" } },
  { "<leader>cr", vim.lsp.buf.rename, desc = "Rename" },
  { "<leader>cf", function() require("conform").format() end, desc = "Format", mode = { "n", "x" } },
  { "<leader>cl", function() Snacks.picker.lsp_config() end, desc = "Lsp Info" },
  { "<leader>cs", "<cmd>Trouble symbols toggle<cr>", desc = "Symbols (Trouble)" },
})

-- Trouble
map({
  { "<leader>xx", "<cmd>Trouble diagnostics toggle<cr>", desc = "Diagnostics (Trouble)" },
  { "<leader>xX", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", desc = "Buffer Diagnostics (Trouble)" },
  { "<leader>xL", "<cmd>Trouble loclist toggle<cr>", desc = "Location List (Trouble)" },
  { "<leader>xQ", "<cmd>Trouble qflist toggle<cr>", desc = "Quickfix List (Trouble)" },
  { "<leader>xt", "<cmd>Trouble todo toggle<cr>", desc = "Todo (Trouble)" },
  { "]t", function() require("todo-comments").jump_next() end, desc = "Next Todo" },
  { "[t", function() require("todo-comments").jump_prev() end, desc = "Prev Todo" },
})

-- Gitsigns (LazyVim layout) + craftzdog's "open blamed commit"
local gs = function(fn, ...)
  local args = { ... }
  return function() require("gitsigns")[fn](unpack(args)) end
end
map({
  { "]h", function() if vim.wo.diff then vim.cmd.normal({ "]c", bang = true }) else require("gitsigns").nav_hunk("next") end end, desc = "Next Hunk" },
  { "[h", function() if vim.wo.diff then vim.cmd.normal({ "[c", bang = true }) else require("gitsigns").nav_hunk("prev") end end, desc = "Prev Hunk" },
  { "<leader>ghs", gs("stage_hunk"), desc = "Stage Hunk", mode = { "n", "x" } },
  { "<leader>ghr", gs("reset_hunk"), desc = "Reset Hunk", mode = { "n", "x" } },
  { "<leader>ghS", gs("stage_buffer"), desc = "Stage Buffer" },
  { "<leader>ghR", gs("reset_buffer"), desc = "Reset Buffer" },
  { "<leader>ghp", gs("preview_hunk_inline"), desc = "Preview Hunk Inline" },
  { "<leader>ghb", gs("blame_line", { full = true }), desc = "Blame Line" },
  { "<leader>ghB", gs("blame"), desc = "Blame Buffer" },
  { "<leader>ghd", gs("diffthis"), desc = "Diff This" },
  { "ih", ":<C-u>Gitsigns select_hunk<CR>", desc = "Select Hunk", mode = { "o", "x" } },
  {
    "<leader>go",
    function()
      local async = require("gitsigns.async")
      local cache = require("gitsigns.cache").cache
      async.run(function()
        local bufnr = vim.api.nvim_get_current_buf()
        local lnum = vim.api.nvim_win_get_cursor(0)[1]
        local bcache = cache[bufnr]
        if not bcache then return end
        bcache:get_blame(lnum)
        local info = bcache.blame and bcache.blame.entries and bcache.blame.entries[lnum]
        if not info then return end
        if tonumber("0x" .. info.commit.sha:sub(1, 8)) == 0 then
          vim.notify("Line not committed yet", vim.log.levels.WARN)
          return
        end
        vim.cmd.tabnew()
        require("gitsigns.actions.diffthis").show(bufnr, info.commit.sha, info.filename)
        async.schedule()
        pcall(vim.api.nvim_win_set_cursor, 0, { info.orig_lnum or lnum, 0 })
      end)
    end,
    desc = "Open file at blamed commit",
  },
})

-- CodeDiff (craftzdog)
map({
  { "<leader>dv", "<cmd>CodeDiff<cr>", desc = "Toggle CodeDiff" },
  { "<leader>dh", "<cmd>CodeDiff history %<cr>", desc = "File history (current file)" },
  { "<leader>dH", "<cmd>CodeDiff history<cr>", desc = "File history (repo)" },
})

-- Flash (LazyVim defaults)
map({
  { "s", function() require("flash").jump() end, desc = "Flash", mode = { "n", "x", "o" } },
  { "S", function() require("flash").treesitter() end, desc = "Flash Treesitter", mode = { "n", "x", "o" } },
  { "r", function() require("flash").remote() end, desc = "Remote Flash", mode = "o" },
  { "R", function() require("flash").treesitter_search() end, desc = "Treesitter Search", mode = { "o", "x" } },
  { "<c-s>", function() require("flash").toggle() end, desc = "Toggle Flash Search", mode = "c" },
})

-- Oil
map({
  { "-", "<cmd>Oil<cr>", desc = "Open parent directory" },
  { "<leader>fb", function() require("oil").toggle_float() end, desc = "Oil (float)" },
  { "<leader>fo", function() require("oil").open_float(nil, { preview = {} }) end, desc = "Oil (float + preview)" },
})

-- Harpoon
local harpoon = function() return require("harpoon") end
map({
  { "<leader>a", function() harpoon():list():add() end, desc = "Harpoon File" },
  { "<C-e>", function() harpoon().ui:toggle_quick_menu(harpoon():list(), { ui_width_ratio = 0.9 }) end, desc = "Harpoon Quick Menu" },
})
for i = 1, 5 do
  map({ { "<leader>" .. i, function() harpoon():list():select(i) end, desc = "Harpoon to File " .. i } })
end

-- Sessions (persistence)
map({
  { "<leader>qs", function() require("persistence").load() end, desc = "Restore Session" },
  { "<leader>qS", function() require("persistence").select() end, desc = "Select Session" },
  { "<leader>ql", function() require("persistence").load({ last = true }) end, desc = "Restore Last Session" },
  { "<leader>qd", function() require("persistence").stop() end, desc = "Don't Save Current Session" },
})

-- Neotest (<leader>to/tn/tp/tx/tf stay as tab maps, so output is <leader>tO)
local nt = function() return require("neotest") end
map({
  { "<leader>tt", function() nt().run.run(vim.fn.expand("%")) end, desc = "Run File" },
  { "<leader>tT", function() nt().run.run(vim.uv.cwd()) end, desc = "Run All Test Files" },
  { "<leader>tr", function() nt().run.run() end, desc = "Run Nearest" },
  { "<leader>tl", function() nt().run.run_last() end, desc = "Run Last" },
  { "<leader>ts", function() nt().summary.toggle() end, desc = "Toggle Summary" },
  { "<leader>tO", function() nt().output.open({ enter = true, auto_close = true }) end, desc = "Show Output" },
  { "<leader>tP", function() nt().output_panel.toggle() end, desc = "Toggle Output Panel" },
  { "<leader>tS", function() nt().run.stop() end, desc = "Stop" },
  { "<leader>tw", function() nt().watch.toggle(vim.fn.expand("%")) end, desc = "Toggle Watch" },
})

-- Neovim news (yours)
map({
  {
    "<leader>N",
    function()
      Snacks.win({
        file = vim.api.nvim_get_runtime_file("doc/news.txt", false)[1],
        width = 0.6,
        height = 0.6,
        wo = { spell = false, wrap = false, signcolumn = "yes", statuscolumn = " ", conceallevel = 3 },
      })
    end,
    desc = "Neovim News",
  },
})
-- stylua: ignore end
