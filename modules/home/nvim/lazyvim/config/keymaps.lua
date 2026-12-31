-- Custom keymaps ported from the nixvim config. LazyVim already maps the common
-- ones (<leader>ff, <leader>/, <leader>fb, <leader>fr, <leader>e, <leader>bd,
-- <leader>cf, <leader>gg, <C-h/j/k/l>, <leader>ac... for Claude, etc.).
local map = vim.keymap.set

-- Code navigation and diagnostics
map("n", "<leader>cD", function()
  Snacks.picker.diagnostics()
end, { desc = "Workspace diagnostics" })
map("n", "<leader>cb", function()
  Snacks.picker.diagnostics_buffer()
end, { desc = "Buffer diagnostics" })
map("n", "<leader>ch", function()
  local bufnr = vim.api.nvim_get_current_buf()
  local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr })
  vim.lsp.inlay_hint.enable(not enabled, { bufnr = bufnr })
end, { desc = "Toggle inlay hints" })

-- Sessions (auto-session, plugins/session.lua)
map("n", "<leader>ss", "<cmd>AutoSession save<cr>", { desc = "Save session" })
map("n", "<leader>sr", "<cmd>AutoSession restore<cr>", { desc = "Restore session" })
map("n", "<leader>sd", "<cmd>AutoSession delete<cr>", { desc = "Delete session" })
map("n", "<leader>sl", "<cmd>AutoSession search<cr>", { desc = "Search sessions" })

-- Tools: terminal and tasks (overseer's own <leader>ot is replaced by the terminal)
map("n", "<leader>ot", function()
  Snacks.terminal.toggle()
end, { desc = "Toggle terminal" })
map("n", "<leader>oT", "<cmd>OverseerToggle<cr>", { desc = "Task list" })
map("n", "<leader>oR", "<cmd>OverseerRun<cr>", { desc = "Run task" })
