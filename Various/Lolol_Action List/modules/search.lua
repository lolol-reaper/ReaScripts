-- @noindex
local App = ...
local core, act, usage = App.core, App.actions, App.usage
local r = reaper
local M = {}

---------------------------------------------------------------- synonyms
-- The same as in the native list. They always work and are not shown in Settings.
local native = {}
for _, set in ipairs {
  { "open", "display", "view", "show" }, { "delete", "clear", "remove" }, { "insert", "add" }, { "deselect", "unselect" },
  { "join", "heal" }, { "during", "while" }, { "second", "2nd" },
} do
  for _, w in ipairs(set) do
    native[w] = {}
    for _, o in ipairs(set) do if o ~= w then table.insert(native[w], o) end end
  end
end

-- The words added by the user in Settings.
local syn, syn_src = {}, nil
local function synonyms()
  local src = core.store.settings.synonyms
  if src == syn_src then return syn end
  syn, syn_src = {}, src
  for line in src:gmatch("[^\r\n]+") do
    local set = {}
    for w in line:gsub("=", ","):gmatch("[^,]+") do
      w = core.norm(core.trim(w))
      if w ~= "" then set[#set + 1] = w end
    end
    for _, w in ipairs(set) do
      syn[w] = syn[w] or {}
      for _, o in ipairs(set) do if o ~= w then table.insert(syn[w], o) end end
    end
  end
  return syn
end

---------------------------------------------------------------- spelling mistakes
local function near(a, b, max)
  local la, lb = #a, #b
  if math.abs(la - lb) > max then return false end
  local before, prev = nil, {}
  for j = 0, lb do prev[j] = j end
  for i = 1, la do
    local cur, best, ca = { [0] = i }, i, a:byte(i)
    for j = 1, lb do
      local cb = b:byte(j)
      local c = math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (ca == cb and 0 or 1))
      if before and j > 1 and ca == b:byte(j - 1) and a:byte(i - 1) == cb then c = math.min(c, before[j - 2] + 1) end
      cur[j] = c
      if c < best then best = c end
    end
    if best > max then return false end
    before, prev = prev, cur
  end
  return prev[lb] <= max
end
M.near = near

