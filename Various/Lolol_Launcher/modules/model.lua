-- model.lua : the list shown in the window (rows, filter, sort, selection)
-- and the actions applied to it (open, grey, remove...).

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

function M.is_greyed(row) return M.data.greyed[row.key] == true end
-- A removed line stores the file's modification date at removal time.
-- If the project is saved again later (newer date), the line comes back.
function M.is_hidden(row)
  local h = M.data.hidden[row.key]
  if h == nil then return false end
  if type(h) == "number" and row.modified and row.modified > h then return false end
  return true
end

-- Group used to keep greyed / missing lines at the bottom whatever the sort:
-- 0 = normal, 1 = greyed, 2 = missing (only when the matching setting is on).
local function group(row)
  local s = M.data.settings
  if s.missing_last and not row.exists then return 2 end
  if s.greyed_last and M.is_greyed(row) then return 1 end
  return 0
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

function M.selection_count() return #M.selected_rows() end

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

function M.clear_selection() M.selection, M.anchor = {}, nil end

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
function M.missing_rows()
  local out = {}
  for _, r in ipairs(M.view) do if not r.exists then out[#out + 1] = r end end
  return out
end

-- Grey state: if every given row is already greyed -> un-grey, else grey them all.
function M.toggle_grey(rows)
  if #rows == 0 then return end
  local all = true
  for _, r in ipairs(rows) do if not M.is_greyed(r) then all = false; break end end
  History.push(M.data, all and "ungrey" or "grey")
  for _, r in ipairs(rows) do M.data.greyed[r.key] = (not all) or nil end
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
  local c = { total = #M.view, missing = 0, greyed = 0 }
  for _, r in ipairs(M.view) do
    if not r.exists then c.missing = c.missing + 1 end
    if M.is_greyed(r) then c.greyed = c.greyed + 1 end
  end
  return c
end

return M
