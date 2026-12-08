-- tmux-style keymap for Rex.
--
-- Keys are sequences: press Ctrl+B, release, then the next key. Escape cancels
-- a sequence. Ctrl+B twice sends a literal Ctrl+B to the terminal.

-- Tabs (tmux windows).
rex.bind("ctrl+b>c", "client.tab.new")
rex.bind("ctrl+b>,", "client.tab.rename")
rex.bind("ctrl+b>shift+7", "client.tab.close") -- &
rex.bind("ctrl+b>n", "client.tab.next")
rex.bind("ctrl+b>p", "client.tab.previous")
rex.bind("ctrl+b>0", "client.tab.goto", { index = 1 })
rex.bind("ctrl+b>1", "client.tab.goto", { index = 1 })
rex.bind("ctrl+b>2", "client.tab.goto", { index = 2 })
rex.bind("ctrl+b>3", "client.tab.goto", { index = 3 })
rex.bind("ctrl+b>4", "client.tab.goto", { index = 4 })
rex.bind("ctrl+b>5", "client.tab.goto", { index = 5 })
rex.bind("ctrl+b>6", "client.tab.goto", { index = 6 })
rex.bind("ctrl+b>7", "client.tab.goto", { index = 7 })
rex.bind("ctrl+b>8", "client.tab.goto", { index = 8 })
rex.bind("ctrl+b>9", "client.tab.goto", { index = 9 })

-- Panes (tmux panes).
rex.bind("ctrl+b>shift+5", "pane.split.right") -- %
rex.bind("ctrl+b>shift+'", "pane.split.down") -- "
rex.bind("ctrl+b>x", "pane.close")
rex.bind("ctrl+b>z", "pane.zoom")
rex.bind("ctrl+b>o", "pane.focus_next")
rex.bind("ctrl+b>;", "client.navigate.back")
rex.bind("ctrl+b>left", "pane.focus", { direction = "left" })
rex.bind("ctrl+b>right", "pane.focus", { direction = "right" })
rex.bind("ctrl+b>up", "pane.focus", { direction = "up" })
rex.bind("ctrl+b>down", "pane.focus", { direction = "down" })
rex.bind("ctrl+b>ctrl+left", "pane.resize", { direction = "left", amount = 5 })
rex.bind("ctrl+b>ctrl+right", "pane.resize", { direction = "right", amount = 5 })
rex.bind("ctrl+b>ctrl+up", "pane.resize", { direction = "up", amount = 5 })
rex.bind("ctrl+b>ctrl+down", "pane.resize", { direction = "down", amount = 5 })
rex.bind("ctrl+b>shift+[", "pane.move", { direction = "left" }) -- {
rex.bind("ctrl+b>shift+]", "pane.move", { direction = "right" }) -- }
rex.bind("ctrl+b>shift+1", "pane.move_to_new_tab") -- !
rex.bind("ctrl+b>space", "pane.balance")

-- Sessions.
rex.bind("ctrl+b>s", "session.switch")
rex.bind("ctrl+b>shift+4", "session.rename") -- $
rex.bind("ctrl+b>shift+9", "session.previous") -- (
rex.bind("ctrl+b>shift+0", "session.next") -- )
rex.bind("ctrl+b>w", "pane.go_to")

-- Client and terminal.
rex.bind("ctrl+b>d", "client.window.close")
rex.bind("ctrl+b>[", "pane.copy_mode.enter")
rex.bind("ctrl+b>]", "pane.paste")
rex.bind("ctrl+b>shift+/", "client.key_hints.show") -- ?
rex.bind("ctrl+b>shift+;", "client.palette.toggle") -- :
rex.bind("ctrl+b>r", "client.config.reload")
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })

-- Workflow panes.
rex.bind("ctrl+b>a", "claude_pane")
rex.bind("ctrl+b>shift+o", "opencode_pane") -- O
rex.bind("ctrl+b>shift+g", "lazygit_pane") -- G

-- Cmd fallbacks from the Herdr setup.
rex.bind("cmd+b", "client.sidebar.toggle")
rex.bind("f2", "client.tab.rename")
rex.bind("shift+f2", "session.rename")
