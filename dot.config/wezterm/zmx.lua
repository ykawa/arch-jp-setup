-- zmx セッションを WezTerm のメニューから作成・選択する。
-- 名前の決定・状態ラベルの処理は ~/.local/bin/ai に任せる。
return function(wezterm)
  local act = wezterm.action
  local mux = wezterm.mux
  local AI = wezterm.home_dir .. '/.local/bin/ai'
  local M = {}

  local function command(args)
    local result = { 'env', '-u', 'ZMX_SESSION' }
    for _, arg in ipairs(args) do table.insert(result, arg) end
    return result
  end

  local function working_dir(pane)
    local cwd = pane:get_current_working_dir()
    return cwd and cwd.file_path or wezterm.home_dir
  end

  -- ai の一覧を { name, label } の配列にする
  function M.sessions()
    local ok, out = wezterm.run_child_process(command { AI, '__rows' })
    local list = {}
    if not ok then return list end
    for line in out:gmatch('[^\n]+') do
      local name, label = line:match('^[^\t]*\t([^\t]*)\t(.*)$')
      if name then table.insert(list, { name = name, label = label }) end
    end
    return list
  end

  local function exists(name)
    for _, s in ipairs(M.sessions()) do
      if s.name == name then return true end
    end
    return false
  end

  local function spawn(window, pane, name, args, cwd)
    local tab = window:mux_window():spawn_tab {
      domain = { DomainName = pane:get_domain_name() },
      cwd = cwd,
      args = command(args),
    }
    tab:set_title(name)
    return tab
  end

  -- セッションに接続中のペインを探す。ai が接続中の端末へ一度きりの合図を送り、
  -- それを受け取ったペインを返す (タブ名や接続方法に依存しない)
  local function find_open(name)
    local token = os.time() .. '-' .. math.random(1000000000)
    local ok, out = wezterm.run_child_process(command { AI, '__signal', name, token })
    if not ok or (tonumber(out) or 0) == 0 then return end
    for _ = 1, 10 do
      for _, w in ipairs(mux.all_windows()) do
        for _, tab in ipairs(w:tabs()) do
          for _, p in ipairs(tab:panes()) do
            if p:get_user_vars().zmx_signal == token then return w, tab, p end
          end
        end
      end
      wezterm.sleep_ms(50)
    end
  end

  -- 既に開いているペインがあれば移動し、なければ新しいタブでアタッチする
  function M.open(window, pane, name)
    local w, tab, target = find_open(name)
    if tab then
      if w:get_workspace() ~= window:active_workspace() then
        window:perform_action(act.SwitchToWorkspace { name = w:get_workspace() }, pane)
      end
      tab:activate()
      if target then target:activate() end
      local gui = w:gui_window()
      if gui then gui:focus() end
      return tab
    end
    if not exists(name) then
      window:toast_notification('zmx', 'セッション ' .. name .. ' は既に終了しています', nil, 4000)
      return
    end
    return spawn(window, pane, name, { AI, '__attach', name })
  end

  -- tool: claude / codex / shell。task が空なら ai が連番を付ける
  function M.create(window, pane, tool, task)
    local cwd = working_dir(pane)
    local ok, out, err = wezterm.run_child_process(command { '-C', cwd, AI, '__name', task })
    local name = out and out:gsub('%s+$', '') or ''
    if not ok or name == '' then
      window:toast_notification('zmx', 'セッション名を決められません: ' .. tostring(err), nil, 4000)
      return
    end
    if exists(name) then return M.open(window, pane, name) end
    local args = { AI, 'new' }
    if tool ~= 'claude' then table.insert(args, '--' .. tool) end
    if task ~= '' then table.insert(args, task) end
    return spawn(window, pane, name, args, cwd)
  end

  local function ask_task(window, pane, tool)
    window:perform_action(act.PromptInputLine {
      description = tool .. ' の作業名 (空のまま Enter: 連番 / Esc: 中止)',
      action = wezterm.action_callback(function(win, p, line)
        if line then M.create(win, p, tool, line) end
      end),
    }, pane)
  end

  M.menu = wezterm.action_callback(function(window, pane)
    local choices = {
      { id = 'new:claude', label = '+ 新規 claude' },
      { id = 'new:codex', label = '+ 新規 codex' },
      { id = 'new:shell', label = '+ 新規 shell' },
    }
    for _, s in ipairs(M.sessions()) do
      table.insert(choices, { id = 'open:' .. s.name, label = s.label })
    end
    window:perform_action(act.InputSelector {
      title = 'zmx',
      choices = choices,
      fuzzy = true,
      fuzzy_description = 'zmx セッション: ',
      action = wezterm.action_callback(function(win, p, id)
        if not id then return end
        local kind, value = id:match('^(%a+):(.*)$')
        if kind == 'new' then ask_task(win, p, value) else M.open(win, p, value) end
      end),
    }, pane)
  end)

  return M
end
