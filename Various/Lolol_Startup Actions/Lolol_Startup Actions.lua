-- @description Lolol_Startup Actions (beta)
-- @version 0.9.6
-- @author Laurent Lamy (lolol)
-- @provides
--   [nomain] lib/*.lua
--   docs/Lolol_Startup Actions help.md
--   docs/Lolol_Startup Actions help.pdf
-- @changelog
--   0.9.6 (beta)
--   # Fix: lib/logic.lua of 0.9.5 was missing (single backup, exact BEGIN / END cut)
--   + Version number only in @version
--   + Help: link to the forum thread, backup copy described as it works now
--   + Reaper native startup tab: a block "-- <name> BEGIN / END" that runs an action shows
--     that action and its ID on one row
--   0.9.5 (beta)
--   + __startup.lua is touched as little as possible: Add only appends this script's block
--     (nothing if it is already active); Remove only cuts the lines from its exact BEGIN to
--     END markers. Every other byte stays as it was; nothing else is ever "repaired"
--   + Broken block (BEGIN without END): nothing is written, a message says to fix it by hand
--   + One backup only, replaced before each Add / Remove:
--     Scripts/__startup (backup Lolol_Startup Actions).lua (the dated copies of 0.9.4 are deleted)
--   0.9.4 (beta)
--   + Fix: Add to __startup.lua could empty the file when its lines end with several
--     carriage returns (\r\r\n); every kind of line ending is now read correctly
--   + Safety: nothing is written if a line of another script would be lost
--   + A dated copy of __startup.lua is made before each Add or Remove
--   0.9.3 (beta)
--   # Fix: title dot and Forget button files were missing in 0.9.2
--   0.9.2 (beta)
--   + Turquoise dot left of the window titles
--   + Settings > SWS startup: Forget button for the previous SWS startup action
--   0.9.1 (beta)
--   + First public version
-- @links
--   Repository https://github.com/lolol-reaper/ReaScripts
--   Forum thread https://forum.cockos.com/showthread.php?t=313501
-- @donation Ko-fi https://ko-fi.com/laurentlamy
-- @about
--   # Lolol_Startup Actions (beta)
--
--   Runs lists of actions when REAPER starts, without SWS.
--
--   ## Main features
--
--   - Arrange tab: actions run when REAPER starts, in list order.
--   - Midi tab: actions run the first time a MIDI editor opens in the session.
--   - Presets (for example Home and Stage), one file each in the presets folder, easy to
--     copy from one computer to another. Each computer chooses the preset it runs at startup.
--   - Reaper native startup tab: shows, read-only, what Scripts/__startup.lua already runs.
--   - The script adds its own short block at the end of Scripts/__startup.lua and never
--     changes the other lines of that file (a backup copy is kept).
--   - Import from the SWS global startup action; several rows selected at once;
--     undo / redo; comments; ID column.
--
--   ## Requirements
--
--   - ReaImGui 0.10 or newer (ReaPack)

----------------------------------------------------------------------------- modules
-- The code is in lib/*.lua, loaded here as one chunk (lib/theme.lua is loaded by widgets.lua).
local MODE = ...
local SRC  = debug.getinfo(1, "S").source              -- "@.../Lolol_Startup Actions.lua"
local DIR  = SRC:gsub("^@", ""):match("^(.*)[/\\]") or "."

-- at REAPER startup only core.lua is needed
local MODULES = MODE == "startup" and { "core" } or { "core", "logic", "widgets", "window" }

local parts = {}
for _, name in ipairs(MODULES) do
  local f = io.open(DIR .. "/lib/" .. name .. ".lua", "rb")
  if not f then
    if MODE ~= "startup" then
      reaper.MB("Missing file: lib/" .. name .. ".lua", "Lolol Startup Actions", 0)
    end
    return
  end
  parts[#parts + 1] = f:read("*a")
  f:close()
end

-- one chunk, named after this file: SCRIPT_PATH (core.lua) stays the main file
local chunk, err = load(table.concat(parts, "\n"), SRC, "t")
if not chunk then
  if MODE ~= "startup" then reaper.MB(tostring(err), "Lolol Startup Actions", 0) end
  return
end
return chunk(MODE)
