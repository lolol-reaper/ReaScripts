-- @noindex
-- logic.lua : REAPER recent list, templates, the list model (favorites, removed lines), undo history, launch with REAPER.
-- Each part below is a module, loaded with require("<name>") as usual.

---------------------------------------------------------------- recent

package.preload["recent"] = function(...)
-- recent.lua : reads REAPER's recent project list from reaper.ini.
-- REAPER stores it in the [Recent] section as recent01=..., recent02=...
-- The highest number is the most recent project (top of REAPER's Recent menu),
-- so the list is returned from the highest number down.
-- This module only reads the file, it never writes reaper.ini.

local P = require("platform")

local Recent = {}

function Recent.list()
  local paths, seen = {}, {}
  local f = io.open(reaper.get_ini_file(), "r")
  if not f then return paths end
  local in_section, entries = false, {}
  for line in f:lines() do
    local section = line:match("^%s*%[(.-)%]")
    if section then
      in_section = (section:lower() == "recent")
    elseif in_section then
      local n, path = line:match("^%s*[Rr]ecent(%d+)%s*=%s*(.-)%s*$")
      if n and path ~= "" then entries[#entries + 1] = { n = tonumber(n), path = path } end
    end
  end
  f:close()
  table.sort(entries, function(a, b) return a.n > b.n end)
  for _, e in ipairs(entries) do
    local k = P.key(e.path)
    if not seen[k] then
      seen[k] = true
      paths[#paths + 1] = P.normalize(e.path)
    end
  end
  return paths
end

return Recent
end

---------------------------------------------------------------- templates

package.preload["templates"] = function(...)
-- templates.lua : lists the project templates (.RPP) of
-- <REAPER resource>/ProjectTemplates (and its sub folders if enabled).

local P = require("platform")

local Templates = {}

function Templates.folder()
  return P.join(reaper.GetResourcePath(), "ProjectTemplates")
end

function Templates.list(recursive)
  local files = P.scan(Templates.folder(), "rpp", recursive)
  table.sort(files, function(a, b) return a:lower() < b:lower() end)
  return files
end

return Templates
end

---------------------------------------------------------------- history

package.preload["history"] = function(...)
-- history.lua : undo / redo for line states (favorites and removed lines).
-- Each action pushes a snapshot of the state taken *before* the change.

local Storage = require("storage")
local Config  = require("config")

local History = { undo_stack = {}, redo_stack = {} }

local function snapshot(data, label)
  return { label = label, favs = Storage.deep_copy(data.favs), hidden = Storage.deep_copy(data.hidden) }
end

local function restore(data, snap)
  data.favs, data.hidden = Storage.deep_copy(snap.favs), Storage.deep_copy(snap.hidden)
end

-- Call before modifying data.favs / data.hidden.
function History.push(data, label)
  local u = History.undo_stack
  u[#u + 1] = snapshot(data, label)
  if #u > Config.UNDO_MAX then table.remove(u, 1) end
  History.redo_stack = {}
end

function History.can_undo() return #History.undo_stack > 0 end
function History.can_redo() return #History.redo_stack > 0 end

function History.undo(data)
  local snap = table.remove(History.undo_stack)
  if not snap then return false end
  History.redo_stack[#History.redo_stack + 1] = snapshot(data, snap.label)
  restore(data, snap)
  return true
end

function History.redo(data)
  local snap = table.remove(History.redo_stack)
  if not snap then return false end
  History.undo_stack[#History.undo_stack + 1] = snapshot(data, snap.label)
  restore(data, snap)
  return true
end

return History
end

---------------------------------------------------------------- model

package.preload["model"] = function(...)
-- model.lua : the list shown in the window (rows, filter, sort, selection)
-- and the actions applied to it (open, favorite, remove...).

local P         = require("platform")
local History   = require("history")
local Recent    = require("recent")
local Templates = require("templates")

local M = {
  data      = nil,          -- persistent data (see storage.lua)
  tab       = "recent",     -- "recent" | "templates"
  rows      = {},           -- all rows of the current tab
  view      = {},           -- filtered + sorted rows (what is drawn)
  filter    = "",
  sort      = nil,          -- { col = "name", asc = true } or nil (natural order)
  selection = {},           -- [row.key] = true
  anchor    = nil,          -- key of the last clicked row (Shift+click range)
  dirty     = true,         -- view must be rebuilt
}

local function make_row(path, order)
  local st = P.stat(path)
  local exists = P.exists(path)
  return {
    path = path, key = P.key(path), order = order,
    name = P.stem(path), dir = P.dirname(path),
    exists = exists,
    size = exists and st.size or nil, modified = st.modified, created = st.created,
  }
end

local function load_sort() M.sort = M.data.layout.sort[M.tab] or nil end

function M.init(data) M.data = data end

function M.refresh()
  if M.sort == nil then load_sort() end
  local list = (M.tab == "recent") and Recent.list()
    or Templates.list(M.data.settings.templates_subdirs)
  M.rows = {}
  for i, path in ipairs(list) do M.rows[#M.rows + 1] = make_row(path, i) end
  -- drop selected keys that no longer exist
  local present = {}
  for _, r in ipairs(M.rows) do present[r.key] = true end
  for k in pairs(M.selection) do if not present[k] then M.selection[k] = nil end end
  M.dirty = true
end

function M.set_tab(tab)
  if tab == M.tab then return end
  M.tab, M.selection, M.anchor = tab, {}, nil
  load_sort()
  M.refresh()
end

function M.set_filter(text) if text ~= M.filter then M.filter = text; M.dirty = true end end
-- The sort of each tab is remembered in data.layout.sort.
function M.set_sort(col, asc)
  M.sort = col and { col = col, asc = asc } or nil
  M.data.layout.sort[M.tab] = M.sort or false
  M.dirty = true
end

function M.is_fav(row) return M.data.favs[row.key] == true end
-- A removed line stores the file's modification date at removal time.
-- If the project is saved again later (newer date), the line comes back.
function M.is_hidden(row)
  local h = M.data.hidden[row.key]
  if h == nil then return false end
  if type(h) == "number" and row.modified and row.modified > h then return false end
  return true
end

-- Group used to keep favorites at the top and missing lines at the bottom,
-- whatever the sort: 0 = favorite, 1 = normal, 2 = missing (when the settings are on).
local function group(row)
  local s = M.data.settings
  if s.favs_first and M.is_fav(row) then return 0 end
  if s.missing_last and not row.exists then return 2 end
  return 1
end

-- Rebuild M.view from M.rows (filter, hidden lines, sort).
local function compare(col, asc)
  return function(a, b)
    local ga, gb = group(a), group(b)
    if ga ~= gb then return ga < gb end
    if not col then return a.order < b.order end
    local va, vb
    if col == "name" then va, vb = a.name:lower(), b.name:lower()
    elseif col == "path" then va, vb = a.path:lower(), b.path:lower()
    elseif col == "rank" then va, vb = a.order, b.order
    else va, vb = a[col] or -1, b[col] or -1 end
    if va == vb then return a.order < b.order end
    if asc then return va < vb else return va > vb end
  end
end

function M.update_view()
  if not M.dirty then return end
  local f = M.filter:lower()
  local words = {}
  for w in f:gmatch("%S+") do words[#words + 1] = w end
  M.view = {}
  -- Recent tab: only the N most recent lines (removed lines don't count)
  local limit = (M.tab == "recent") and M.data.settings.max_recent or math.huge
  local kept = 0
  for _, r in ipairs(M.rows) do
    local ok = not M.is_hidden(r)
    if ok then
      kept = kept + 1
      if kept > limit then break end
    end
    if ok and #words > 0 then
      local hay = (r.name .. " " .. r.path):lower()
      for _, w in ipairs(words) do
        if not hay:find(w, 1, true) then ok = false; break end
      end
    end
    if ok then M.view[#M.view + 1] = r end
  end
  if M.sort then table.sort(M.view, compare(M.sort.col, M.sort.asc))
  else table.sort(M.view, compare(nil)) end
  M.dirty = false
end

---------------------------------------------------------------- selection

function M.is_selected(row) return M.selection[row.key] == true end

function M.selected_rows()
  local out = {}
  for _, r in ipairs(M.view) do if M.selection[r.key] then out[#out + 1] = r end end
  return out
end


local function index_of(key)
  for i, r in ipairs(M.view) do if r.key == key then return i end end
end

-- Click handling: plain = single, ctrl = toggle, shift = range.
function M.click(row, ctrl, shift)
  if shift and M.anchor and index_of(M.anchor) then
    local a, b = index_of(M.anchor), index_of(row.key)
    if a > b then a, b = b, a end
    if not ctrl then M.selection = {} end
    for i = a, b do M.selection[M.view[i].key] = true end
  elseif ctrl then
    M.selection[row.key] = (not M.selection[row.key]) or nil
    M.anchor = row.key
  else
    M.selection = { [row.key] = true }
    M.anchor = row.key
  end
end

function M.select_all()
  M.selection = {}
  for _, r in ipairs(M.view) do M.selection[r.key] = true end
end


-- Arrow keys: move the single selection.
function M.move_selection(delta, extend)
  if #M.view == 0 then return end
  local cur = M.anchor and index_of(M.anchor) or 0
  local nxt = math.max(1, math.min(#M.view, cur + delta))
  if extend then M.selection[M.view[nxt].key] = true
  else M.selection = { [M.view[nxt].key] = true } end
  M.anchor = M.view[nxt].key
  return nxt
end

---------------------------------------------------------------- actions

-- Missing lines shown in the list (so the counter matches what is removed)
-- Favorite: if every given row is already a favorite -> remove them, else add them all.
function M.toggle_fav(rows)
  if #rows == 0 then return end
  local all = true
  for _, r in ipairs(rows) do if not M.is_fav(r) then all = false; break end end
  History.push(M.data, all and "unfav" or "fav")
  for _, r in ipairs(rows) do M.data.favs[r.key] = (not all) or nil end
  M.dirty = true
  return true
end

-- Removing only hides the line in the launcher (reaper.ini is never modified).
function M.remove(rows)
  if #rows == 0 then return end
  History.push(M.data, "remove")
  for _, r in ipairs(rows) do
    M.data.hidden[r.key] = r.modified or 0
    M.selection[r.key] = nil
  end
  M.dirty = true
  return true
end

function M.undo() if History.undo(M.data) then M.dirty = true; return true end end
function M.redo() if History.redo(M.data) then M.dirty = true; return true end end

-- Open one project / template. Returns true if it was opened.
function M.open(row, new_tab)
  if not row or not row.exists then return false end
  if new_tab then reaper.Main_OnCommand(40859, 0) end   -- New project tab
  if M.tab == "templates" then
    reaper.Main_openProject("template:" .. row.path)
  else
    reaper.Main_openProject(row.path)
  end
  return true
end

-- Open several rows: the first one in the current tab (or a new tab if
-- `new_tab`), every other one in its own new tab. Missing files are skipped.
-- (app.lua passes a single row for "Open" and all rows for "Open in new tab".)
-- Returns the number of projects opened.
function M.open_rows(rows, new_tab)
  local n = 0
  for _, r in ipairs(rows) do
    if r.exists and M.open(r, new_tab or n > 0) then n = n + 1 end
  end
  return n
end

-- Counters for the status line (lines currently shown in the list)
function M.counts()
  local c = { total = #M.view, missing = 0 }
  for _, r in ipairs(M.view) do
    if not r.exists then c.missing = c.missing + 1 end
  end
  return c
end

return M
end

---------------------------------------------------------------- startup

package.preload["startup"] = function(...)
-- startup.lua : "Launch with REAPER" option.
-- Adds (or removes) a small marked block in Scripts/__startup.lua that runs this
-- script when REAPER starts. Nothing else in __startup.lua is touched.

local P = require("platform")

local Startup = {}
local TAG_BEGIN = "-- Lolol_Launcher BEGIN"     -- same markers as the other Lolol scripts
local TAG_END   = "-- Lolol_Launcher END"
-- markers of 0.9.33 and older, still recognised (and replaced, see Startup.migrate)
local OLD_BEGIN = "-- >>> Lolol Launcher (added by the script, do not edit)"
local OLD_END   = "-- <<< Lolol Launcher"
local EXT = "Lolol_Launcher"

local function file() return P.join(P.join(reaper.GetResourcePath(), "Scripts"), "__startup.lua") end

local function read()
  local f = io.open(file(), "r"); if not f then return "" end
  local s = f:read("a"); f:close(); return s or ""
end

local function strip_one(s, tb, te)
  local a = s:find(tb, 1, true); if not a then return s end
  local _, b = s:find(te, a, true); if not b then return s end
  if s:sub(b + 1, b + 1) == "\n" then b = b + 1 end
  return s:sub(1, a - 1) .. s:sub(b + 1)
end
local function strip(s) return strip_one(strip_one(s, TAG_BEGIN, TAG_END), OLD_BEGIN, OLD_END) end

function Startup.enabled()
  local s = read()
  return s:find(TAG_BEGIN, 1, true) ~= nil or s:find(OLD_BEGIN, 1, true) ~= nil
end

-- Block written with the old markers: only its two marker lines are replaced
function Startup.migrate()
  local s = read()
  local a, a2 = s:find(OLD_BEGIN, 1, true); if not a then return end
  local b, b2 = s:find(OLD_END, a2 + 1, true); if not b then return end
  s = s:sub(1, a - 1) .. TAG_BEGIN .. s:sub(a2 + 1, b - 1) .. TAG_END .. s:sub(b2 + 1)
  local f = io.open(file(), "w"); if not f then return end
  f:write(s); f:close()
end

-- true: add the block, false: remove it. Returns true when done.
function Startup.set(on)
  local s = strip(read())
  if on then
    local _, _, section, cmd = reaper.get_action_context()
    local name = reaper.ReverseNamedCommandLookup(cmd)
    if not name or name == "" then return false end
    if s ~= "" and s:sub(-1) ~= "\n" then s = s .. "\n" end
    s = s .. TAG_BEGIN .. "\n"
      .. ('reaper.SetExtState("%s", "at_start", "1", false)\n'):format(EXT)
      .. ('reaper.Main_OnCommand(reaper.NamedCommandLookup("_%s"), 0)\n'):format(name)
      .. TAG_END .. "\n"
  end
  local f = io.open(file(), "w"); if not f then return false end
  f:write(s); f:close()
  return true
end

-- Was this run started by REAPER at launch? (flag cleared at once)
function Startup.from_start()
  local v = reaper.GetExtState(EXT, "at_start") == "1"
  if v then reaper.DeleteExtState(EXT, "at_start", false) end
  return v
end

-- Is a project already loaded (saved project with a file, in any tab)?
function Startup.project_loaded()
  local i = 0
  while true do
    local proj, path = reaper.EnumProjects(i)
    if not proj then return false end
    if path and path ~= "" then return true end
    i = i + 1
  end
end

return Startup
end

return true
