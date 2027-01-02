-- @description Lolol_Action List (beta) - enhanced action list (tabs, favorites, comments, tags, key map)
-- @author Laurent Lamy (lolol)
-- @version 0.9.19
-- @changelog
--   First public beta
-- @provides
--   [nomain] modules/*.lua
-- @about
--   A companion for the native action list. Read-only mode is on by default:
--   nothing in REAPER is changed until you turn it off yourself.

local r = reaper
local dir = ({ r.get_action_context() })[2]:match("^(.*[/\\])") or ""

local function stop(msg) r.MB(msg, "Lolol_Action List", 0) end

if not (r.kbd_enumerateActions and r.kbd_getTextFromCmd and r.CountActionShortcuts and r.SectionFromUniqueID) then
  return stop("This script needs REAPER 6.71 or newer.")
end
if not r.ImGui_GetBuiltinPath then
  return stop("This script needs ReaImGui 0.9 or newer.\nInstall it with Extensions > ReaPack > Browse packages.")
end

package.path = r.ImGui_GetBuiltinPath() .. "/?.lua"
local ok, ImGui = pcall(function() return require "imgui" "0.9" end)
if not ok then
  return stop("ReaImGui could not be loaded (0.9 or newer is needed).\n\n" .. tostring(ImGui))
end

local App = { dir = dir, sep = package.config:sub(1, 1), ImGui = ImGui }
for _, name in ipairs { "core", "actions", "usage", "search", "details", "importer", "themes", "window" } do
  local chunk, err = loadfile(dir .. "modules/" .. name .. ".lua")
  if not chunk then return stop("Missing or damaged file:\nmodules/" .. name .. ".lua\n\n" .. tostring(err)) end
  App[name] = chunk(App)
end

-- The version is written only in the header of this file.
App.version = (App.core.read(dir .. "Lolol_Action List.lua") or ""):match("@version%s+(%S+)") or ""
App.core.load_store()

if r.set_action_options then r.set_action_options(1 | 4) end
r.atexit(function()
  if r.set_action_options then r.set_action_options(8) end
  App.core.save_store(true)
end)

local function loop()
  local good, res = xpcall(App.window.frame, debug.traceback)
  if not good then
    r.ShowConsoleMsg("Lolol_Action List stopped after an error. Nothing in REAPER was changed by this error.\n" .. tostring(res) .. "\n")
    return
  end
  if res then r.defer(loop) end
end
r.defer(loop)
