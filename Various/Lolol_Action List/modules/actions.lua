-- @noindex
local App = ...
local r, core = reaper, App.core
local M = { sec = {}, version = 0 }

M.sections = {
  { 0, "Main" }, { 100, "Main (alt recording)" }, { 32060, "MIDI Editor" }, { 32061, "MIDI Event List Editor" },
  { 32062, "MIDI Inline Editor" }, { 32063, "Media Explorer" }, { 32065, "Crossfade Editor" },
}
M.section_name = {}
for _, s in ipairs(M.sections) do M.section_name[s[1]] = s[2] end

local cycle_ids = {
  { "S&M_CYCLACTION_", 0, "Main_Cyclactions" }, { "S&M_MAIN_ALT_CYCLACTION", 100, "MainAlt_Cyclactions" },
  { "S&M_MEDIAEX_CYCLACTION", 32063, "MediaEx_Cyclactions" }, { "S&M_ME_PIANO_CYCLACTION", 32060, "ME_Piano_Cyclactions" },
  { "S&M_ME_LIST_CYCLACTION", 32061, "ME_List_Cyclactions" }, { "S&M_ME_INLINE_CYCLACTION", 32062, "ME_Inline_Cyclactions" },
  { "S&M_CE_CYCLACTION", 32065, "CE_Cyclactions" },
}

