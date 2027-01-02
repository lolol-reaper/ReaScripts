-- @noindex
local App = ...
local r = reaper
local M = {}

---------------------------------------------------------------- JSON
local esc = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }
local function enc_str(s)
  return '"' .. s:gsub('[%c"\\]', function(c) return esc[c] or ("\\u%04x"):format(c:byte()) end) .. '"'
end

local function encode(v, ind)
  local t = type(v)
  if t == "string" then return enc_str(v) end
  if t == "boolean" then return tostring(v) end
  if t == "number" then
    if math.type(v) == "integer" then return tostring(v) end
    if v ~= v or v == math.huge or v == -math.huge then return "0" end
    return (("%.6f"):format(v):gsub(",", "."))
  end
  if t ~= "table" then return "null" end
  ind = ind or ""
  local sub, out = ind .. " ", {}
  if #v > 0 then
    for i = 1, #v do out[i] = sub .. encode(v[i], sub) end
    return "[\n" .. table.concat(out, ",\n") .. "\n" .. ind .. "]"
  end
  local keys = {}
  for k in pairs(v) do keys[#keys + 1] = tostring(k) end
  if #keys == 0 then return "{}" end
  table.sort(keys)
  for i, k in ipairs(keys) do out[i] = sub .. enc_str(k) .. ": " .. encode(v[k], sub) end
  return "{\n" .. table.concat(out, ",\n") .. "\n" .. ind .. "}"
end
M.encode = encode

function M.decode(s)
  local pos = 1
  local function fail(m) error("JSON: " .. m .. " at " .. pos, 0) end
  local function ws() pos = s:find("%S", pos) or #s + 1 end
  local unesc = { n = "\n", r = "\r", t = "\t", b = "\b", f = "\f" }
  local function str()
    local out = {}
    pos = pos + 1
    while true do
      local e = s:find('["\\]', pos)
      if not e then fail("open string") end
      out[#out + 1] = s:sub(pos, e - 1)
      if s:sub(e, e) == '"' then pos = e + 1 return table.concat(out) end
      local c = s:sub(e + 1, e + 1)
      if c == "u" then
        local n = tonumber(s:sub(e + 2, e + 5), 16)
        if not n then fail("bad escape") end
        out[#out + 1] = utf8.char(n)
        pos = e + 6
      else
        out[#out + 1] = unesc[c] or c
        pos = e + 2
      end
    end
  end
  local value
  local function seq(close, item)
    pos = pos + 1
    ws()
    if s:sub(pos, pos) == close then pos = pos + 1 return end
    while true do
      ws()
      item()
      ws()
      local c = s:sub(pos, pos)
      pos = pos + 1
      if c == close then return end
      if c ~= "," then fail("separator") end
    end
  end
  function value(depth)
    if depth > 40 then fail("too deep") end
    ws()
    local c = s:sub(pos, pos)
    if c == '"' then return str() end
    if c == "{" then
      local t = {}
      seq("}", function()
        if s:sub(pos, pos) ~= '"' then fail("key") end
        local k = str()
        ws()
        if s:sub(pos, pos) ~= ":" then fail("colon") end
        pos = pos + 1
        t[k] = value(depth + 1)
      end)
      return t
    end
    if c == "[" then
      local t = {}
      seq("]", function() t[#t + 1] = value(depth + 1) end)
      return t
    end
    for word, v in pairs { ["true"] = true, ["false"] = false } do
      if s:sub(pos, pos + #word - 1) == word then pos = pos + #word return v end
    end
    if s:sub(pos, pos + 3) == "null" then pos = pos + 4 return nil end
    local n = s:match("^%-?[%d%.eE%+%-]+", pos)
    if not n or not tonumber(n) then fail("value") end
    pos = pos + #n
    return math.tointeger(tonumber(n)) or tonumber(n)
  end
  local v = value(0)
  ws()
  if pos <= #s then fail("extra text") end
  return v
end

---------------------------------------------------------------- files
function M.read(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read("a")
  f:close()
  return s
end

function M.write(path, s)
  local f, err = io.open(path, "wb")
  if not f then return false, err end
  local ok, werr = f:write(s)
  local cok, cerr = f:close()
  return ok and cok and true or false, werr or cerr
end

-- Write to a side file first, so that a crash never leaves a half-written file.
function M.write_safe(path, s)
  local tmp = path .. ".tmp"
  local ok, err = M.write(tmp, s)
  if not ok then return false, err end
  if M.read(tmp) ~= s then return false, "disk full?" end
  if App.sep == "\\" then os.remove(path) end
  return os.rename(tmp, path)
end

-- REAPER mixes / and \ in its paths on Windows, but the file explorer only understands \.
function M.join(...)
  local p = table.concat({ ... }, App.sep)
  if App.sep == "\\" then p = p:gsub("/", "\\") end
  return p
end

---------------------------------------------------------------- text
local accents = {}
for plain, list in pairs {
  a = "àáâãäåÀÁÂÃÄÅ", c = "çÇ", e = "èéêëÈÉÊË", i = "ìíîïÌÍÎÏ",
  n = "ñÑ", o = "òóôõöÒÓÔÕÖ", u = "ùúûüÙÚÛÜ", y = "ýÿÝ"
} do
  for _, code in utf8.codes(list) do accents[utf8.char(code)] = plain end
end
accents["œ"], accents["Œ"], accents["æ"], accents["Æ"] = "oe", "oe", "ae", "ae"

function M.norm(s)
  if s:find("[\195\197]") then s = s:gsub("[\195\197][\128-\191]", accents) end
  return s:lower()
end

function M.trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end

---------------------------------------------------------------- store
M.data_dir = M.join(App.dir .. "data")
local file = M.join(M.data_dir, "Lolol_Action List.json")
local dirty_at, can_save = nil, true

function M.new_id()
  local s = M.store
  s.next_id = (s.next_id or 0) + 1
  return s.next_id
end

function M.new_tab(t)
  t = t or {}
  t.id = M.new_id()
  t.name = t.name or M.default_tab
  t.section = t.section or 0
  t.q = t.q or ""
  t.view = t.view or "all"
  t.sort = t.sort or { col = 3, dir = 1 }
  return t
end

---------------------------------------------------------------- saved search of a tab
-- What a tab brings back each time it is opened. `t` itself holds what is on screen now.
-- A tab without `saved` is a new one, not named yet: it keeps the first search made in it.
local SEARCH = { "q", "section", "view", "kind", "usage", "contains", "short", "state", "tag", "commented" }
M.default_tab = "New tab"

function M.tab_blank(t)
  for _, k in ipairs(SEARCH) do
    local v = t[k]
    if v and v ~= "" and not (k == "section" and v == 0) and not (k == "view" and v == "all") then return false end
  end
  return true
end

function M.keep_search(t)
  t.saved = {}
  for _, k in ipairs(SEARCH) do t.saved[k] = t[k] end
  M.dirty()
end

function M.recall_search(t)
  if not t.saved then return end
  for _, k in ipairs(SEARCH) do t[k] = t.saved[k] end
  M.dirty()
end

function M.search_changed(t)
  if t.fixed then return false end
  if not t.saved then return not M.tab_blank(t) end
  for _, k in ipairs(SEARCH) do if t[k] ~= t.saved[k] then return true end end
  return false
end

-- Every group starts with these three tabs. They cannot be closed, moved or locked.
local FIXED = { { "all", "All", { col = 3, dir = 1 } }, { "fav", "Favorites", { col = 3, dir = 1 } }, { "recent", "Recent", { col = 10, dir = -1 } } }
M.fixed_count = #FIXED

local function with_fixed(tabs)
  local first, rest = {}, {}
  for i, f in ipairs(FIXED) do
    for _, t in ipairs(tabs) do
      if t.fixed == f[1] and not first[i] then first[i] = t end
    end
    -- Data of 0.9.0: the tabs with their original names become the fixed ones.
    if not first[i] then
      for _, t in ipairs(tabs) do
        if not first[i] and not t.fixed and t.view == f[1] and t.name == f[2] then first[i] = t end
      end
    end
    first[i] = first[i] or M.new_tab { sort = M.copy(f[3]) }
    local t = first[i]
    t.fixed, t.name, t.view, t.locked, t.saved, t.color = f[1], f[2], f[1], false, nil, nil
    t.q = ""
  end
  local used = { [first[1]] = true, [first[2]] = true, [first[3]] = true }
  for _, t in ipairs(tabs) do
    if not used[t] then t.fixed = nil rest[#rest + 1] = t end
  end
  for _, t in ipairs(rest) do first[#first + 1] = t end
  return first
end

function M.default_group(name)
  local g = { id = M.new_id(), name = name, tabs = with_fixed {
    M.new_tab { name = "Orphans", view = "orphan", sort = { col = 6, dir = 1 } },
    M.new_tab { name = "Hidden", view = "trash" },
  } }
  for i = M.fixed_count + 1, #g.tabs do M.keep_search(g.tabs[i]) end
  g.sel = g.tabs[1].id
  return g
end

local function num(v, d) return math.type(v) == "integer" and v or d end
local function text(v, d) return type(v) == "string" and v or d end

local function clean_search(t, to)
  to.q, to.section, to.view = text(t.q, ""), num(t.section, 0), text(t.view, "all")
  for _, k in ipairs { "kind", "contains", "usage", "short", "state" } do to[k] = text(t[k]) end
  to.tag, to.commented = text(t.tag) or text(t.cat), t.commented == true or nil
  return to
end

-- Files can be edited or imported: keep only what has the right shape.
local function clean_tab(t)
  local s = type(t.sort) == "table" and t.sort or {}
  local col = num(s.col, 3)
  if col < 2 or col > 11 then col = 3 end
  local out = {
    id = num(t.id) or M.new_id(), name = text(t.name, "Tab"), color = num(t.color), locked = t.locked == true, fixed = text(t.fixed),
    sort = { col = col, dir = s.dir == -1 and -1 or 1 }, scroll = type(t.scroll) == "number" and t.scroll or nil,
  }
  clean_search(t, out)
  if out.view == "trash" and out.name == "Trash" then out.name = "Hidden" end -- its name before 0.9.12
  -- Before 0.9.6 a tab had no saved search, only its last one (`q0` for a locked tab).
  out.q = text(t.q0) or out.q
  if type(t.saved) == "table" then out.saved = clean_search(t.saved, {})
  elseif not M.tab_blank(out) or out.name ~= M.default_tab then out.saved = clean_search(out, {}) end
  if out.saved then clean_search(out.saved, out) end
  return out
end

function M.clean_group(g)
  if type(g) ~= "table" or type(g.tabs) ~= "table" then return nil end
  local out = { id = num(g.id) or M.new_id(), name = text(g.name, "Group"), locked = g.locked == true, sel = num(g.sel), tabs = {} }
  for _, t in ipairs(g.tabs) do
    if type(t) == "table" then
      out.tabs[#out.tabs + 1] = clean_tab(t)
    end
  end
  out.tabs = with_fixed(out.tabs)
  return out
end

local function sub(t, k)
  if type(t[k]) ~= "table" then t[k] = {} end
  return t[k]
end

local os_name = reaper.GetOS()
M.linux = not (os_name:find("^Win") or os_name:find("^OSX") or os_name:find("^macOS"))

local function sanitize(s)
  M.store = s
  local st = sub(s, "settings")
  st.safe = true
  -- On at the first use on Linux, where a window without a system frame cannot leave the screen.
  if type(st.frame) ~= "boolean" then st.frame = M.linux or nil end
  st.theme = text(st.theme, "dark")
  st.dock = num(st.dock, 0)
  if st.dock > 0 or st.dock < -16 then st.dock = 0 end
  st.last_dock = num(st.last_dock, -1)
  if st.last_dock > -1 or st.last_dock < -16 then st.last_dock = -1 end
  st.detail = st.detail == true
  st.font = math.max(10, math.min(28, num(st.font, 14)))
  st.greyed = math.max(20, math.min(100, num(st.greyed, 60)))
  st.import_root = nil -- not used since 0.9.16
  st.synonyms = text(st.synonyms, "") -- only the words added by the user
  -- Columns in their display order. Unknown or repeated ones are dropped.
  local cols, seen = {}, {}
  for _, c in ipairs(sub(s, "columns")) do
    local id = type(c) == "table" and num(c.id)
    if id and id >= 1 and id <= 11 and not seen[id] then
      seen[id] = true
      cols[#cols + 1] = { id = id, w = math.max(10, math.min(3000, num(c.w, 100))), hide = c.hide == true }
    end
  end
  s.columns = cols
  for k, m in pairs(sub(s, "meta")) do
    if type(m) ~= "table" then s.meta[k] = nil
    else
      m.f = m.f == true or nil
      m.c, m.col = text(m.c), num(m.col)
      local tags = {}
      if type(m.t) == "table" then for _, v in ipairs(m.t) do if type(v) == "string" then tags[#tags + 1] = v end end end
      -- Categories of 0.9.0 become tags.
      if text(m.cat) then
        local there = false
        for _, v in ipairs(tags) do if v == m.cat then there = true end end
        if not there then tags[#tags + 1] = m.cat end
      end
      m.cat = nil
      m.t = #tags > 0 and tags or nil
      if type(m.trash) ~= "table" then m.trash = nil end
    end
  end
  for k, v in pairs(sub(s, "runs")) do
    if type(v) ~= "table" or not num(v.n) or not num(v.last) then s.runs[k] = nil end
  end
  local top = num(s.next_id, 0)
  for _, g in ipairs(sub(s, "groups")) do
    if type(g) == "table" then
      top = math.max(top, num(g.id, 0))
      if type(g.tabs) == "table" then
        for _, t in ipairs(g.tabs) do if type(t) == "table" then top = math.max(top, num(t.id, 0)) end end
      end
    end
  end
  local closed = {}
  for _, c in ipairs(sub(s, "closed")) do
    if type(c) == "table" and type(c.tab) == "table" then
      closed[#closed + 1] = c
      top = math.max(top, num(c.tab.id, 0))
    end
  end
  s.next_id = top
  s.closed = {}
  for i, c in ipairs(closed) do s.closed[i] = { tab = clean_tab(c.tab), group = num(c.group), at = num(c.at) } end
  local groups = {}
  for _, g in ipairs(s.groups) do groups[#groups + 1] = M.clean_group(g) end
  if #groups == 0 then groups[1] = M.default_group("Default") end
  s.groups = groups
end

function M.load_store()
  r.RecursiveCreateDirectory(M.data_dir, 0)
  local function try(path)
    local s = M.read(path)
    if not s then return nil, false end
    local ok, v = pcall(M.decode, s)
    if ok and type(v) == "table" then return v, true, s end
    return nil, true
  end
  local v, there, raw = try(file)
  if v then
    M.write_safe(file .. ".bak", raw)
  elseif there then
    local keep = file .. ".damaged-" .. os.date("%Y%m%d-%H%M%S")
    if not M.write(keep, M.read(file) or "") then can_save = false end
    v = try(file .. ".bak")
    M.load_note = "The data file was damaged. A copy was kept in the data folder" .. (v and " and the last backup was loaded." or ".")
  else
    v = try(file .. ".bak")
  end
  sanitize(v or {})
end

-- One copy of reaper-kb.ini (shortcuts, custom actions, list of scripts), made before the first change
-- of a session. The new copy is written and checked before the previous one is deleted.
local backup_done
function M.backup()
  if backup_done then return true end
  local src = M.join(r.GetResourcePath(), "reaper-kb.ini")
  local s = M.read(src)
  if not s then
    if r.file_exists(src) then return false, "reaper-kb.ini cannot be read" end
    backup_done = true
    return true
  end
  local name = "reaper-kb (backup " .. os.date("%Y-%m-%d") .. ").ini"
  local ok, err = M.write_safe(M.join(M.data_dir, name), s)
  if not ok or M.read(M.join(M.data_dir, name)) ~= s then return false, tostring(err or "the copy is not identical") end
  r.EnumerateFiles(M.data_dir, -1)
  local old, i = {}, 0
  while true do
    local f = r.EnumerateFiles(M.data_dir, i)
    if not f then break end
    i = i + 1
    if f ~= name and f:match("^reaper%-kb %(backup %d%d%d%d%-%d%d%-%d%d%)%.ini$") then old[#old + 1] = f end
  end
  for _, f in ipairs(old) do os.remove(M.join(M.data_dir, f)) end
  backup_done = true
  return true
end

function M.dirty() dirty_at = dirty_at or r.time_precise() end

function M.save_store(force)
  if not dirty_at or not can_save or not M.store then return end
  if not force and r.time_precise() - dirty_at < 2 then return end
  dirty_at = nil
  local s = encode(M.store)
  local ok, err = M.write_safe(file, s)
  M.save_error = not ok and ("Could not save: " .. tostring(err)) or nil
end

function M.meta(key, create)
  local m = M.store.meta[key]
  if not m and create then m = {} M.store.meta[key] = m end
  return m
end

function M.tidy_meta(key)
  local m = M.store.meta[key]
  if m and next(m) == nil then M.store.meta[key] = nil end
  M.dirty()
end

function M.copy(v)
  if type(v) ~= "table" then return v end
  local t = {}
  for k, x in pairs(v) do t[k] = M.copy(x) end
  return t
end

return M
