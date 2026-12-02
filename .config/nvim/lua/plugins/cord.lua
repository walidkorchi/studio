local editor_icon = "https://cdn.discordapp.com/app-icons/1258851506958893178/40aef3d9d97c958de70bcdc6bd7a081d.png"

local assets = {
  ["mdx"] = "https://github.com/leonardssh/vscord/blob/main/assets/icons/markdownx.png?raw=true",
  ["vite.config.ts"] = "https://github.com/leonardssh/vscord/blob/main/assets/icons/viteconfig.png?raw=true",
  ["vitest.config.ts"] = "https://github.com/leonardssh/vscord/blob/main/assets/icons/vitestconfig.png?raw=true",
  ["turbo.json"] = "https://github.com/leonardssh/vscord/blob/main/assets/icons/turbo.png?raw=true",
}

-- Mirrors what nvim is doing to the status card on the portfolio (POST https://api.walidkorchi.com/presence).
-- It runs on its own autocmds rather than cord's hooks: cord only fires those while Discord is open,
-- and the portfolio shouldn't depend on Discord running. cord is only borrowed to pick the same icons.
-- Does nothing unless PORTFOLIO_PRESENCE_TOKEN is set; PORTFOLIO_PRESENCE_URL overrides the target (e.g. the dev api, http://localhost:3003/presence).
do
  local url = vim.env.PORTFOLIO_PRESENCE_URL or "https://api.walidkorchi.com/presence"
  local token = vim.env.PORTFOLIO_PRESENCE_TOKEN
  local enabled = token ~= nil and token ~= ""
  -- The site forgets an editor it hasn't heard from in 2.5 min, so keep reminding it while nvim is open.
  local HEARTBEAT_MS = 60 * 1000
  -- Same as cord's default idle timeout.
  local IDLE_MS = 5 * 60 * 1000
  local session_start = os.time() * 1000
  local last, last_body, last_sent_at
  local last_input = vim.uv.now()
  local is_idle = false
  local ticker, debounce

  local function quote(s)
    return '"' .. s:gsub("\\", "\\\\"):gsub('"', '\\"') .. '"'
  end

  -- curl reads its options from stdin (-K -) so the token never appears in the process list.
  -- `on_done(status)` gets the HTTP status (0 when the request never got an answer, nil without a token).
  local function curl(method, body, opts)
    opts = opts or {}
    if not enabled then
      if opts.on_done then
        opts.on_done(nil)
      end
      return
    end
    local config = {
      "url = " .. quote(opts.url or url),
      "request = " .. method,
      "header = " .. quote("Authorization: Bearer " .. token),
      "silent",
      "max-time = 5",
      'output = "/dev/null"',
      'write-out = "%{http_code}"',
    }
    if body then
      table.insert(config, 'header = "Content-Type: application/json"')
      table.insert(config, "data-binary = " .. quote(body))
    end
    pcall(vim.system, { "curl", "-K", "-" }, { stdin = table.concat(config, "\n") .. "\n", detach = opts.detach }, function(res)
      if opts.on_done then
        opts.on_done(tonumber(res.stdout) or 0)
      end
    end)
  end

  local function post(payload, force)
    local body = vim.json.encode(payload)
    local now = vim.uv.now()
    -- Buffer switches repeat themselves a lot; only forward changes (the heartbeat covers the rest).
    if not force and body == last_body and last_sent_at and now - last_sent_at < HEARTBEAT_MS then
      return
    end
    last, last_body, last_sent_at = payload, body, now
    curl("POST", body)
  end

  -- The icon cord would pick (same theme, flavor and custom assets). Without cord, no icon: the site shows a placeholder.
  local function resolve(filetype, filename, buftype)
    local ok, icon_type, icon = pcall(function()
      local mappings = require("cord.internal.activity.mappings")
      local icons = require("cord.api.icon")
      local custom = assets[filetype] or assets[filename] or assets[filename:match("%..*$") or ""]
      local kind, name = mappings.get(filetype, filename, buftype)
      kind = kind or "language"
      return kind, custom or icons.get(name or mappings.get_default_icon(kind))
    end)
    if ok then
      return icon_type, icon
    end
    return buftype == "terminal" and "terminal" or "language", nil
  end

  local function update()
    -- Pickers, hovers and other floats are passing through, not what's being worked on.
    if vim.api.nvim_win_get_config(0).relative ~= "" or vim.bo.buftype == "prompt" then
      return
    end
    local filename = vim.fn.expand("%:t")
    local icon_type, icon = resolve(vim.bo.filetype, filename, vim.bo.buftype)
    is_idle = false
    post({
      kind = (icon_type == "file_browser" and "browsing") or (icon_type == "terminal" and "terminal") or "editing",
      -- Plugin buffers (trees, dashboards) have no meaningful name to show.
      fileName = (icon_type == "language" and filename ~= "") and filename or nil,
      languageIcon = icon,
      editorIcon = editor_icon,
      startedAt = session_start,
    })
  end

  local function schedule_update()
    debounce = debounce or vim.uv.new_timer()
    debounce:stop()
    debounce:start(300, 0, vim.schedule_wrap(update))
  end

  local function on_input()
    last_input = vim.uv.now()
    if is_idle then
      schedule_update()
    end
  end

  -- Idle detection and heartbeat share one timer.
  local function tick()
    if not last then
      return
    end
    local now = vim.uv.now()
    if not is_idle and now - last_input >= IDLE_MS then
      is_idle = true
      -- Keep the last file and icons on screen, only flag the session as idle.
      post(vim.tbl_extend("force", last, { kind = "idle" }))
    elseif now - (last_sent_at or 0) >= HEARTBEAT_MS then
      post(last, true)
    end
  end

  local function goodbye()
    if not last then
      return
    end
    last, last_body, last_sent_at = nil, nil, nil
    if ticker then
      ticker:stop()
    end
    -- Detached so the request survives nvim exiting right after.
    curl("DELETE", nil, { detach = true })
  end

  if enabled then
    local group = vim.api.nvim_create_augroup("PortfolioPresence", { clear = true })
    vim.api.nvim_create_autocmd({ "VimEnter", "BufEnter", "FocusGained", "TermOpen", "DirChanged" }, {
      group = group,
      callback = schedule_update,
    })
    vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "TextChanged", "TextChangedI", "InsertEnter", "CmdlineEnter" }, {
      group = group,
      callback = on_input,
    })
    vim.api.nvim_create_autocmd("VimLeavePre", { group = group, callback = goodbye })

    ticker = vim.uv.new_timer()
    ticker:start(15 * 1000, 15 * 1000, vim.schedule_wrap(tick))
  end

  -- :PortfolioPresence hide|show — away mode on the site: hides both Spotify and nvim, and survives redeploys.
  vim.api.nvim_create_user_command("PortfolioPresence", function(cmd)
    local action = cmd.args
    if action ~= "hide" and action ~= "show" then
      vim.notify("Usage: :PortfolioPresence hide|show", vim.log.levels.WARN)
      return
    end
    curl("PUT", vim.json.encode({ hidden = action == "hide" }), {
      url = url .. "/visibility",
      on_done = vim.schedule_wrap(function(status)
        if status == nil then
          vim.notify("PortfolioPresence: PORTFOLIO_PRESENCE_TOKEN is not set", vim.log.levels.ERROR)
        elseif status == 200 then
          vim.notify(action == "hide" and "Activity hidden on the portfolio" or "Activity visible on the portfolio")
        elseif status == 502 and action == "hide" then
          vim.notify("Hidden for now, but not saved: it will show again after a restart (HTTP 502)", vim.log.levels.WARN)
        else
          vim.notify("PortfolioPresence " .. action .. " failed (HTTP " .. status .. ")", vim.log.levels.ERROR)
        end
      end),
    })
  end, {
    nargs = 1,
    complete = function()
      return { "hide", "show" }
    end,
  })
end

return {
  "vyfor/cord.nvim",
  lazy = false,
  opts = {
    editor = {
      client = "1258851506958893178",
      icon = editor_icon,
      tooltip = "Walid's IDE",
    },
    text = {
      file_browser = function()
        return "🔎 浏览文件和文件夹"
      end,
      editing = function(opts)
        return "✏️ 编辑 " .. opts.filename
      end,
      workspace = function(opts)
        return "📂 正在开发 " .. opts.workspace
      end,
      terminal = "📟 在终端中",
    },
    idle = {
      details = "🌌 在另一个星系里...",
      state = "😴 走神了",
      tooltip = "😴",
    },
    display = {
      flavor = "dark",
      -- theme = "classic",
      -- swap_icons = true,
    },
    assets = assets,
  },
}
