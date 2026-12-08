-- Shared helpers for Rex actions and layouts.
--
-- The installed server may predate rex.exec.session. Fall back to rex.exec
-- for local sessions, where the configuration and the session share a host.

local TERMINAL = "com.superlogical.terminal.shell"

local AGENTS = {
  opencode = { command = "opencode" },
  claude = { command = "claude" },
}

local AGENT_ITEMS = {
  { id = "opencode", title = "OpenCode", icon = "terminal" },
  { id = "claude", title = "Claude Code", icon = "terminal" },
}

local function trim(text)
  return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function shell_quote(text)
  return "'" .. text:gsub("'", "'\\''") .. "'"
end

-- Keep ~ out of the quotes so the session host's shell expands it.
local function shell_path(path)
  if path == "~" then
    return "$HOME"
  end
  if path:sub(1, 2) == "~/" then
    return "$HOME" .. shell_quote(path:sub(2))
  end
  return shell_quote(path)
end

local function can_exec_on_session()
  return type(rex.exec.session) == "function"
end

local function exec_on_session(ctx, argv, options)
  local opts = options or {}
  if opts.block == nil then
    opts.block = ctx.block_id
  end
  if opts.timeout == nil then
    opts.timeout = 5
  end

  local result, err = rex.exec.session(argv, opts)
  if result == nil then
    return nil, err
  end
  local output = trim(result.output or result.stdout or "")
  if not result.ok then
    if output == "" then
      output = "exit " .. tostring(result.code)
    end
    return nil, output
  end
  return output, nil
end

local function exec_locally(argv, options)
  local opts = options or {}
  local result, err = rex.exec(argv, {
    cwd = opts.cwd,
    timeout = opts.timeout or 5,
  })
  if result == nil then
    return nil, err
  end
  if not result.ok then
    local detail = trim(result.stderr or "")
    if detail == "" then
      detail = trim(result.stdout or "")
    end
    if detail == "" then
      detail = "exit " .. tostring(result.code)
    end
    return nil, detail
  end
  return trim(result.stdout or ""), nil
end

local function run(ctx, argv, options)
  if can_exec_on_session() then
    return exec_on_session(ctx, argv, options)
  end
  if ctx.server ~= nil then
    return nil, "rex.exec.session is unavailable on this server"
  end
  return exec_locally(argv, options)
end

local function current_pwd(ctx)
  if ctx ~= nil and ctx.block_id == nil then
    return nil
  end

  -- The foreground process knows its own directory. This works even when the
  -- shell has not reported a directory with OSC 7, which fish often does not.
  local terminal = "com.superlogical.terminal"
  local process = rex.block.call(terminal, "process", {})
  if
    type(process) == "table"
    and type(process.foreground) == "table"
    and type(process.foreground.cwd) == "string"
  then
    return process.foreground.cwd
  end

  local result = rex.block.call(terminal, "pwd", {})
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

local function resolve_dir(ctx, path)
  local cwd = current_pwd(ctx)

  if path ~= nil and path ~= "" then
    if can_exec_on_session() or ctx.server == nil then
      local options = nil
      if cwd ~= nil then
        options = { cwd = cwd }
      end
      local dir, err = run(ctx, {
        "sh",
        "-c",
        "cd -- " .. shell_path(path) .. " && pwd -P",
      }, options)
      if dir == nil then
        error('cannot open "' .. path .. '": ' .. (err or "not a directory"), 0)
      end
      return dir
    end
    return path
  end

  if cwd == nil then
    if can_exec_on_session() or ctx.server == nil then
      cwd = run(ctx, { "pwd", "-P" })
    end
  end
  if cwd == nil or cwd == "" then
    return nil
  end

  if can_exec_on_session() or ctx.server == nil then
    local root = run(ctx, { "git", "rev-parse", "--show-toplevel" }, { cwd = cwd })
    if root ~= nil and root ~= "" then
      return root
    end
  end
  return cwd
end

local function pane(options, label)
  return rex.layout.block{
    flavor = TERMINAL,
    label = label,
    options = options,
  }
end

local function agent_pane(dir, agent)
  return pane({
    cwd = dir,
    initial_input = agent.command .. "\r",
  }, "agent")
end

local function resolve_agent(args)
  local name = args.agent
  if name ~= nil and name ~= "" then
    local agent = AGENTS[name]
    if agent == nil then
      error('unknown agent "' .. name .. '"; use opencode or claude', 0)
    end
    return name, agent
  end

  local picked, why, detail = rex.ui.pick{
    title = "Choose agent",
    placeholder = "Filter agents",
    confirm = "Open workspace",
    items = AGENT_ITEMS,
  }
  if picked == nil then
    if why == "cancelled" then
      return nil
    end
    local message = "cannot choose an agent: " .. tostring(why)
    if detail ~= nil and detail ~= "" then
      message = message .. " (" .. detail .. ")"
    end
    error(message, 0)
  end

  local agent = AGENTS[picked]
  if agent == nil then
    error('unknown agent "' .. picked .. '"', 0)
  end
  return picked, agent
end

return {
  agent_pane = agent_pane,
  current_pwd = current_pwd,
  pane = pane,
  resolve_agent = resolve_agent,
  resolve_dir = resolve_dir,
  run = run,
}
