-- Workflow actions for Rex.
--
-- lazygit and the editor open in a new tab, in the directory of the focused
-- pane. The tab closes when the program exits; no floating panes are used.
-- Claude Code opens in a split beside the focused pane and keeps its shell, so
-- the agent can be restarted without creating another pane.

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

rex.action{
  name = "editor_tab",
  title = "Open Editor",
  description = "Open a new tab and run $EDITOR in the focused pane's directory.",
  category = "Workflow",
  keywords = "editor nvim vim tab window",
  run = function(_)
    -- $EDITOR is read by the login shell that starts the command, so it follows
    -- whatever the shell sets (nvim here) instead of hard-coding one editor.
    local options = { command = { "sh", "-c", "exec ${EDITOR:-nvim}" } }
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

rex.action{
  name = "claude_pane",
  title = "Open Claude Code",
  description = "Open Claude Code in a split beside the focused pane.",
  category = "Workflow",
  keywords = "claude agent split pane",
  run = function(ctx)
    local options = { initial_input = "claude\r" }
    local cwd = util.current_pwd(ctx)
    if cwd ~= nil then
      options.cwd = cwd
    end

    local _, err = rex.session.new_split({
      anchor_id = ctx.block_id,
      direction = "horizontal",
      side = "after",
      ratio = 0.65,
      focus = true,
      layout = rex.layout.block{
        flavor = "com.superlogical.terminal.shell",
        label = "claude",
        options = options,
      },
    })
    if err ~= nil then
      error(err, 0)
    end
  end,
}
