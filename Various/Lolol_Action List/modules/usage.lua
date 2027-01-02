-- @noindex
local App = ...
local r, core, act = reaper, App.core, App.actions
local M = { ready = false, files = 0 }
local MAX_FILE, MAX_FILES, MAX_DEPTH = 4 * 1024 * 1024, 20000, 8

-- Only these kinds can be cleaned up. Native and extension actions are not looked at.
M.kinds = { script = true, custom = true, cycle = true }

local co, source, budget_end
local function breathe() if r.time_precise() > budget_end then coroutine.yield() end end

local function add(named, label, from)
  local a = M.places[named]
  if not a then a = {} M.places[named] = a end
  for _, p in ipairs(a) do if p.label == label then return end end
  a[#a + 1] = { label = label, from = from }
end

-- Looks for the command IDs written in a text.
local function ids(text, f)
  if text:find("_RS", 1, true) then
    for id in text:gmatch("_(RS%x[%x_]*)") do if M.known[id] then f(id) end end
  end
  if text:find("CYCLACTION", 1, true) then
    for id in text:gmatch("_(S&M_[%u_]*CYCLACTION_?%d+)") do if M.known[id] then f(id) end end
  end
  for id in text:gmatch("_(%x%x%x%x%x%x%x%x+)") do if #id == 32 and M.known[id] then f(id) end end
end

local function read(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local size = f:seek("end") or 0
  if size == 0 or size > MAX_FILE then f:close() return nil end
  f:seek("set", 0)
  local s = f:read("a")
  f:close()
  return s
end

local function scan(path, label, code)
  local s = read(path)
  M.files = M.files + 1
  if not s then return end
  ids(s, function(id) add(id, label, path) end)
  if code then
    -- A script can also be loaded by its file name.
    for dot, stop in s:gmatch("()%.%a%a%a?()[\"'%]]") do
      local name = s:sub(math.max(1, dot - 120), stop - 1):match("([^/\\\"'%[%]\r\n]+)$")
      local list = name and M.by_file[name:lower()]
      if list then for _, id in ipairs(list) do add(id, label .. " (file name)", path) end end
    end
  end
end

local CODE = { lua = true, eel = true, py = true }
local DATA = { ini = true, txt = true, json = true, cfg = true, dat = true }

local function walk(dir, rel, depth)
  if depth > MAX_DEPTH or M.files > MAX_FILES then return end
  local i = 0
  while true do
    local f = r.EnumerateFiles(dir, i)
    if not f then break end
    i = i + 1
    local ext = (f:match("%.(%w+)$") or ""):lower()
    if CODE[ext] then scan(core.join(dir, f), "Script: " .. rel .. f, true)
    elseif DATA[ext] then scan(core.join(dir, f), "File: Scripts/" .. rel .. f) end
    breathe()
  end
  local subs = {}
  i = 0
  while true do
    local d = r.EnumerateSubdirectories(dir, i)
    if not d then break end
    i = i + 1
    if d:sub(1, 1) ~= "." then subs[#subs + 1] = d end
  end
  for _, d in ipairs(subs) do
    local p = core.join(dir, d)
    if p ~= core.data_dir then walk(p, rel .. d .. "/", depth + 1) end
  end
end

local function search()
  local res = r.GetResourcePath()
  M.known, M.by_file = {}, {}
  for id, e in pairs(act.kb.scr) do
    M.known[id] = true
    local name = (e.rel:match("([^/\\]+)$") or e.rel):lower()
    M.by_file[name] = M.by_file[name] or {}
    table.insert(M.by_file[name], id)
  end
  for id in pairs(act.kb.act) do M.known[id] = true end

  -- toolbars and menus: the name of the toolbar is the section of the file
  local section = "?"
  for line in (read(core.join(res, "reaper-menu.ini")) or ""):gmatch("[^\r\n]+") do
    section = line:match("^%[(.-)%]") or section
    ids(line, function(id) add(id, "Toolbar or menu: " .. section) end)
  end
  M.files = M.files + 1
  breathe()
  for _, f in ipairs { "reaper-mouse.ini" } do
    ids(read(core.join(res, f)) or "", function(id) add(id, "Mouse modifier") end)
  end
  -- settings of REAPER and of the extensions
  local i = 0
  while true do
    local f = r.EnumerateFiles(res, i)
    if not f then break end
    i = i + 1
    local low = f:lower()
    if low:match("%.ini$") and not low:match("^reaper%-kb") and not low:match("^reaper%-menu") and not low:match("^reaper%-mouse")
      and not low:match("^s&m_cyclactions") then
      scan(core.join(res, f), "Settings: " .. f)
    end
    breathe()
  end
  i = 0
  while true do
    local f = r.EnumerateFiles(core.join(res, "OSC"), i)
    if not f then break end
    i = i + 1
    scan(core.join(res, "OSC", f), "OSC: " .. f)
    breathe()
  end
  walk(core.join(res, "Scripts"), "", 0)
  M.known, M.by_file = nil, nil
  M.ready = true
  act.version = act.version + 1
end

function M.reset() M.ready, M.places, M.files, co = false, nil, 0, nil end

-- Call on every frame while the result is needed. Returns true when it is there.
function M.work()
  if source ~= act.kb then M.reset() source = act.kb end
  if M.ready then return true end
  if not co then
    M.places, M.files = {}, 0
    co = coroutine.create(search)
  end
  budget_end = r.time_precise() + 0.015
  local ok, err = coroutine.resume(co)
  if not ok then co = nil error(err, 0) end
  return M.ready
end

function M.valid() return M.ready and source == act.kb end

-- Everything known about an action, as short texts.
function M.of(a)
  local out = {}
  for _, u in ipairs(act.used_in(a)) do
    if not (a.named and act.kb.act[a.named] == u) then out[#out + 1] = (u.cycle and "Cycle action: " or "Custom action: ") .. u.name end
  end
  if M.valid() and a.named then
    for _, p in ipairs(M.places[a.named] or {}) do
      if not (a.script and p.from == a.script.abs) then out[#out + 1] = p.label end
    end
  end
  return out
end

-- The files in the folders below a script (lib, modules...) are its own.
local function own_file(a, from)
  local dir = a.script.abs:match("^(.*[/\\])") or ""
  return from:sub(1, #dir) == dir and from:sub(#dir + 1):find("[/\\]") ~= nil and not dir:find("[/\\]Scripts[/\\]$")
end

-- Everything that stops working when the file of this script is deleted. Its own files do not count.
-- The same file can be loaded in several sections, each time with its own ID and shortcuts.
function M.elsewhere(a)
  local out, seen = {}, {}
  local function put(s) if not seen[s] then seen[s] = true out[#out + 1] = s end end
  for id, e in pairs(act.kb.scr) do
    if id == a.named or core.join(e.rel) == core.join(a.script.rel) then
      local sec = r.SectionFromUniqueID(e.sec)
      local cmd = r.NamedCommandLookup("_" .. id)
      for i = 0, (sec and cmd > 0) and r.CountActionShortcuts(sec, cmd) - 1 or -1 do
        local ok, d = r.GetActionShortcutDesc(sec, cmd, i)
        put("Shortcut: " .. (ok and d or "?") .. (e.sec ~= 0 and " (" .. (act.section_name[e.sec] or e.sec) .. ")" or ""))
      end
      for _, u in ipairs(act.used_in { named = id, cmd = "_" .. id, sec = e.sec }) do
        put((u.cycle and "Cycle action: " or "Custom action: ") .. u.name)
      end
      for _, p in ipairs(M.places[id] or {}) do
        if p.from ~= a.script.abs and not (p.from and own_file(a, p.from)) then put(p.label) end
      end
    end
  end
  return out
end

-- Files that load this script by its name: other scripts would stop working without it.
function M.loaders(a)
  local out = {}
  for _, p in ipairs(M.places and M.places[a.named] or {}) do
    local from = p.from or ""
    if p.label:find("(file name)", 1, true) and from ~= a.script.abs and not own_file(a, from) then out[#out + 1] = (p.label:gsub(" %(file name%)$", "")) end
  end
  return out
end

function M.used(a)
  if a.short_txt and a.short_txt ~= "" then return true end
  return #M.of(a) > 0
end

return M
