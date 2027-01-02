-- @noindex
local App = ...
local r, core = reaper, App.core
local M = {}

-- Like the native list: a script is added from where it is. Nothing is copied or moved.
local function base(p) return p:match("([^/\\]+)[/\\]*$") or p end
M.base = base
local function is_script(p)
  p = p:lower()
  return (p:match("%.lua$") or p:match("%.eel$") or p:match("%.py$")) ~= nil
end

function M.scripts_dir() return core.join(r.GetResourcePath(), "Scripts") end

-- The scripts in a list of files and folders. In a folder, only those directly in it:
-- the ones of its subfolders (lib, modules...) are not actions.
function M.collect(paths)
  local out, skipped = {}, 0
  for _, path in ipairs(paths) do
    path = core.join((path:gsub("[/\\]+$", "")))
    if r.file_exists(path) then
      if is_script(path) then out[#out + 1] = path else skipped = skipped + 1 end
    else
      r.EnumerateFiles(path, -1)
      local i, found = 0, false
      while true do
        local f = r.EnumerateFiles(path, i)
        if not f then break end
        i = i + 1
        if is_script(f) then out[#out + 1], found = core.join(path, f), true end
      end
      if not found then skipped = skipped + 1 end
    end
  end
  return out, skipped
end

-- Returns the command IDs that were added and the names that REAPER refused.
function M.add(paths, section)
  local ids, failed = {}, {}
  for i, path in ipairs(paths) do
    local id = r.AddRemoveReaScript(true, section, path, i == #paths)
    if id > 0 then ids[#ids + 1] = id else failed[#failed + 1] = base(path) end
  end
  return ids, failed
end

local FILTER = "ReaScript files (*.lua;*.eel;*.py)\0*.lua;*.eel;*.py\0\0"

-- Several files can be chosen with js_ReaScriptAPI, one without it.
function M.choose_files()
  if not r.JS_Dialog_BrowseForOpenFiles then
    local ok, path = r.GetUserFileNameForRead(core.join(M.scripts_dir(), ""), "Load ReaScript", "lua")
    return ok and { path } or {}
  end
  local ok, list = r.JS_Dialog_BrowseForOpenFiles("Load ReaScript", M.scripts_dir(), "", FILTER, true)
  if ok ~= 1 then return {} end
  local parts = {}
  for p in list:gmatch("[^\0]+") do parts[#parts + 1] = p end
  if #parts < 2 then return parts end
  -- The folder first, then the names. On a Mac, every part is a full path.
  local out, dir = {}, parts[1]
  local full = list:sub(1, 1) == "\0"
  for i = full and 1 or 2, #parts do
    local p = parts[i]
    out[#out + 1] = (full or p:match("^/") or p:match("^%a:[/\\]")) and p or core.join((dir:gsub("[/\\]+$", "")), p)
  end
  return out
end

-- Creates an empty script where the user wants it. Never overwrites a file.
-- Returns its path, or nil and a message (no message when the user cancels).
function M.create_file()
  local ok, path = r.JS_Dialog_BrowseForSaveFile("New ReaScript", M.scripts_dir(), "", FILTER)
  if ok ~= 1 or path == "" then return nil end
  path = core.join(path)
  if not is_script(path) then path = path .. ".lua" end
  if r.file_exists(path) then return nil, "This file already exists, nothing was changed: use Load ReaScript to add it." end
  local done, err = core.write(path, "")
  if not done then return nil, "Could not create the file: " .. tostring(err) end
  return path
end

return M
