require("neotest").setup({
  adapters = {
    require("neotest-jest"),
    require("neotest-golang")({ dap_go_enabled = false }),
  },
  status = { virtual_text = true },
  output = { open_on_run = true },
})
