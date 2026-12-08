-- Workflow actions for Rex.
--
-- Claude, opencode and lazygit open in a new split pane. The split is 50/50
-- and follows the same best-fit idea as Rex's Cmd+Enter: split the longer
-- side. A pane closes when its program exits; no floating panes are used.

local function current_pwd()
  local result = rex.block.call("com.superlogical.terminal", "pwd")
  if type(result) ~= "table" or type(result.pwd) ~= "string" then
    return nil
  end

  local path = result.pwd
  if path:sub(1, 7) == "file://" then
    path = path:sub(8)
    path = path:gsub("%%(%x%x)", function(hex)
      return string.char(tonumber(hex, 16))
    end)
  end

  if path == "" then
    return nil
  end
  return path
end

local function auto_direction()
  local size = rex.block.call("com.superlogical.terminal", "size")
  if type(size) ~= "table" or not size.columns or not size.rows then
    return "horizontal"
  end

  local width = size.columns * (size.cell_width_px or 1)
  local height = size.rows * (size.cell_height_px or 1)
  if height > width then
    return "vertical"
  end
  return "horizontal"
end

-- nvim writes Claude's SSE port here; claude_pane reads it for the focused
-- Neovim pane. The local Rex server runs on this Mac, so rex.exec sees it.
local function claude_port(block_id)
  if block_id == nil then
    return nil
  end

  local name = block_id:gsub(":", "_")
  local command = 'cat "$HOME/.cache/rex/claude-port/' .. name .. '.port" 2>/dev/null'
  local result = rex.exec({ "sh", "-c", command }, {
    stderr = false,
    timeout = 2,
  })
  if result == nil or not result.ok then
    return nil
  end

  local port = result.stdout:gsub("%s+$", "")
  if port:match("^%d+$") then
    return port
  end
  return nil
end

local function open_pane(ctx, command)
  local options = { command = command }
  local cwd = current_pwd()
  if cwd ~= nil then
    options.cwd = cwd
  end

  local args = {
    direction = auto_direction(),
    side = "after",
    ratio = 0.5,
    layout = rex.layout.block{
      flavor = "com.superlogical.terminal.shell",
      options = options,
    },
    focus = true,
  }
  if ctx ~= nil and ctx.block_id ~= nil then
    args.anchor_id = ctx.block_id
  end

  local _, err = rex.session.new_split(args)
  if err ~= nil then
    error(err, 0)
  end
end

rex.action{
  name = "claude_pane",
  title = "Open Claude in a Pane",
  description = "Split the focused pane and run Claude Code there.",
  category = "Workflow",
  keywords = "claude agent ai pane split",
  run = function(ctx)
    local port = claude_port(ctx.block_id)
    local command = { "claude" }
    if port ~= nil then
      command = { "env", "CLAUDE_CODE_SSE_PORT=" .. port, "claude" }
    end
    open_pane(ctx, command)
  end,
}

rex.action{
  name = "opencode_pane",
  title = "Open opencode in a Pane",
  description = "Split the focused pane and run opencode there.",
  category = "Workflow",
  keywords = "opencode agent ai pane split",
  run = function(ctx)
    open_pane(ctx, { "opencode" })
  end,
}

rex.action{
  name = "lazygit_pane",
  title = "Open lazygit in a Pane",
  description = "Split the focused pane and run lazygit there.",
  category = "Workflow",
  keywords = "lazygit git pane split",
  run = function(ctx)
    open_pane(ctx, { "lazygit" })
  end,
}
