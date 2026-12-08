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

rex.action{
  name = "lazygit_tab",
  title = "Open lazygit",
  description = "Open a new tab and run lazygit in the focused pane's directory.",
  category = "Workflow",
  keywords = "lazygit git tab window",
  run = function(ctx)
    local options = { command = { "lazygit" } }
    local cwd = current_pwd()
    if cwd ~= nil then
      options.cwd = cwd
    end

    local result, err = rex.session.new_window({
      window_label = "lazygit",
      layout = rex.layout.block{
        flavor = "com.superlogical.terminal.shell",
        options = options,
      },
      focus = true,
    })
    if err ~= nil then
      error(err, 0)
    end

    if result ~= nil and result.window_id ~= nil then
      rex.session.focus_window({ window_id = result.window_id })
    end
    if result ~= nil and result.block_ids ~= nil and result.block_ids[1] ~= nil then
      rex.session.focus_block({ block_id = result.block_ids[1] })
    end

    -- Remote Control must be on: it lets the server ask Rex.app to show the
    -- exact new window. session.select opens it by ID; tab.goto then makes
    -- sure the client's selected tab and keyboard focus follow it too.
    if
      ctx ~= nil
      and ctx.client_id ~= nil
      and ctx.session_id ~= nil
      and result ~= nil
      and result.window_id ~= nil
    then
      local tab_index
      local view = rex.session.view({})
      if view ~= nil and view.windows ~= nil then
        for index, window in ipairs(view.windows) do
          if window.window_id == result.window_id then
            tab_index = index
            break
          end
        end
      end

      rex.client.queue("session.select", {
        session_id = ctx.session_id,
        window_id = result.window_id,
      })
      if tab_index ~= nil then
        rex.client.queue("client.tab.goto", { index = tab_index })

        -- The client can process the queued switch before it has the new tab,
        -- so retry just after the tab has landed. Remote Control must be on.
        local rex_cli = "/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"
        local command = string.format(
          'sleep 0.3; S=%q; W=%q; C=%q; R=%q; I=%d; for i in 1 2 3 4 5; do "$R" -C "$C" do session.select session_id="$S" window_id="$W" >/dev/null 2>&1; "$R" -C "$C" do client.tab.goto index="$I" >/dev/null 2>&1 && exit 0; sleep 0.2; done',
          ctx.session_id,
          result.window_id,
          ctx.client_id,
          rex_cli,
          tab_index
        )
        rex.exec.start({ "sh", "-c", command }, {
          detach = true,
          stdout = false,
          stderr = false,
        })
      end
    end
  end,
}
