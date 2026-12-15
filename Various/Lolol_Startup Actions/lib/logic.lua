-- @noindex
----------------------------------------------------------------------------- __startup.lua
-- Lines of a text, without their line endings. Any ending counts: \n, \r\n, \r alone, and
-- extra \r piled up before \n (\r\r\n...), as left by some editors and scripts.
local function split_lines(text)
  local t = {}
  text = text:gsub("\r*\n", "\n"):gsub("\r", "\n")
  for line in (text .. "\n"):gmatch("([^\n]*)\n") do t[#t + 1] = line end
  if t[#t] == "" then t[#t] = nil end -- the text ended with a line ending
  return t
end

-- Is this script really run by the text of __startup.lua? Its call must be there and
-- active: not behind -- and not inside a --[[ ]] comment (a commented-out block does not count)
local function is_registered(text)
  local in_comment
  for _, line in ipairs(split_lines(text or "")) do
    if in_comment then
      if line:find("]" .. in_comment .. "]", 1, true) then in_comment = nil end
    else
      local eq = line:match("^%s*%-%-%[(=*)%[")
      if eq then
        if not line:find("]" .. eq .. "]", 1, true) then in_comment = eq end
      elseif not line:match("^%s*%-%-") and line:find('pcall(chunk, "startup")', 1, true) then
        return true
      end
    end
  end
  return false
end

local function startup_has_block() return is_registered(read_file(STARTUP_LUA)) end

local function startup_block_text()
  local rel = script_rel_path()
  local path_expr = rel and ('reaper.GetResourcePath() .. "/' .. rel .. '"')
                         or string.format("%q", norm(SCRIPT_PATH))
  return table.concat({
    BLOCK_BEGIN,
    "do",
    "  local chunk = loadfile(" .. path_expr .. ")",
    '  if chunk then pcall(chunk, "startup") end',
    "end",
    BLOCK_END,
  }, "\n")
end

-- A line of this script's block, active or commented out (-- in front)
local function block_part(line)
  local t = line:gsub("^%s*%-*%s*", ""):gsub("%s+$", "")
  return t:find("Lolol_Startup Actions BEGIN", 1, true) or t:find("Lolol_Startup Actions END", 1, true)
      or t == "do" or t == "end" or t == 'if chunk then pcall(chunk, "startup") end'
      or (t:match("^local chunk = loadfile%(") and t:find("Lolol_Startup Actions", 1, true))
end
local function block_start(line)
  local t = line:gsub("^%s*%-*%s*", "")
  return t:find("Lolol_Startup Actions BEGIN", 1, true) or t:find("Lolol_Startup Actions END", 1, true)
      or (t:match("^local chunk = loadfile%(") and t:find("Lolol_Startup Actions", 1, true))
end

-- This script's active blocks (exact BEGIN ... END marker lines), cut byte for byte with
-- their own line endings. Nothing else is touched: commented-out copies, broken blocks or
-- any other oddity stay as they are. Returns the text left and the number of blocks cut,
-- or nil and the reason (BEGIN without END: nothing is cut).
local function is_marker(line, marker)
  return (line:gsub("^%s+", ""):gsub("%s+$", "")) == marker
end
local function cut_blocks(text)
  local out, n, inside, pos = {}, 0, false, 1
  while pos <= #text do
    -- one line: its text, then its own ending (\n, \r\n, \r, or \r piled before \n)
    local line, ending = text:match("^([^\r\n]*)(\r*\n?)", pos)
    if #line + #ending == 0 then break end
    local stop = pos + #line + #ending
    if not inside and is_marker(line, BLOCK_BEGIN) then inside, n = true, n + 1 end
    if not inside then out[#out + 1] = text:sub(pos, stop - 1) end
    if inside and is_marker(line, BLOCK_END) then inside = false end
    pos = stop
  end
  if inside then
    return nil, "Nothing written: a \"" .. BLOCK_BEGIN .. "\" line has no \"" .. BLOCK_END
             .. "\" line after it.\nPlease fix __startup.lua by hand."
  end
  return table.concat(out), n
end

local function eol_of(text)
  local e = text and text:match("[^\r\n]*(\r*\n)")
  if e then return e:find("\r", 1, true) and "\r\n" or "\n" end
  if text and text:find("\r", 1, true) then return "\r" end
  if reaper.GetOS():match("^Win") then return "\r\n" end
  return "\n"
end

-- Safety check, independent of the code above: every non-empty line of the old file that is
-- not part of this script's block must still be in the new text. Returns the first lost line.
local BLOCK_LINES = { ["do"] = true, ["end"] = true, ['if chunk then pcall(chunk, "startup") end'] = true }
local function lost_line(old, new)
  local function counts(text)
    local c = {}
    for line in text:gmatch("[^\r\n]+") do
      local t = line:gsub("^%s+", ""):gsub("%s+$", "")
      local plain = t:gsub("^%-+%s*", "")
      if t ~= "" and not t:find("Lolol_Startup Actions", 1, true) and not BLOCK_LINES[plain] then
        c[t] = (c[t] or 0) + 1
      end
    end
    return c
  end
  local before, after = counts(old), counts(new)
  for line, n in pairs(before) do
    if (after[line] or 0) < n then return line end
  end
  return nil
end

-- Write __startup.lua: copy of the old file first, then a check that no line of other
-- scripts is lost. Returns true, or false and the reason.
local function write_startup(text, old, why)
  if old then
    local lost = lost_line(old, text)
    if lost then
      return false, "Nothing written: __startup.lua would lose this line (and maybe others):\n" .. lost
    end
    -- one copy only, replaced before each Add / Remove
    local bak_name = "__startup (backup Lolol_Startup Actions).lua"
    local fb, err = io.open(RES .. "/Scripts/" .. bak_name, "wb")
    if not fb then return false, "Nothing written: could not make the copy " .. bak_name .. "\n" .. tostring(err) end
    fb:write(old)
    fb:close()
    -- the dated copies made by 0.9.4 (only those exact names)
    local dir, dated, i = RES .. "/Scripts", {}, 0
    reaper.EnumerateFiles(dir, -1)
    while true do
      local f = reaper.EnumerateFiles(dir, i)
      if not f then break end
      local kind = f:match("^__startup %(before (%a+) %d%d%d%d%-%d%d%-%d%d %d%d%-%d%d%-%d%d%)%.lua$")
      if kind == "Add" or kind == "Remove" then dated[#dated + 1] = dir .. "/" .. f end
      i = i + 1
    end
    for _, path in ipairs(dated) do os.remove(path) end
  end
  local f, err = io.open(STARTUP_LUA, "wb")
  if not f then
    return false, "Could not write __startup.lua (read-only, or open in another program?)\n" .. tostring(err)
  end
  f:write(text)
  f:close()
  return true
end

-- Add this script's block at the end of __startup.lua. Nothing else is changed: the block is
-- only appended (with the file's own line ending). If the file already runs this script,
-- nothing is written. Returns true, or false and the reason.
local function install_startup_block()
  local old = read_file(STARTUP_LUA)
  if old and is_registered(old) then return true end
  local eol = eol_of(old)
  local text = old or ""
  if text ~= "" and not text:match("[\r\n]$") then text = text .. eol end -- last line had no ending
  text = text .. startup_block_text():gsub("\n", eol) .. eol
  if old and text:sub(1, #old) ~= old then return false, "Nothing written: internal check failed." end
  if not is_registered(text) then return false, "Nothing written: internal check failed." end
  local ok, why = write_startup(text, old, "Add")
  if not ok then return false, why end
  if not startup_has_block() then return false, "__startup.lua was written, but the block is not found when it is read again." end
  return true
end

-- Take this script's active block(s) out of __startup.lua: only the lines from its exact
-- BEGIN marker to its END marker are cut; every other byte stays. Returns true, or false
-- and the reason (nothing is written when the block cannot be cut cleanly).
local function remove_startup_block()
  local old = read_file(STARTUP_LUA)
  if not old then return true end
  local text, n = cut_blocks(old)
  if not text then return false, n end
  if n == 0 and not is_registered(old) then return true end
  if is_registered(text) then
    return false, "Nothing written: __startup.lua runs this script outside of its "
               .. "BEGIN / END markers.\nPlease remove those lines by hand."
  end
  local ok, why = write_startup(text, old, "Remove")
  if not ok then return false, why end
  if startup_has_block() then return false, "The block is still found in __startup.lua after removing it." end
  return true
end

-- What __startup.lua runs besides this script (read-only list). Each entry:
-- { name, ok, id (command ID) or kind ("Script file" / "Custom code"), key (for its comment) }
local function read_startup_entries()
  local s = read_file(STARTUP_LUA)
  local out = {}
  if not s then return out, false end
  local seen, in_block, other, in_comment = {}, false, nil, nil
  local vars = {} -- local name = '_RS...' : the ID is listed once, the call using name is not
  local function add(e)
    if not seen[e.key] then seen[e.key] = true out[#out + 1] = e return e end
  end
  -- file loaded by a line (loadfile / dofile), "/" or "\" paths
  local function loaded_file(code)
    return code:match("loadfile%s*%(?%s*.-['\"]([^'\"]+%.%a+)['\"]")
        or code:match("dofile%s*%(?%s*.-['\"]([^'\"]+%.%a+)['\"]")
  end
  local function file_name(path) return path:match("([^/\\]+)$") or path end
  -- marked blocks (this script, or any block "-- <name> BEGIN" ... "-- <name> END" written by
  -- another script): one row each, "Script: <file>.lua" from the path in their loadfile/dofile
  -- line; the marker name if there is none
  local own_e, other_e, own_note = nil, nil, ""
  for _, line in ipairs(split_lines(s)) do
    if block_start(line) and not in_block then
      in_block = true
      local on = is_registered(s)
      own_note = on and "" or " (commented out: not active)"
      own_e = add({ name = "Lolol_Startup Actions" .. own_note,
                    ok = true, own = on, kind = "Script file", key = "Lolol_Startup Actions" })
    end
    if not in_block and not other then
      local nm = line:match("^%s*%-%-+%s*(.-)%s+BEGIN%s*$")
      if nm and nm ~= "" and not nm:find("Lolol_Startup Actions", 1, true) then
        other = nm
        other_e = add({ name = nm, ok = true, kind = "Script file", key = nm })
      end
    end
    if in_block or other then
      local f = loaded_file(line:gsub("^%s*%-*%s*", ""))
      if f and in_block and own_e and not own_e.named then
        own_e.name, own_e.named = "Script: " .. file_name(f) .. own_note, true
      elseif f and other and other_e and not other_e.named then
        other_e.name, other_e.named = "Script: " .. file_name(f), true
      elseif other and other_e and not other_e.named then
        -- block that runs an action (no loadfile): its action name and command ID
        local id = line:gsub("%-%-.*$", ""):match("NamedCommandLookup%s*%(%s*['\"](_[%w_&%.%-]+)['\"]")
        if id then
          local n = action_name(id, SEC_MAIN)
          other_e.name, other_e.ok, other_e.id, other_e.kind, other_e.named = n or id, n ~= nil, id, nil, true
        end
      end
    end
    -- block comments --[[ ... ]] (or --[==[ ... ]==]) over several lines
    local skip = false
    if in_comment then
      skip = true
      if line:find("]" .. in_comment .. "]", 1, true) then in_comment = nil end
    else
      local eq = line:match("^%s*%-%-%[(=*)%[")
      if eq and not line:find("]" .. eq .. "]", 1, true) then in_comment, skip = eq, true end
    end
    if not skip and not in_block and not other then
      local code = line:gsub("%-%-.*$", ""):gsub("^%s+", ""):gsub("%s+$", "")
      for v, id in code:gmatch("([%a_][%w_]*)%s*=%s*['\"](_[%w_&%.%-]+)['\"]") do vars[v] = id end
      local file = loaded_file(code)
      local found = false
      for id in code:gmatch("['\"](_[%w_&%.%-]+)['\"]") do
        found = true
        local n = action_name(id, SEC_MAIN)
        add({ name = n or id, ok = n ~= nil, id = id, key = id })
      end
      for v in code:gmatch("NamedCommandLookup%s*%(%s*([%a_][%w_]*)%s*%)") do
        if vars[v] then found = true end
      end
      if not found then
        for num in code:gmatch("Main_OnCommand%w*%s*%(%s*(%d+)") do
          found = true
          local n = action_name(num, SEC_MAIN)
          add({ name = n or num, ok = n ~= nil, id = num, key = num })
        end
      end
      if not found and file then
        add({ name = file_name(file), ok = true, kind = "Script file", key = "file:" .. file })
      elseif not found and code:find("reaper%.") then
        add({ name = code, ok = true, kind = "Custom code", key = "code:" .. code })
      end
    end
    if other and line:match("^%s*%-%-+%s*(.-)%s+END%s*$") == other then other = nil end
    if in_block and (line:find("Lolol_Startup Actions END", 1, true) or not block_part(line)) then in_block = false end
  end
  return out, true
end

----------------------------------------------------------------------------- old SWS startup action
-- Startup list script (a script holding an Arrange list "-- ID: 1" and a MIDI list "-- ID: 2"):
-- its IDs, checked or not. nil if the file is not such a script.
local function parse_startup_list(path)
  local s = read_file(path)
  if not s then return nil end
  local b1 = s:match("%-%- ID: 1%s+local %w+%s*=%s*{(.-)}")
  local b2 = s:match("%-%- ID: 2%s+local %w+%s*=%s*{(.-)}")
  if not b1 and not b2 then return nil end
  local res = { arrange = {}, midi = {} }
  local function parse(block, into)
    if not block then return end
    for line in (block .. "\n"):gmatch("([^\r\n]*)\r?\n") do
      local l = line:gsub("^%s+", "")
      local off = l:match("^%-%-") ~= nil
      l = l:gsub("^%-%-%s*", "")
      local id = l:match("^['\"](.-)['\"]") or l:match("^([%w_&%.%-]+)")
      if id then
        id = id:gsub("^%s+", ""):gsub("%s+$", "")
        local sep = id:match("^_+arrange_view$") or id:match("^_+midi_editor$") or id:match("^_+archive$")
        if id ~= "" and not sep then
          into[#into + 1] = { on = not off, id = id }
        end
      end
    end
  end
  parse(b1, res.arrange)
  parse(b2, res.midi)
  return res
end

-- File of a ReaScript action (_RS...), from its SCR line in reaper-kb.ini; nil if none
local function script_file_of(id)
  if not id or not id:match("^_RS") then return nil end
  local s = read_file(RES .. "/reaper-kb.ini")
  if not s then return nil end
  local key = id:gsub("^_", "")
  for line in (s .. "\n"):gmatch("([^\r\n]*)\r?\n") do
    local k, rest = line:match('^SCR %S+ %S+ (%S+) "[^"]*"%s*(.-)%s*$')
    if k == key and rest ~= "" then
      local p = rest:match('^"(.*)"$') or rest
      if not (p:match("^/") or p:match("^%a:[/\\]")) then p = RES .. "/Scripts/" .. p end
      return p
    end
  end
  return nil
end

-- SWS global startup action: { id, name, list_path, active }
local function sws_startup_info()
  local s = read_file(RES .. "/S&M.ini")
  local id = s and s:match("[\r\n]GlobalStartupAction=([^\r\n]*)")
  if not id or id:match("^%s*$") then return nil end
  local info = { id = id, name = action_name(id, SEC_MAIN) or id }
  local path = script_file_of(id)
  local l = path and parse_startup_list(path)
  if l then
    info.list_path = path
    info.active = count_on(l.arrange) + count_on(l.midi)
  end
  return info
end

----------------------------------------------------------------------------- ReaImGui
local ImGui
if reaper.ImGui_GetBuiltinPath then
  package.path = reaper.ImGui_GetBuiltinPath() .. "/?.lua;" .. package.path
  local ok, api = pcall(function() return require "imgui" "0.10" end)
  if ok and api then ImGui = api end
end
if not ImGui then
  reaper.MB("Lolol Startup Actions needs ReaImGui 0.10 or newer.\n\n"
         .. "Install it with ReaPack:\nExtensions > ReaPack > Browse packages > ReaImGui",
            "Lolol Startup Actions", 0)
  return
end

-- running the script again closes the window (toolbar toggle)
if reaper.set_action_options then reaper.set_action_options(1 | 4) end

----------------------------------------------------------------------------- state
local COL_DIM, COL_OK, COL_ERR, COL_WARN = 0x9A9A9A, 0x5FB36A, 0xC2413B, 0xD9A441
local function rgba(rgb, a) return ((rgb & 0xFFFFFF) << 8) | (a or 0xFF) end
local DND_TYPE = "LOLOL_SA_ROW"

local S = {
  D = nil,
  cur = nil,               -- name of the preset shown
  tab = "arrange",         -- "arrange" | "midi" | "startup"
  sel = { arrange = {}, midi = {} },   -- selected rows: { [uid] = true }
  anchor = {},                         -- last clicked row, for Shift+click
  undo = {}, redo = {},
  search = "",
  cache = {},              -- [section] = { {id, name, low} }
  cache_at = {},           -- [section] = time of the last rebuild for missing actions
  results = nil, results_for = nil,
  cbuf = {},               -- comment being typed, by row uid
  status = nil, status_at = 0,
  toast = nil, toast_at = 0,
  font_size = tonumber(reaper.GetExtState(EXT, "font_size")) or 13,
  grey_alpha = tonumber(reaper.GetExtState(EXT, "greyed_opacity")) or 0.55, -- unticked rows
  modal = nil,
  close = false,
}

local function toast(msg) S.toast, S.toast_at = msg, reaper.time_precise() end

local function deep_copy(t)
  if type(t) ~= "table" then return t end
  local c = {}
  for k, v in pairs(t) do c[k] = deep_copy(v) end
  return c
end

local function snapshot() return { D = deep_copy(S.D), cur = S.cur, startup = startup_profile_name() } end

local function push_undo()
  S.undo[#S.undo + 1] = snapshot()
  if #S.undo > 50 then table.remove(S.undo, 1) end
  S.redo = {}
end

local function commit()
  if not save_data(S.D) then toast("Could not save the presets") end
end

-- Undo / redo: each step is a copy of all the presets (stack -> other stack)
local function restore(from, to)
  local u = table.remove(from)
  if not u then return end
  to[#to + 1] = snapshot()
  S.D, S.cur = u.D, u.cur
  if not find_profile(S.D, S.cur) then S.cur = S.D.profiles[1] and S.D.profiles[1].name end
  -- undoing a rename or a delete of the startup preset: the startup preset follows it back
  local st = startup_profile_name()
  if st ~= "" and not find_profile(S.D, st) and u.startup and find_profile(S.D, u.startup) then
    set_startup_profile_name(u.startup)
  elseif st == "" and u.startup and u.startup ~= "" and find_profile(S.D, u.startup) and not find_profile(to[#to].D, u.startup) then
    set_startup_profile_name(u.startup)
  end
  S.cbuf = {}
  commit()
end
local function do_undo() restore(S.undo, S.redo) end
local function do_redo() restore(S.redo, S.undo) end

local function cur_profile() return find_profile(S.D, S.cur) end
local function editable_tab() return S.tab == "arrange" or S.tab == "midi" end
local function cur_list()
  local p = cur_profile()
  return (p and editable_tab()) and p[S.tab] or {}
end
local function tab_section() return S.tab == "midi" and SEC_MIDI or SEC_MAIN end

----------------------------------------------------------------------------- action search
local function build_cache(sec)
  if S.cache[sec] then return S.cache[sec] end
  local list, i = {}, 0
  local section = reaper.SectionFromUniqueID and reaper.SectionFromUniqueID(sec)
  while true do
    local cmd, name
    if reaper.kbd_enumerateActions and section then
      cmd, name = reaper.kbd_enumerateActions(section, i)
    elseif reaper.CF_EnumerateActions then
      cmd, name = reaper.CF_EnumerateActions(sec, i, "")
    end
    if not cmd or cmd <= 0 then break end
    if name and name ~= "" then
      local rev = reaper.ReverseNamedCommandLookup(cmd)
      local id = rev and ("_" .. rev) or tostring(cmd)
      list[#list + 1] = { id = id, name = name, low = name:lower() .. " " .. id:lower() }
    end
    i = i + 1
  end
  table.sort(list, function(a, b) return a.low < b.low end)
  S.cache[sec] = list
  return list
end

-- An action that is not found any more (script reinstalled: same name, new ID) is
-- matched again by its exact name; the action list is rebuilt at most every 10 s.
local function reattach_by_name(e, sec)
  if e.name == "" then return false end
  if not S.cache_at[sec] or reaper.time_precise() - S.cache_at[sec] > 10 then
    S.cache[sec], S.results_for = nil, nil
    S.cache_at[sec] = reaper.time_precise()
  end
  for _, a in ipairs(build_cache(sec)) do
    if a.name == e.name then
      e.id, e.missing = a.id, false
      return true
    end
  end
  return false
end

local function refresh_names()
  local changed = false
  for _, p in ipairs(S.D.profiles) do
    for _, key in ipairs({ "arrange", "midi" }) do
      local sec = key == "midi" and SEC_MIDI or SEC_MAIN
      for _, e in ipairs(p[key]) do
        local n = action_name(e.id, sec)
        e.missing = n == nil
        if n then e.name = n
        elseif reattach_by_name(e, sec) then changed = true end
      end
    end
  end
  return changed
end

-- Comments of the Reaper native startup tab are kept by key (ID) with the action name.
-- A line that is gone keeps its comment; a new key with the same name takes it over.
local function refresh_startup_comments(entries)
  local C = S.D.startup_comments
  S.D.startup_names = S.D.startup_names or {}
  local N, present, changed = S.D.startup_names, {}, false
  for _, e in ipairs(entries) do if e.key then present[e.key] = true end end
  for _, e in ipairs(entries) do
    if e.key and e.ok and e.name ~= "" then
      if (C[e.key] or "") == "" then
        for old, name in pairs(N) do
          if name == e.name and not present[old] and (C[old] or "") ~= "" then
            C[e.key], C[old], N[old] = C[old], nil, nil
            changed = true
            break
          end
        end
      end
      if N[e.key] ~= e.name then N[e.key] = e.name changed = changed or (C[e.key] or "") ~= "" end
    end
  end
  return changed
end

local function refresh_status()
  local entries, exists = read_startup_entries()
  S.status = {
    block = startup_has_block(),
    startup_exists = exists,
    entries = entries,
    sws = sws_startup_info(),
  }
  S.status_at = reaper.time_precise()
  S.D.startup_comments = S.D.startup_comments or {}
  local a = refresh_names()
  local b = refresh_startup_comments(entries)
  if a or b then commit() end
end

local function search_results()
  local key = S.tab .. "\0" .. S.search
  if S.results_for == key then return S.results end
  local words = {}
  for w in S.search:lower():gmatch("%S+") do words[#words + 1] = w end
  local res = {}
  if #words > 0 then
    for _, a in ipairs(build_cache(tab_section())) do
      local ok = true
      for _, w in ipairs(words) do
        if not a.low:find(w, 1, true) then ok = false break end
      end
      if ok then
        res[#res + 1] = a
        if #res >= 300 then break end
      end
    end
  end
  S.results, S.results_for = res, key
  return res
end

local function index_of_uid(list, uid)
  for i, e in ipairs(list) do if e.uid == uid then return i end end
end

----------------------------------------------------------------------------- selection
-- Several rows can be selected (Ctrl+click, Shift+click), like in Lolol Track Tags
local function sel_set() S.sel[S.tab] = S.sel[S.tab] or {} return S.sel[S.tab] end
local function is_selected(uid) return sel_set()[uid] == true end
local function select_only(uid)
  S.sel[S.tab] = uid and { [uid] = true } or {}
  S.anchor[S.tab] = uid
end

local function click_select(ctx_, uid)
  local list, set = cur_list(), sel_set()
  if ImGui.IsKeyDown(ctx_, ImGui.Mod_Ctrl) then
    if set[uid] then set[uid] = nil else set[uid] = true end
    S.anchor[S.tab] = uid
  elseif ImGui.IsKeyDown(ctx_, ImGui.Mod_Shift) and S.anchor[S.tab] then
    local i1, i2 = index_of_uid(list, S.anchor[S.tab]), index_of_uid(list, uid)
    if i1 and i2 then
      if i1 > i2 then i1, i2 = i2, i1 end
      local t = {}
      for i = i1, i2 do t[list[i].uid] = true end
      S.sel[S.tab] = t
    else
      select_only(uid)
    end
  else
    select_only(uid)
  end
end

-- A field of a row is used: that row becomes the selection, unless it is already in it
local function touch_row(uid) if not is_selected(uid) then select_only(uid) end end

-- The rows a change applies to: every selected row if this one is selected, else this one
local function targets(uid)
  local list, out = cur_list(), {}
  if not is_selected(uid) then
    local i = index_of_uid(list, uid)
    if i then out[1] = list[i] end
    return out
  end
  for _, e in ipairs(list) do if is_selected(e.uid) then out[#out + 1] = e end end
  return out
end

local function selected_rows()
  local out = {}
  for _, e in ipairs(cur_list()) do if is_selected(e.uid) then out[#out + 1] = e end end
  return out
end

local function add_action(id, name)
  local list = cur_list()
  for _, e in ipairs(list) do
    if e.id == id then select_only(e.uid) toast("Already in the list") return end
  end
  push_undo()
  local real = action_name(id, tab_section())
  local e = { uid = new_uid(), on = true, id = id, name = name or real or "", comment = "", missing = real == nil }
  list[#list + 1] = e
  select_only(e.uid)
  commit()
end

-- Remove the given rows (one undo step)
local function remove_rows(rows)
  if #rows == 0 then return end
  local list, gone = cur_list(), {}
  for _, e in ipairs(rows) do gone[e.uid] = true end
  push_undo()
  for i = #list, 1, -1 do
    if gone[list[i].uid] then table.remove(list, i) end
  end
  select_only(nil)
  commit()
end

-- Set on / off for the given rows (one undo step)
local function set_rows_on(rows, on)
  push_undo()
  for _, e in ipairs(rows) do e.on = on end
  commit()
end

-- Move the dragged row (with the other selected rows if it is selected) onto the place of
-- the target row: after it when moving down, before it when moving up
local function move_rows(dragged_uid, target_uid)
  local list = cur_list()
  local moved = targets(dragged_uid)
  if #moved == 0 then return end
  local is_moved = {}
  for _, e in ipairs(moved) do
    if e.uid == target_uid then return end
    is_moved[e.uid] = true
  end
  local down = (index_of_uid(list, target_uid) or 0) > (index_of_uid(list, moved[1].uid) or 0)
  push_undo()
  local rest = {}
  for _, e in ipairs(list) do if not is_moved[e.uid] then rest[#rest + 1] = e end end
  local at = index_of_uid(rest, target_uid)
  if down then at = at + 1 end
  for k, e in ipairs(moved) do table.insert(rest, at + k - 1, e) end
  for i = #list, 1, -1 do list[i] = nil end
  for i, e in ipairs(rest) do list[i] = e end
  commit()
end

----------------------------------------------------------------------------- data at opening
local function init_data()
  -- first launch: an empty preset "Home", ticked to run at startup; the banner points to Settings
  S.D = load_data()
  if S.D and #S.D.profiles > 0 then
    S.cur = startup_profile_name()
    if not find_profile(S.D, S.cur) then S.cur = S.D.profiles[1].name end
    return
  end
  -- no preset yet: an empty "Home" (the comments of the native startup tab are kept)
  S.D = S.D or { startup_comments = {}, startup_names = {} }
  S.D.profiles = { { name = "Home", arrange = {}, midi = {} } }
  S.cur = "Home"
  -- first run on this computer: the only preset is the one that runs at startup
  if startup_profile_name() == "" then set_startup_profile_name("Home") end
  commit()
end

----------------------------------------------------------------------------- import
-- What can be imported from an SWS global startup action (current one, or the one kept
-- when it was cleared): { label, kind, arrange = {...}, midi = {...} } or nil
local function kb_custom_action_steps(id)
  local s = read_file(RES .. "/reaper-kb.ini")
  if not s then return nil end
  local key = id:gsub("^_", "")
  for line in (s .. "\n"):gmatch("([^\r\n]*)\r?\n") do
    if line:match("^ACT ") then
      local q1, rest = line:match('^ACT %S+ %S+ "([^"]*)" "[^"]*"%s*(.*)$')
      if q1 == key then
        local steps = {}
        for tok in rest:gmatch("%S+") do
          if tok:match("^_[%w_&%.%-]+$") or tok:match("^%d+$") then steps[#steps + 1] = { on = true, id = tok } end
        end
        return steps
      end
    end
  end
  return nil
end

local function sws_import_source()
  local sws = S.status and S.status.sws
  local id, name, prev = nil, nil, false
  if sws then id, name = sws.id, sws.name
  else
    id = reaper.GetExtState(EXT, "sws_prev_id")
    name = reaper.GetExtState(EXT, "sws_prev_name")
    if id == "" then return nil end
    if name == "" then name = action_name(id, SEC_MAIN) or id end
    prev = true
  end
  local src = { label = name .. (prev and "   (previous, cleared)" or ""), arrange = {}, midi = {} }
  local path = script_file_of(id)
  local l = path and parse_startup_list(path)
  if l then
    src.kind = "startup list"
    src.arrange, src.midi = l.arrange, l.midi
    return src
  end
  local steps = kb_custom_action_steps(id)
  if steps then
    src.kind = "custom action"
    src.steps = steps
    return src
  end
  src.kind = "single action"
  src.steps = { { on = true, id = id } }
  return src
end

-- Add entries to a profile list; duplicates are skipped. The added rows get the comment
-- "Added by import". Returns added, skipped, names (names of the added actions, in order).
local IMPORT_COMMENT = "Added by import"
local function add_entries(p, key, entries)
  local sec = key == "midi" and SEC_MIDI or SEC_MAIN
  local have, added, skipped, names = {}, 0, 0, {}
  for _, e in ipairs(p[key]) do have[e.id] = true end
  for _, e in ipairs(entries) do
    if have[e.id] then skipped = skipped + 1
    else
      have[e.id] = true
      local n = action_name(e.id, sec)
      p[key][#p[key] + 1] = { uid = new_uid(), on = e.on ~= false, id = e.id, name = n or "",
                              comment = IMPORT_COMMENT, missing = n == nil }
      added = added + 1
      names[#names + 1] = n or (e.id .. "   (action not found)")
    end
  end
  return added, skipped, names
end
