local function reloadOnLuaChange(files)
  for _, file in ipairs(files) do
    if file:sub(-4) == ".lua" then return hs.reload() end
  end
end

configWatcher = hs.pathwatcher.new(hs.fs.pathToAbsolute(hs.configdir), reloadOnLuaChange):start()

hs.hotkey.bind({ "cmd", "alt" }, "V", function() hs.eventtap.keyStrokes(hs.pasteboard.getContents()) end)

hs.hotkey.bind({ "cmd", "alt", "ctrl" }, "n", function()
  hs.screen.primaryScreen():setBrightness(0.1)
  os.execute "sleep 0.2"
  hs.screen.primaryScreen():setBrightness(1)
  hs.screen:primaryScreen():setMode(2560, 1440, 2.0, 60.0, 8.0)
end)

hs.hotkey.bind({ "cmd", "alt", "ctrl" }, "m", function()
  hs.screen.primaryScreen():setBrightness(0.1)
  os.execute "sleep 0.2"
  hs.screen.primaryScreen():setBrightness(1)
  hs.screen:primaryScreen():setMode(2048, 1152, 2.0, 60.0, 8.0)
end)

local SIDEBAR_PROCESS = "[t]mux-window-picker --sidebar"
local SIDEBAR_REQUEST = os.getenv("HOME") .. "/.cache/tmux-sidebar-request"
local GHOSTTY_BUNDLE_ID = "com.mitchellh.ghostty"
local SPLIT_READY_SECONDS = 0.05
local GHOSTTY_INTERNAL_KEYS = { "cmd", "alt", "ctrl", "shift" }
local COLLAPSE_SPLIT_KEYS = { "1", "2", "3", "4", "5", "6", "7", "8" }

local function isSidebarOpen()
  local _, isRunning = hs.execute("pgrep -f '" .. SIDEBAR_PROCESS .. "'")
  return isRunning
end

local function openSidebar()
  io.open(SIDEBAR_REQUEST, "w"):close()
  if not hs.application.frontmostApplication():selectMenuItem("Split Left") then
    os.remove(SIDEBAR_REQUEST)
    hs.alert.show("Ghostty has no Split Left menu item")
    return
  end
  hs.timer.doAfter(SPLIT_READY_SECONDS, function()
    for _, key in ipairs(COLLAPSE_SPLIT_KEYS) do
      hs.eventtap.keyStroke(GHOSTTY_INTERNAL_KEYS, key, 0)
    end
    hs.eventtap.keyStroke(GHOSTTY_INTERNAL_KEYS, "b", 0)
    hs.eventtap.keyStroke(GHOSTTY_INTERNAL_KEYS, "m", 0)
  end)
end

local function toggleSidebar()
  if isSidebarOpen() then
    hs.execute("pkill -f '" .. SIDEBAR_PROCESS .. "'")
  else
    openSidebar()
  end
end

hs.urlevent.bind("return-to-tmux", function()
  hs.eventtap.keyStroke({ "cmd", "alt" }, "right")
end)

local sidebarHotkey = hs.hotkey.new({ "cmd", "shift" }, "b", toggleSidebar)

ghosttyWatcher = hs.application.watcher.new(function(_, event, app)
  if app:bundleID() ~= GHOSTTY_BUNDLE_ID then return end
  if event == hs.application.watcher.activated then sidebarHotkey:enable() end
  if event == hs.application.watcher.deactivated then sidebarHotkey:disable() end
end)
ghosttyWatcher:start()

if hs.application.frontmostApplication():bundleID() == GHOSTTY_BUNDLE_ID then sidebarHotkey:enable() end
