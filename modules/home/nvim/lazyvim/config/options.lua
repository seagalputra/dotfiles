-- Runs after LazyVim's own defaults (lua/lazyvim/config/options.lua).
vim.opt.wrap = true
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.softtabstop = 4

-- Sessions are manual only: save/restore/delete from keymaps (plugins/session.lua).
vim.opt.sessionoptions = "blank,buffers,curdir,folds,help,tabpages,winsize,winpos,terminal,localoptions"

-- Over SSH the clipboard goes through the terminal (OSC 52), so yanks reach the Mac.
-- tmux (which owns its clipboard) keeps its own provider.
if vim.env.SSH_CONNECTION ~= nil and vim.env.TMUX == nil then
  local osc52 = require("vim.ui.clipboard.osc52")
  vim.g.clipboard = {
    name = "OSC 52",
    copy = {
      ["+"] = osc52.copy("+"),
      ["*"] = osc52.copy("*"),
    },
    paste = {
      ["+"] = osc52.paste("+"),
      ["*"] = osc52.paste("*"),
    },
  }
end