---------------------------------------------------------------- key map files (read only)
function M.tokens(line)
  local out, i = {}, 1
  while true do
    i = line:find("%S", i)
    if not i then return out end
    local q = line:sub(i, i)
    if q == '"' or q == "'" or q == "`" then
      local e = line:find(q, i + 1, true) or #line + 1
      out[#out + 1] = line:sub(i + 1, e - 1)
      i = e + 1
    else
      local e = line:find("%s", i) or #line + 1
      out[#out + 1] = line:sub(i, e - 1)
      i = e
    end
  end
end

local function has_content(path)
  return r.EnumerateFiles(path, 0) ~= nil or r.EnumerateSubdirectories(path, 0) ~= nil
end

-- A missing file on a disk that is not mounted is not an orphan.
local function unreachable(path)
  local p = path:gsub("\\", "/")
  if p:sub(1, 2) == "//" then return not has_content(p:match("^//[^/]+/[^/]+") or p) end
  while true do
    p = p:match("^(.*)/[^/]*$")
    if not p then return true end
    if p == "" then return true end
    if has_content(p) then break end
  end
  return p == "/mnt" or p == "/media" or p:match("^/media/[^/]+$") ~= nil
    or p == "/run/media" or p:match("^/run/media/[^/]+$") ~= nil or p == "/Volumes"
end

local function script_info(rel)
  local s = { rel = rel }
  s.abs = (rel:match("^/") or rel:match("^%a:[/\\]") or rel:match("^\\\\")) and core.join(rel)
    or core.join(r.GetResourcePath(), "Scripts", rel)
  if not r.file_exists(s.abs) then
    if s.abs == core.join(rel) and unreachable(rel) then s.away = true else s.orphan = true end
  end
  return s
end

local function read_files()
  local kb = { scr = {}, act = {}, uses = {}, holders = {} }
  local s = core.read(core.join(r.GetResourcePath(), "reaper-kb.ini")) or ""
  for line in s:gmatch("[^\r\n]+") do
    local tag = line:sub(1, 4)
    if tag == "SCR " or tag == "ACT " then
      local t = M.tokens(line)
      local sec, name = tonumber(t[3]), t[4]
      if sec and name and t[5] then
        if tag == "SCR " then
          if t[6] then kb.scr[name] = { rel = t[6], sec = sec } end
        else
          local cmds = {}
          for i = 6, #t do cmds[#cmds + 1] = t[i] end
          kb.act[name] = { name = t[5], sec = sec, cmds = cmds }
        end
      end
    end
  end
  local cyc = core.read(core.join(r.GetResourcePath(), "S&M_Cyclactions.ini")) or ""
  local cur, ver, defs
  local function flush()
    if not cur then return end
    for n, def in pairs(defs) do
      if ver < 3 then def = def:gsub(",", "|") end
      local cmds, name = {}, nil
      for part in (def .. "|"):gmatch("(.-)|") do
        if not name then name = part:gsub("^[#$]", "")
        elseif part:match("^%d+$") or part:match("^_") then
          if part ~= "65535" then cmds[#cmds + 1] = part end
        end
      end
      if name ~= "no-op" then kb.act[cur[1] .. n] = { name = name, sec = cur[2], cmds = cmds, cycle = true } end
    end
  end
  for line in cyc:gmatch("[^\r\n]+") do
    local h = line:match("^%[(.-)%]")
    if h then
      flush()
      cur, ver, defs = nil, 1, {}
      for _, c in ipairs(cycle_ids) do if c[3] == h then cur = c end end
    elseif cur then
      local k, v = line:match("^(.-)=(.*)$")
      if k == "Version" then ver = tonumber(v) or 1 end
      local n = k and k:match("^Action(%d+)$")
      if n then defs[n] = v:gsub('^"(.*)"$', "%1"):gsub("^`(.*)`$", "%1") end
    end
  end
  flush()
  for id, a in pairs(kb.act) do
    local seen = {}
    for _, c in ipairs(a.cmds) do
      if not seen[c] then
        seen[c] = true
        local k = c:sub(1, 1) == "_" and c or ((a.sec == 100 and 0 or a.sec) .. ":" .. c)
        local u = kb.uses[k] or {}
        kb.uses[k] = u
        u[#u + 1] = a
      end
    end
  end
  return kb
end

function M.kind_of(named)
  if not named then return "native" end
  local kb = M.kb
  if kb.scr[named] or named:match("^RS%x+") then return "script" end
  if named:find("CYCLACTION", 1, true) then
    for _, c in ipairs(cycle_ids) do if named:sub(1, #c[1]) == c[1] then return "cycle" end end
  end
  if kb.act[named] or named:match("^%x+$") and #named == 32 then return "custom" end
  return "ext"
end

M.type_name = { native = "Native", script = "Script", ext = "Extension", custom = "Custom", cycle = "Cycle" }

local function script_of(named)
  local e = M.kb.scr[named]
  if not e then return nil end
  if not e.info then e.info = script_info(e.rel) end
  return e.info
end

---------------------------------------------------------------- content of custom and cycle actions
local function text_of(id, sec)
  local s = r.kbd_getTextFromCmd(id, r.SectionFromUniqueID(sec))
  if (not s or s == "") and sec ~= 0 then s = r.kbd_getTextFromCmd(id, r.SectionFromUniqueID(0)) end
  return s ~= "" and s or nil
end

local function describe(cmd, sec)
  local named = cmd:match("^_(.+)$")
  local id = named and r.NamedCommandLookup(cmd) or tonumber(cmd)
  local o = { cmd = cmd, kind = M.kind_of(named) }
  local name = id and id > 0 and text_of(id, sec)
  if named and id == 0 or not name then o.missing = true end
  if o.kind == "script" then
    local s = script_of(named)
    if s and s.orphan then o.missing = true end
  end
  o.name = name or cmd
  return o
end

-- Returns the steps of an action and the set of kinds found inside, at any depth.
function M.content(named, guard)
  local a = M.kb.act[named]
  if not a then return nil end
  if a.steps then return a.steps, a.has end
  guard = guard or {}
  if guard[named] then return {}, {} end
  guard[named] = true
  local steps, has = {}, {}
  for i, c in ipairs(a.cmds) do
    local d = describe(c, a.sec)
    steps[i] = d
    has[d.kind] = true
    if d.missing then has.missing = true end
    if d.kind == "custom" or d.kind == "cycle" then
      local _, inner = M.content(c:sub(2), guard)
      for k in pairs(inner or {}) do has[k] = true end
    end
  end
  guard[named] = nil
  if next(guard) == nil then a.steps, a.has = steps, has end
  return steps, has
end

function M.used_in(a)
  return M.kb.uses[a.named and a.cmd or ((a.sec == 100 and 0 or a.sec) .. ":" .. a.cmd)] or {}
end

---------------------------------------------------------------- one action
function M.refresh_text(a)
  local m = core.meta(a.key)
  a.comment = m and m.c or ""
  local t = {}
  if m and m.t then t[#t + 1] = table.concat(m.t, ", ") end
  a.tags = table.concat(t, " ")
  a.hay = core.norm(a.name .. "\n" .. a.cmd .. "\n" .. a.comment .. "\n" .. a.tags .. "\n" .. (a.script and a.script.rel or ""))
end

function M.touch(a)
  if a then M.refresh_text(a) end
  M.version = M.version + 1
  core.dirty()
end

function M.read_shortcuts(a)
  local sec, list = r.SectionFromUniqueID(a.sec), {}
  for i = 0, r.CountActionShortcuts(sec, a.id) - 1 do
    local ok, d = r.GetActionShortcutDesc(sec, a.id, i)
    list[#list + 1] = ok and d or "?"
  end
  a.shorts, a.short_txt = list, table.concat(list, ", ")
end

function M.state(a, now)
  now = now or r.time_precise()
  if not a.st_at or now - a.st_at > 0.25 then
    a.st, a.st_at = r.GetToggleCommandStateEx(a.sec, a.id), now
  end
  return a.st
end

---------------------------------------------------------------- loading, spread over several frames
local budget_end = 0
local function breathe() if r.time_precise() > budget_end then coroutine.yield() end end

local function path_text(a)
  local s = a.script
  if not s then return "" end
  return s.orphan and "! File not found: " .. s.rel or s.away and "! Location not reachable: " .. s.rel or s.rel
end

-- The file of a script may be deleted or put back while the list is shown.
-- Looks again at the disk, updates the list if needed and returns true when the file is missing.
function M.missing(a)
  local s = a.script
  if not s then return false end
  s.seen = r.time_precise()
  local gone = not r.file_exists(s.abs)
  if gone ~= ((s.orphan or s.away) == true) then
    local now = script_info(s.rel)
    s.orphan, s.away = now.orphan, now.away
    for _, S in pairs(M.sec) do
      for _, x in pairs(S.bykey) do if x.script == s then x.path = path_text(x) end end
    end
    M.version = M.version + 1
  end
  return gone
end

local function loader(S)
  local ptr, i = r.SectionFromUniqueID(S.id), 0
  if ptr then
    while true do
      local id, name = r.kbd_enumerateActions(ptr, i)
      if not id or id <= 0 then break end
      i = i + 1
      if name and name ~= "" and not S.byid[id] then
        local named = r.ReverseNamedCommandLookup(id)
        if named == "" then named = nil end
        local cmd = named and "_" .. named or tostring(id)
        local a = { id = id, name = name, named = named, cmd = cmd, sec = S.id, key = S.id .. ":" .. cmd, kind = M.kind_of(named) }
        if a.kind == "script" then a.script = script_of(named) end
        a.path = path_text(a)
        a.low = core.norm(name)
        M.refresh_text(a)
        S.list[i], S.byid[id], S.bykey[a.key] = a, a, a
        S.count = i
      end
      breathe()
    end
  end
  local list = {}
  for k = 1, i do if S.list[k] then list[#list + 1] = S.list[k] end end
  S.list = list
  for _, a in ipairs(list) do
    if a.kind == "custom" or a.kind == "cycle" then
      local _, has = M.content(a.named)
      a.has = has
      breathe()
    end
  end
  S.ready = true
  M.version = M.version + 1
  coroutine.yield()
  for _, a in ipairs(list) do
    if not a.shorts then M.read_shortcuts(a) end
    breathe()
  end
  S.keys_ready = true
  M.version = M.version + 1
end

function M.section(id)
  local S = M.sec[id]
  if not S then
    if not M.kb then M.kb = read_files() end
    S = { id = id, list = {}, byid = {}, bykey = {}, count = 0 }
    S.co = coroutine.create(loader)
    M.sec[id] = S
  end
  return S
end

function M.work(S)
  if not S.co then return end
  budget_end = r.time_precise() + (S.ready and 0.006 or 0.020)
  local ok, err = coroutine.resume(S.co, S)
  if not ok then error(err, 0) end
  if coroutine.status(S.co) == "dead" then S.co = nil end
end

function M.reload()
  M.sec, M.kb = {}, nil
  M.version = M.version + 1
end

-- After a shortcut change, another action may have lost its key: read them all again.
function M.reread_shortcuts(S)
  S.keys_ready = false
  S.co = coroutine.create(function()
    for _, a in ipairs(S.list) do M.read_shortcuts(a) breathe() end
    S.keys_ready = true
    M.version = M.version + 1
  end)
end

function M.run(a)
  if a.sec == 0 or a.sec == 100 then
    r.Main_OnCommandEx(a.id, 0, 0)
  elseif a.sec == 32060 or a.sec == 32061 then
    if not r.MIDIEditor_LastFocused_OnCommand(a.id, a.sec == 32061) then
      return false, "Open the matching MIDI editor view first."
    end
  else
    return false, "Actions of this section can only be run from their own window."
  end
  local runs = core.store.runs
  local e = runs[a.key] or { n = 0, last = 0 }
  e.n, e.last = e.n + 1, os.time()
  runs[a.key] = e
  M.version = M.version + 1
  core.dirty()
  return true
end

return M