local function vocabulary(S)
  if S.vocab then return S.vocab end
  local seen, list = {}, {}
  for _, a in ipairs(S.list) do
    for w in a.hay:gmatch("%a%a%a+") do
      if not seen[w] then seen[w] = true list[#list + 1] = w end
    end
  end
  S.vocab = list
  return list
end

---------------------------------------------------------------- sort
local INF = math.huge
local keyof = {
  [2] = function(a) return a.short_txt and a.short_txt ~= "" and a.short_txt:lower() or nil end,
  [3] = function(a) return a.low end,
  [4] = function(a) local s = act.state(a) return s == 1 and 1 or s == 0 and 2 or nil end,
  [5] = function(a) return a.named and "~" .. a.cmd:lower() or ("%09d"):format(a.id) end,
  [6] = function(a) return a.path ~= "" and a.path:lower() or nil end,
  [7] = function(a) return a.comment ~= "" and core.norm(a.comment) or nil end,
  [8] = function(a) return a.tags ~= "" and core.norm(a.tags) or nil end,
  [9] = function(a) local e = core.store.runs[a.key] return e and e.n end,
  [10] = function(a) local e = core.store.runs[a.key] return e and e.last end,
  [11] = function(a) return act.type_name[a.kind] end,
}

local function sorted(S, col, dir)
  local f = keyof[col] or keyof[3]
  local k, out = {}, {}
  for i, a in ipairs(S.list) do k[a], out[i] = f(a), a end
  table.sort(out, function(a, b)
    local x, y = k[a], k[b]
    if x ~= y then
      if x == nil then return false end
      if y == nil then return true end
      if dir < 0 then return y < x end
      return x < y
    end
    if a.low ~= b.low then return a.low < b.low end
    return a.id < b.id
  end)
  return out
end

---------------------------------------------------------------- filter
local views = {
  all = function() return true end,
  fav = function(a, m) return m and m.f end,
  recent = function(a) return core.store.runs[a.key] ~= nil end,
  orphan = function(a) return a.script and a.script.orphan end,
  broken = function(a) return a.has and a.has.missing end,
}

local function predicate(t)
  local tests = {}
  local function add(f) tests[#tests + 1] = f end
  if t.view == "trash" then add(function(a, m) return m and m.trash end)
  else
    add(function(a, m) return not (m and m.trash) end)
    if t.view ~= "all" then add(views[t.view] or views.all) end
  end
  if t.kind then add(function(a) return a.kind == t.kind end) end
  if t.usage then
    local want = t.usage == "used"
    add(function(a) return usage.kinds[a.kind] and usage.used(a) == want end)
  end
  if t.contains then add(function(a) return a.has and a.has[t.contains] end) end
  if t.short == "with" then add(function(a) return a.short_txt and a.short_txt ~= "" end) end
  if t.short == "without" then add(function(a) return a.short_txt == "" end) end
  if t.state then
    local want = t.state == "on" and 1 or 0
    add(function(a) local s = act.state(a) if t.state == "toggle" then return s >= 0 end return s == want end)
  end
  if t.tag then
    add(function(a, m)
      if m and m.t then for _, x in ipairs(m.t) do if x == t.tag then return true end end end
    end)
  end
  if t.commented then add(function(a) return a.comment ~= "" end) end
  return function(a)
    local m = core.store.meta[a.key]
    for i = 1, #tests do if not tests[i](a, m) then return false end end
    return true
  end
end

-- Same syntax as the native list: NOT, OR, AND and ( ) as separate words in capitals, "word" for a
-- whole word, "two words" together, " word" or "word " for one side, ^start and end$.
-- Lines separate the name, ID, comment, tags and path in a.hay: ^ and $ work on each of them.

-- Letters and digits, with the signs of other languages, belong to words.
local function in_word(s, i)
  local c = s:byte(i)
  if not c then return false end
  if c < 128 then return s:find("^%w", i) ~= nil end
  while c >= 128 and c < 192 and i > 1 do i = i - 1 c = s:byte(i) end
  return not s:find("^\194[\160-\177\180\182\183\187\191]", i) and not s:find("^\226[\128-\130]", i)
end

local function split(q)
  local out, i = {}, 1
  while true do
    i = q:find("%S", i)
    if not i then return out end
    local quote = q:match("^[\"']", i)
    local stop
    if quote then
      stop = q:find(quote, i + 1, true) or #q + 1
      out[#out + 1] = { s = q:sub(i + 1, stop - 1), quoted = true }
    else
      stop = q:find("%s", i) or #q + 1
      out[#out + 1] = { s = q:sub(i, stop - 1) }
    end
    i = stop + 1
  end
end

-- List of { op } and { alts, left, right, plain }. left, right: 1 = end of the text, 2 = end of a word.
local function parse(q)
  local out, inv, neg, depth = {}, false, { [0] = false }, 0
  for _, t in ipairs(split(q)) do
    local w = t.s
    if not t.quoted and (w == "NOT" or w == "OR" or w == "AND" or w == "(" or w == ")" and depth > 0) then
      if w == "NOT" then inv = not inv
      elseif w == "(" then depth = depth + 1 neg[depth] = neg[depth - 1] ~= inv inv = false
      elseif w == ")" then depth, inv = depth - 1, false
      elseif w == "OR" then inv = false end
      if w ~= "AND" then out[#out + 1] = { op = w } end
    elseif w ~= "" then
      w = core.norm(w)
      local left, right = 0, 0
      if #w > 1 then
        if w:find("^ ") then
          w = w:sub(2)
          if not w:find("^ ") then left = 2 end
        elseif w:find("^%^") then w, left = w:sub(2), 1 end
      end
      if #w > 1 then
        if w:find(" $") then
          w = w:sub(1, -2)
          if not w:find(" $") then right = 2 end
        elseif w:find("%$$") then w, right = w:sub(1, -2), 1 end
      end
      if t.quoted and left == 0 and right == 0 and not w:find("%s") then
        if in_word(w, 1) then left = 2 end
        if in_word(w, #w) then right = 2 end
      end
      out[#out + 1] = { alts = { w }, left = left, right = right,
        plain = not t.quoted and left == 0 and right == 0 and neg[depth] == inv }
      inv = false
    end
  end
  return out
end

local found
function found(hay, t, alts, left, right)
  for _, w in ipairs(alts) do
    if left == 0 and right == 0 then
      if hay:find(w, 1, true) then return true end
    else
      local at = 1
      while true do
        local a, b = hay:find(w, at, true)
        if not a then break end
        if (left == 0 or a == 1 or hay:byte(a - 1) == 10 or left == 2 and not in_word(hay, a - 1))
          and (right == 0 or b == #hay or hay:byte(b + 1) == 10 or right == 2 and not in_word(hay, b + 1)) then return true end
        at = a + 1
      end
    end
  end
  -- Synonyms of the native list: whole words only ("add" must not find "padding").
  return t.native ~= nil and alts ~= t.native and found(hay, t, t.native, 2, 2)
end

-- Words are read from left to right. OR has two sides: everything before it, everything after it.
local function matches(hay, terms)
  local state, inv, stack = nil, false, {} -- state: nil = nothing read yet, "done" = the left side of OR is enough
  for i = 1, #terms do
    local t = terms[i]
    local op = t.op
    if op == "(" then
      stack[#stack + 1] = { state = state, inv = inv, skip = state == false or state == "done" }
      if state == false or state == "done" then state = "done" else state = nil end
      inv = false
    elseif op == ")" then
      local up = table.remove(stack)
      if up then
        if up.skip then state = up.state else state = (state ~= false) ~= up.inv end
        inv = false
      end
    elseif op == "OR" then
      if state ~= "done" then
        if state then state = "done" else state = nil end
        inv = false
      end
    elseif state == nil or state == true then
      if op == "NOT" then inv = not inv
      else
        state = found(hay, t, t.alts, t.left, t.right) ~= inv
        inv = false
      end
    end
  end
  while #stack > 0 do
    local up = table.remove(stack)
    if up.skip then state = up.state else state = (state and true or false) ~= up.inv end
  end
  return state ~= false
end
M.parse, M.matches = parse, matches

local function apply(list, pred, terms)
  local out = {}
  for _, a in ipairs(list) do
    if matches(a.hay, terms) and pred(a) then out[#out + 1] = a end
  end
  return out
end

local cache = setmetatable({}, { __mode = "k" })

function M.results(S, t, keyfilter)
  local c = cache[t]
  if not c then c = {} cache[t] = c end
  local base = table.concat({ S.id, act.version, t.sort.col, t.sort.dir }, "|")
  if c.S ~= S or c.base ~= base then
    c.S, c.base, c.full, c.sig = S, base, sorted(S, t.sort.col, t.sort.dir), nil
    S.vocab = nil
  end
  local sig = table.concat({ t.q, t.view, t.kind or "", t.contains or "", t.usage or "", t.short or "", t.state or "",
    t.tag or "", tostring(t.commented), core.store.settings.synonyms, keyfilter and keyfilter.id or "" }, "\1")
  local now = r.time_precise()
  if c.sig == sig and not (t.state and t.state ~= "toggle" and now - c.at > 1) then return c.list, c.approx end
  c.sig, c.at = sig, now
  local pred = predicate(t)
  if keyfilter then
    local p = pred
    pred = function(a) return p(a) and keyfilter.test(a) end
  end
  -- Synonyms and close spellings are only for plain words: not in quotes, with ^ or $, or after NOT.
  local terms, sy = parse(t.q), synonyms()
  for _, x in ipairs(terms) do
    if x.plain then
      x.native = native[x.alts[1]]
      for _, o in ipairs(sy[x.alts[1]] or {}) do table.insert(x.alts, o) end
    end
  end
  c.list, c.approx = apply(c.full, pred, terms), false
  if #c.list == 0 and #terms > 0 then
    local changed = false
    for _, x in ipairs(terms) do
      local w = x.plain and x.alts[1] or ""
      if #w >= 4 and #w <= 24 and w:match("^%a+$") then
        for _, v in ipairs(vocabulary(S)) do
          if near(w, v, #w >= 7 and 2 or 1) then table.insert(x.alts, v) changed = true end
        end
      end
    end
    if changed then
      c.list = apply(c.full, pred, terms)
      c.approx = #c.list > 0
    end
  end
  return c.list, c.approx
end

---------------------------------------------------------------- shortcuts as text
local mods = { ctrl = 1, control = 1, cmd = 1, alt = 2, opt = 2, option = 2, shift = 4, win = 8, super = 8 }
local alias = { enter = "return", escape = "esc", pgup = "pageup", pgdn = "pagedown", del = "delete", ins = "insert",
  spacebar = "space", ["bksp"] = "backspace" }
function M.parse_key(desc)
  local m, rest = 0, desc:lower()
  while true do
    local w, tail = rest:match("^%s*(%a+)%s*%+%s*(.+)$")
    if not w or not mods[w] then break end
    m, rest = m | mods[w], tail
  end
  rest = rest:gsub("%s+", "")
  rest = rest:gsub("^numpad", "num"):gsub("^keypad", "num")
  return m, alias[rest] or rest
end

return M
