-- @description Lolol_Launcher (beta)
-- @version 0.9.34
-- @author Laurent Lamy (lolol)
-- @provides
--   [nomain] lib/*.lua
--   docs/Lolol_Launcher help.md
--   docs/Lolol_Launcher help.pdf
-- @changelog
--   0.9.34 (beta)
--   + Launch with REAPER: block in Scripts/__startup.lua marked
--     "-- Lolol_Launcher BEGIN / END", as in the other Lolol scripts (the old block is converted)
--   0.9.33 (beta)
--   + Code cleanup: version number only in @version
--   + Help window: link to the forum thread
--   0.9.32 (beta)
--   + Code cleanup
--   0.9.31 (beta)
--   + Help shows the installed version
--   0.9.3 (beta)
--   + Fix version shown in Help
--   0.9.2 (beta)
--   + Help files without version number
--   0.9.1 (beta)
--   + Link to the forum thread
--   0.9 (beta)
--   + First public version
-- @links
--   Repository https://github.com/lolol-reaper/ReaScripts
--   Forum thread https://forum.cockos.com/showthread.php?p=2981527#post2981527
-- @donation Ko-fi https://ko-fi.com/laurentlamy
-- @about
--   # Lolol_Launcher (beta)
--
--   Opens REAPER's recent projects and project templates from one sortable list.
--
--   - Recent | Templates | Settings tabs, live search, sort on every column
--   - Open, open in new tab (several at once), New project, New tab, Open file
--   - Favorites always at the top, missing files highlighted
--   - Lines removed from the launcher list only (REAPER's menu is not changed), undo / redo
--   - Can be launched with REAPER, optionally only when no project was loaded
--   - Remembers window position and size, column widths and sort
--
--   Requires ReaImGui 0.10 or newer. js_ReaScriptAPI recommended (dates and sizes).
--   Windows, Linux and macOS.

-- Entry point: checks dependencies, sets up module paths, starts the app.

local SEP = package.config:sub(1, 1)
local SCRIPT_DIR = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ("." .. SEP)

local function need_imgui()
  reaper.MB("Lolol Launcher needs ReaImGui 0.10 or newer.\n\n"
         .. "Install it with ReaPack:\nExtensions > ReaPack > Browse packages > ReaImGui",
    "Lolol Launcher", 0)
  if reaper.ReaPack_BrowsePackages then reaper.ReaPack_BrowsePackages("ReaImGui") end
end

if not reaper.ImGui_GetBuiltinPath then need_imgui() return end

package.path = SCRIPT_DIR .. "lib" .. SEP .. "?.lua;"
  .. reaper.ImGui_GetBuiltinPath() .. "/?.lua;"
  .. package.path

if not pcall(function() return require("imgui")("0.10") end) then need_imgui() return end

-- lib/core, logic, widgets and window register their modules; theme.lua is the shared Lolol theme
for _, f in ipairs({ "core", "logic", "widgets", "window" }) do require(f) end

-- version shown in Help = @version of this file (the one ReaPack installs)
do
  require("config").VERSION = ""
  local f = io.open(debug.getinfo(1, "S").source:gsub("^@", ""), "r")
  if f then
    for _ = 1, 10 do
      local line = f:read("l")
      if not line then break end
      local v = line:match("^%-%-%s*@version%s+(%S+)")
      if v then require("config").VERSION = v break end
    end
    f:close()
  end
end
local App = require("app")
App.run(SCRIPT_DIR)
