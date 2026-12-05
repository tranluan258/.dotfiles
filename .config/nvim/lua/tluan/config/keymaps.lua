-- Plugin-independent keymaps. Your existing bindings are kept as-is;
-- a few LazyVim defaults you relied on are re-created at the bottom.
local keymap = vim.keymap

-- Search results centred
keymap.set("n", "n", "nzzzv", { desc = "Next search result" })
keymap.set("n", "N", "Nzzzv", { desc = "Prev search result" })

-- Select all
keymap.set("n", "<C-a>", "ggVG", { desc = "Select all" })

-- Scroll centred
keymap.set("n", "<C-d>", "<C-d>zz", { desc = "Scroll down" })
keymap.set("n", "<C-u>", "<C-u>zz", { desc = "Scroll up" })

-- Registers
keymap.set({ "n", "v" }, "<leader>p", '"_dP', { desc = "Paste without overwriting register" })
keymap.set({ "n", "v" }, "<leader>y", [["+y]], { desc = "Yank to clipboard" })
keymap.set("n", "<leader>Y", [["+Y]], { desc = "Yank line to clipboard" })
keymap.set("n", "x", '"_x')

-- Insert mode escape
keymap.set("i", "<C-c>", "<Esc>", { desc = "Exit insert mode" })
keymap.set("i", "jk", "<Esc>", { desc = "Exit insert mode" })

-- Search highlight
keymap.set("n", "<leader>nh", "<cmd>nohl<CR>", { desc = "Clear search highlights" })
keymap.set({ "i", "n" }, "<Esc>", "<cmd>noh<CR><Esc>", { desc = "Escape and clear hlsearch" })

-- Move selected lines
keymap.set("v", "J", ":m '>+1<CR>gv=gv", { desc = "Move line down", silent = true })
keymap.set("v", "K", ":m '<-2<CR>gv=gv", { desc = "Move line up", silent = true })
keymap.set("v", "<", "<gv")
keymap.set("v", ">", ">gv")

-- Increment / decrement
keymap.set("n", "<leader>+", "<C-a>", { desc = "Increment number" })
keymap.set("n", "<leader>-", "<C-x>", { desc = "Decrement number" })

-- Windows (splits)
keymap.set("n", "<leader>sv", "<C-w>v", { desc = "Split window vertically" })
keymap.set("n", "<leader>sh", "<C-w>s", { desc = "Split window horizontally" })
keymap.set("n", "<leader>se", "<C-w>=", { desc = "Make splits equal size" })
keymap.set("n", "<leader>sx", "<cmd>close<CR>", { desc = "Close current split" })
keymap.set("n", "<C-h>", "<C-w>h", { desc = "Window left", silent = true })
keymap.set("n", "<C-j>", "<C-w>j", { desc = "Window down", silent = true })
keymap.set("n", "<C-k>", "<C-w>k", { desc = "Window up", silent = true })
keymap.set("n", "<C-l>", "<C-w>l", { desc = "Window right", silent = true })
keymap.set("n", "<C-Up>", "<cmd>resize +2<CR>", { desc = "Increase window height" })
keymap.set("n", "<C-Down>", "<cmd>resize -2<CR>", { desc = "Decrease window height" })
keymap.set("n", "<C-Left>", "<cmd>vertical resize -2<CR>", { desc = "Decrease window width" })
keymap.set("n", "<C-Right>", "<cmd>vertical resize +2<CR>", { desc = "Increase window width" })

-- Tabs
keymap.set("n", "<leader>to", "<cmd>tabnew<CR>", { desc = "Open new tab" })
keymap.set("n", "<leader>tx", "<cmd>tabclose<CR>", { desc = "Close current tab" })
keymap.set("n", "<leader>tn", "<cmd>tabn<CR>", { desc = "Next tab" })
keymap.set("n", "<leader>tp", "<cmd>tabp<CR>", { desc = "Previous tab" })
keymap.set("n", "<leader>tf", "<cmd>tabnew %<CR>", { desc = "Open buffer in new tab" })

-- Buffers (LazyVim defaults)
keymap.set("n", "<S-h>", "<cmd>bprevious<CR>", { desc = "Prev buffer" })
keymap.set("n", "<S-l>", "<cmd>bnext<CR>", { desc = "Next buffer" })
keymap.set("n", "<leader>bb", "<cmd>e #<CR>", { desc = "Switch to other buffer" })
keymap.set("n", "<leader>`", "<cmd>e #<CR>", { desc = "Switch to other buffer" })

-- Save
keymap.set("n", "<leader>uf", "<cmd>noautocmd w!<CR>", { desc = "Save file without formatting" })
keymap.set({ "i", "x", "n", "s" }, "<C-s>", "<cmd>w<CR><Esc>", { desc = "Save file" })

-- Quit
keymap.set("n", "<leader>qq", "<cmd>qa<CR>", { desc = "Quit all" })

-- Diagnostics (LazyVim defaults)
local function diagnostic_jump(count, severity)
  return function()
    vim.diagnostic.jump({ count = count, float = true, severity = severity and vim.diagnostic.severity[severity] })
  end
end
keymap.set("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Line diagnostics" })
keymap.set("n", "]d", diagnostic_jump(1), { desc = "Next diagnostic" })
keymap.set("n", "[d", diagnostic_jump(-1), { desc = "Prev diagnostic" })
keymap.set("n", "]e", diagnostic_jump(1, "ERROR"), { desc = "Next error" })
keymap.set("n", "[e", diagnostic_jump(-1, "ERROR"), { desc = "Prev error" })
keymap.set("n", "]w", diagnostic_jump(1, "WARN"), { desc = "Next warning" })
keymap.set("n", "[w", diagnostic_jump(-1, "WARN"), { desc = "Prev warning" })

-- From craftzdog: path yanking, codeblock copy, buffer cleanup
keymap.set("n", "<leader>yf", function()
  Tluan.editor.yank_relative_path_with_line()
end, { desc = "Yank relative path:line" })
keymap.set("n", "<leader>yp", function()
  Tluan.editor.yank_absolute_path_with_line()
end, { desc = "Yank absolute path:line" })
keymap.set("v", "<leader>cc", ":<C-u>lua Tluan.editor.copy_as_codeblock()<CR>", { desc = "Copy as codeblock" })
keymap.set("n", "<leader>j", function()
  Tluan.editor.open_package_json()
end, { desc = "Open package.json (float)" })
keymap.set("n", "<leader>bD", function()
  Tluan.editor.delete_hidden_buffers()
end, { desc = "Delete hidden buffers" })
