-- SESSIONS
-- Session navigation uses Cmd; the prefix stays within a session.
rex.bind("cmd+[", "session.previous")
rex.bind("cmd+]", "session.next")

-- Session numbers follow this server's session order, including collapsed sessions.
rex.action{
  name = "session_goto_number",
  title = "Go to Numbered Session",
  args = { index = "integer" },
  run = function(_, args)
    local result, err = rex.call("session.list", {})
    if err ~= nil then error(err, 0) end
    local target = (result.sessions or {})[args.index]
    if target ~= nil then
      rex.client.queue("session.select", { session_id = target.session_id })
    end
  end,
}
for index = 1, 9 do
  rex.bind("cmd+[Digit" .. index .. "]", "session_goto_number", { index = index })
end

-- Rex does not yet support moving running tabs between sessions,
-- so Cmd-Shift-number cannot be bound to that operation yet.

-- TABS
-- Open and close tabs
rex.bind("ctrl+b>c", "client.tab.new")
rex.bind("ctrl+b>x", "client.tab.close")

-- Rename the current tab
rex.bind("ctrl+b>,", "client.tab.rename")

-- Select the numbered tab within the current session.
rex.action{
  name = "session_tab_goto",
  title = "Go to Tab in Current Session",
  args = { index = "integer" },
  run = function(ctx, args)
    local view, err = rex.session.view({ session_id = ctx.session_id })
    if err ~= nil then error(err, 0) end
    local target = (view.windows or {})[args.index]
    if target ~= nil then
      rex.client.queue("session.select", {
        session_id = view.session_id,
        window_id = target.window_id,
      })
    end
  end,
}
for index = 1, 9 do
  rex.bind("ctrl+b>[Digit" .. index .. "]", "session_tab_goto", { index = index })
end

-- Select tabs only within the current session; stop at its first/last tab.
local function navigate_session_tab(ctx, offset)
  local view, err = rex.session.view({ session_id = ctx.session_id })
  if err ~= nil then error(err, 0) end

  -- The app's visible tab can differ from the server's active_window_id.
  -- Locate the tab containing the pane that triggered this action.
  for index, window in ipairs(view.windows or {}) do
    for _, layer in ipairs(window.layers or {}) do
      for _, block in ipairs(layer.blocks or {}) do
        if ctx.block_id ~= nil and block.block_id == ctx.block_id then
          local target = view.windows[index + offset]
          if target ~= nil then
            rex.client.queue("session.select", {
              session_id = view.session_id,
              window_id = target.window_id,
            })
          end
          return
        end
      end
    end
  end
  error("Could not find the current pane in its session", 0)
end

rex.action{
  name = "session_tab_previous",
  title = "Previous Tab in Current Session",
  repeats = true,
  run = function(ctx) navigate_session_tab(ctx, -1) end,
}
rex.action{
  name = "session_tab_next",
  title = "Next Tab in Current Session",
  repeats = true,
  run = function(ctx) navigate_session_tab(ctx, 1) end,
}
rex.bind("ctrl+b>p", "session_tab_previous")
rex.bind("ctrl+b>n", "session_tab_next")

-- Move the current tab backward or forward.
rex.bind("ctrl+b>shift+p", "client.tab.move", { direction = "backward" })
rex.bind("ctrl+b>shift+n", "client.tab.move", { direction = "forward" })


-- PANES
-- Move the current pane to the numbered tab in the same session.
-- Missing destinations and the current tab are no-ops; focus follows the pane.
rex.action{
  name = "pane_move_to_session_tab",
  title = "Move Pane to Tab in Current Session",
  args = { index = "integer" },
  run = function(ctx, args)
    local view, err = rex.session.view({ session_id = ctx.session_id })
    if err ~= nil then error(err, 0) end
    local target = (view.windows or {})[args.index]
    if target == nil then return end
    if ctx.block_id == nil then error("No current pane to move", 0) end

    local anchor = target.focused_block_id
    for _, layer in ipairs(target.layers or {}) do
      for _, block in ipairs(layer.blocks or {}) do
        if block.block_id == ctx.block_id then return end
        anchor = anchor or block.block_id
      end
    end
    if anchor == nil then return end

    local _, move_err = rex.session.move_block({
      session_id = view.session_id,
      block_id = ctx.block_id,
      anchor_block_id = anchor,
      direction = "horizontal",
      side = "after",
      ratio = 0.5,
    })
    if move_err ~= nil then error(move_err, 0) end
    rex.client.queue("session.select", {
      session_id = view.session_id,
      window_id = target.window_id,
    })
  end,
}
for index = 1, 9 do
  rex.bind("ctrl+b>shift+" .. index, "pane_move_to_session_tab", { index = index })
end

-- Vertical and horizontal splits
rex.bind("ctrl+b>s", "pane.split", { direction = "down" })
rex.bind("ctrl+b>v", "pane.split", { direction = "right" })

-- Close the pane, or its tab when it is the last pane.
rex.bind("ctrl+b>q", "client.close")

-- Move between panes using Vim navigation keys.
rex.bind("ctrl+b>h", "pane.focus", { direction = "left" })
rex.bind("ctrl+b>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+b>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+b>l", "pane.focus", { direction = "right" })

-- Move panes
rex.bind("ctrl+b>shift+h", "pane.move", { direction = "left" })
rex.bind("ctrl+b>shift+j", "pane.move", { direction = "down" })
rex.bind("ctrl+b>shift+k", "pane.move", { direction = "up" })
rex.bind("ctrl+b>shift+l", "pane.move", { direction = "right" })

-- Toggle zoom
rex.bind("ctrl+b>f", "pane.zoom" )

-- Send the prefix through to the terminal by pressing it twice.
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })

-- SSH AGENT
-- Forward this Mac's SSH agent into the focused session on a remote host,
-- like `rex -S HOST forward ssh-agent -s SESSION`. The action runs on the Mac
-- even when the session is remote. Running it again replaces the forward.
-- Each run opens a new ssh connection (YubiKey touch).
local rex_bin = "/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"
local home = os.getenv("HOME")
rex.action{
  name = "forward_ssh_agent",
  title = "Forward SSH Agent to Session",
  keywords = "ssh agent forward git yubikey",
  run = function(ctx, _)
    -- Only failures are logged; a working forward prints nothing.
    local log = home .. "/Library/Logs/rex-forward-ssh-agent.log"
    if ctx.server == nil then
      error("The focused session is on this Mac; forward to a remote session instead.", 0)
    end
    local h, err = rex.exec.start({
      "sh", "-c",
      'err=$("$0" "$@" 2>&1 >/dev/null) || '
        .. 'printf "%s %s %s\\n%s\\n" "$(date +%FT%T)" "$HOST" "$SESSION" "$err" >>"$LOG"',
      rex_bin, "-S", tostring(ctx.server),
      "forward", "ssh-agent",
      "-s", ctx.session_id,
      "--agent", home .. "/.ssh/agent/socket",
    }, {
      detach = true,
      -- The bundled server may predate the launchd SSH_AUTH_SOCK, and its PATH
      -- only has /usr/bin; pin the Nix agent and ssh for the ssh login.
      env = {
        LOG = log,
        HOST = tostring(ctx.server),
        SESSION = ctx.session_id,
        SSH_AUTH_SOCK = home .. "/.ssh/agent/socket",
        PATH = "/run/current-system/sw/bin:/usr/bin:/bin:/usr/sbin:/sbin",
      },
    })
    if h == nil then error(err, 0) end
    return { server = ctx.server, session_id = ctx.session_id, pid = h.pid }
  end,
}
rex.bind("ctrl+b>a", "forward_ssh_agent")
