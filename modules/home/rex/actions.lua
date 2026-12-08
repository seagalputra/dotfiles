-- Workflow action for Rex.
--
-- lazygit opens in a new tab, in the directory of the focused pane. The tab
-- closes when lazygit exits; no floating panes are used.

local util = require("util")

rex.action{
  name = "lazygit_tab",
  title = "Open lazygit",
  description = "Open a new tab and run lazygit in the focused pane's directory.",
  category = "Workflow",
  keywords = "lazygit git tab window",
  run = function(_)
    local options = { command = { "lazygit" } }
    local cwd = util.current_pwd()
    if cwd ~= nil then
      options.cwd = cwd
    end

    local _, err = rex.session.new_window({
      layout = rex.layout.block{
        flavor = "com.superlogical.terminal.shell",
        options = options,
      },
      focus = true,
    })
    if err ~= nil then
      error(err, 0)
    end
  end,
}
