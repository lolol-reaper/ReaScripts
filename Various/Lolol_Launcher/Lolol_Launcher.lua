-- @description Lolol Launcher - recent projects & templates browser
-- @author Lolol
-- @version 1.3.2
-- @about
--   # Lolol Launcher
--   Browse REAPER recent projects and project templates in a sortable list.
--   - Columns: name, path, modified, created, size (choose which ones to show)
--   - Sort on every column, live search
--   - Grey out old lines, highlight missing files in orange, remove them in one click
--   - Multi-selection, undo / redo, settings, help (PDF)
--   - Remembers window position/size, column widths and sort
--   Requires ReaImGui. js_ReaScriptAPI recommended (dates and sizes). Windows / Linux / macOS.
-- @provides
--   [nomain] modules/*.lua
--   help/*
-- @changelog
--   v1.3.2
--   - Lines can no longer be removed one by one (Remove selection, Delete key and
--     menu item gone): grey them out instead. Remove missing stays.
--   - Status line: missing and greyed counters removed
--   v1.3.1
--   - Same folder layout as the other Lolol scripts: modules/ (code) and help/ (PDF)
--   v1.3.0
--   - Tabs, search and bottom buttons aligned with the table
--   - "?" (help) and Close at the bottom right, as in Lolol_Startup Actions
--   - Help opens the PDF only
--   - Open buttons use the same colour as the other buttons
--   v1.2.0
--   - Open / Open in new tab on the left of the table, with New project, New tab, Open file...
--   - Quit button (bottom right)
--   - Minimum window size: buttons are never hidden or overlapped
--   - Setting: number of recent projects shown (10 to 50)
--   - Same text size and line spacing as Lolol_Startup Actions
--   v1.1.0
--   - English only
--   - Open = first selected line, Open in new tab = every selected line
--   - Window position/size, column widths and sort remembered
--   - Settings: keep greyed / missing lines at the bottom
--   - Removed: font size, hide greyed lines, restore removed lines
--   - Missing lines: orange text only (no background), left margin in the table
--   v1.0.0 - First release

-- Entry point: checks dependencies, sets up module paths, starts the app.

local SEP = package.config:sub(1, 1)
local SCRIPT_DIR = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ("." .. SEP)

if not reaper.ImGui_GetBuiltinPath then
  reaper.MB("Lolol Launcher needs ReaImGui.\nInstall it with ReaPack (Extensions > ReaPack > Browse packages > ReaImGui).",
    "Lolol Launcher", 0)
  if reaper.ReaPack_BrowsePackages then reaper.ReaPack_BrowsePackages("ReaImGui") end
  return
end

package.path = SCRIPT_DIR .. "modules" .. SEP .. "?.lua;"
  .. reaper.ImGui_GetBuiltinPath() .. "/?.lua;"
  .. package.path

local App = require("app")
App.run(SCRIPT_DIR)
