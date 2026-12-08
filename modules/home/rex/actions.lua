-- Workflow action for Rex.
--
-- lazygit opens in a new tab, in the directory of the focused pane. The tab
-- closes when lazygit exits; no floating panes are used.

local function current_pwd()
  -- The foreground process knows its own directory. This works even when the
  -- shell has not reported a directory with OSC 7, which fish often does not.
  local process = rex.block.call("com.superlogical.terminal", "process")
  if
    type(process) == "table"
    and type(process.foreground) == "table"
    and type(process.foreground.cwd) == "string"
  then
    return process.foreground.cwd
  end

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

local function display_path(path)
  local home = os.getenv("HOME")
  if home ~= nil and path == home then
    return "~"
  end
  if home ~= nil and path:sub(1, #home + 1) == home .. "/" then
    return "~" .. path:sub(#home + 1)
  end
  return path
end

rex.action{
  name = "lazygit_tab",
  title = "Open lazygit",
  description = "Open a new tab and run lazygit in the focused pane's directory.",
  category = "Workflow",
  keywords = "lazygit git tab window",
  run = function(_)
    local options = { command = { "lazygit" } }
    local cwd = current_pwd()
    if cwd ~= nil then
      options.cwd = cwd
    end

    local label = "lazygit"
    if cwd ~= nil then
      label = "lazygit [" .. display_path(cwd) .. "]"
    end
    if #label > 128 then
      label = label:sub(1, 125) .. "..."
    end

    local _, err = rex.session.new_window({
      window_label = label,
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
