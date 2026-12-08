-- Open a fresh agent with a shell and logs in a new tab.
--
-- The agent takes the left half and stays on screen while a shell and a log
-- pane stack on the right. The action uses the focused pane's project
-- directory unless `path` is passed, and asks which agent to start unless
-- `agent` is passed.

local util = require("util")

local function open_workspace(ctx, args)
  local name, agent = util.resolve_agent(args)
  if name == nil then
    return nil
  end

  local dir = util.resolve_dir(ctx, args.path)
  if dir == nil then
    error("cannot find a working directory", 0)
  end

  local result, err = rex.session.new_window{
    layout = rex.layout.horizontal(
      0.50,
      util.agent_pane(dir, agent),
      rex.layout.vertical(
        0.55,
        util.pane({ cwd = dir }, "shell"),
        util.pane({ cwd = dir }, "logs")
      )
    ),
    focus = true,
  }
  if err ~= nil then
    error(err, 0)
  end

  return {
    window_id = result.window_id,
    block_ids = result.block_ids,
    agent = name,
    cwd = dir,
  }
end

rex.action{
  name = "agent_workspace",
  title = "Open Agent Workspace",
  description = "Open a fresh agent with a shell and logs in a new tab.",
  category = "Workflow",
  keywords = "agent opencode claude workspace tab layout",
  args = { path = "string?", agent = "string?" },
  run = function(ctx, args)
    return open_workspace(ctx, args)
  end,
}
