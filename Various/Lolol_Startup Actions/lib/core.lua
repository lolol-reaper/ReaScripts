local MODE = ... -- "startup" when called from __startup.lua, nil when run as an action
local VERSION = "0.9.0"

----------------------------------------------------------------------------- paths
local SCRIPT_PATH = debug.getinfo(1, "S").source:gsub("^@", "")
local SCRIPT_DIR  = SCRIPT_PATH:match("^(.*)[/\\]") or "."
local RES         = reaper.GetResourcePath()
local PRESET_DIR  = SCRIPT_DIR .. "/presets"                         -- one .ini file per preset
local COMMENTS_FILE = SCRIPT_DIR .. "/resources/startup_comments.ini" -- comments of the native startup tab
local OLD_DATA_FILE = SCRIPT_DIR .. "/resources/profiles.ini"         -- before 1.7.0 (moved to presets/)
local STARTUP_LUA = RES .. "/Scripts/__startup.lua"
local EXT         = "Lolol_Startup Actions"
local BLOCK_BEGIN = "-- Lolol_Startup Actions BEGIN"
local BLOCK_END   = "-- Lolol_Startup Actions END"
local SEC_MAIN, SEC_MIDI = 0, 32060

local function norm(p) return (p:gsub("\\", "/")) end
-- Windows and macOS: file names ignore letter case; Linux: they do not
local CASE_FREE_FS = reaper.GetOS():match("^Win") ~= nil or reaper.GetOS():match("^OSX") ~= nil
                     or reaper.GetOS():match("^mac") ~= nil
local function same_path(a, b)
  if CASE_FREE_FS then return a:lower() == b:lower() end
  return a == b
end

-- Path of this script relative to the REAPER resource folder (for the __startup.lua block)
local function script_rel_path()
  local s, r = norm(SCRIPT_PATH), norm(RES)
  r = r:gsub("/+$", "")
  if same_path(s:sub(1, #r), r) and s:sub(#r + 1, #r + 1) == "/" then return s:sub(#r + 2) end
  return nil
end

----------------------------------------------------------------------------- files
local function read_file(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return s
end

local function file_exists(path)
  local f = io.open(path, "rb")
  if f then f:close() return true end
  return false
end

----------------------------------------------------------------------------- actions
-- Command number of an ID (named "_..." or numeric), 0 if unknown
local function cmd_of(id)
  if not id or id == "" then return 0 end
  if id:match("^%d+$") then return tonumber(id) end
  return reaper.NamedCommandLookup(id) or 0
end

local function action_name(id, sec)
  local cmd = cmd_of(id)
  if cmd == 0 then return nil end
  if reaper.CF_GetCommandText then
    local n = reaper.CF_GetCommandText(sec, cmd)
    if n and n ~= "" then return n end
  end
  if reaper.kbd_getTextFromCmd and reaper.SectionFromUniqueID then
    local n = reaper.kbd_getTextFromCmd(cmd, reaper.SectionFromUniqueID(sec))
    if n and n ~= "" then return n end
  end
  return nil
end

----------------------------------------------------------------------------- data
--[[ presets/<name>.ini, one file per preset (the file name is the preset name)
  #format=2
  arrange=1|_RS...|my comment|Script: something.lua
  midi=0|_S&M_ME_PIANO_CYCLACTION14||Custom ACycle: ...
  resources/startup_comments.ini: startup_comment=<id>|<text>, startup_name=<id>|<action name>
  Before 1.7.0 every preset was a [block] of resources/profiles.ini (format 1 had no comment field)
]]
local uid_counter = 0
local function new_uid() uid_counter = uid_counter + 1 return uid_counter end

-- Rows "arrange=..." / "midi=..." of a preset (v2: with the comment field)
local function parse_row(cur, line, v2)
  local key, on, id, rest = line:match("^(%a+)=([01])|([^|]*)|?(.*)$")
  if key and (key == "arrange" or key == "midi") and id ~= "" then
    local comment, label = "", rest
    if v2 then comment, label = rest:match("^([^|]*)|?(.*)$") end
    local t = cur[key]
    t[#t + 1] = { uid = new_uid(), on = on == "1", id = id, name = label or "", comment = comment or "" }
  end
end

local function lines_of(s)
  local t = {}
  for line in (s .. "\n"):gmatch("([^\r\n]*)\r?\n") do t[#t + 1] = line end
  return t
end

-- Old single file (before 1.7.0)
local function load_old_data()
  local s = read_file(OLD_DATA_FILE)
  if not s then return nil end
  local D = { profiles = {}, startup_comments = {} }
  local cur
  local v2 = s:find("#format=2", 1, true) ~= nil
  for _, line in ipairs(lines_of(s)) do
    local name = line:match("^%[(.*)%]%s*$")
    local sc_id, sc_text = line:match("^startup_comment=([^|]+)|(.*)$")
    if sc_id then
      D.startup_comments[sc_id] = sc_text
    elseif name then
      cur = { name = name, arrange = {}, midi = {} }
      D.profiles[#D.profiles + 1] = cur
    elseif cur then
      parse_row(cur, line, v2)
    end
  end
  return D
end

local function preset_files()
  local out, i = {}, 0
  reaper.EnumerateFiles(PRESET_DIR, -1) -- forget the cached listing
  while true do
    local f = reaper.EnumerateFiles(PRESET_DIR, i)
    if not f then break end
    local name = f:match("^(.*)%.ini$")
    if name then out[#out + 1] = name end
    i = i + 1
  end
  table.sort(out, function(a, b) return a:lower() < b:lower() end)
  return out
end

local save_data

local function load_data()
  local names = preset_files()
  if #names == 0 then
    -- first launch of 1.7.0: the profiles of resources/profiles.ini become presets
    local old = load_old_data()
    if old and #old.profiles > 0 and save_data(old) then
      os.rename(OLD_DATA_FILE, SCRIPT_DIR .. "/resources/profiles (before presets).ini")
      return old
    end
    return nil
  end
  local D = { profiles = {}, startup_comments = {}, startup_names = {} }
  for _, name in ipairs(names) do
    local s = read_file(PRESET_DIR .. "/" .. name .. ".ini")
    if s then
      local cur = { name = name, arrange = {}, midi = {} }
      for _, line in ipairs(lines_of(s)) do parse_row(cur, line, true) end
      D.profiles[#D.profiles + 1] = cur
    end
  end
  local c = read_file(COMMENTS_FILE)
  if c then
    for _, line in ipairs(lines_of(c)) do
      local sc_id, sc_text = line:match("^startup_comment=([^|]+)|(.*)$")
      if sc_id then D.startup_comments[sc_id] = sc_text end
      local sn_id, sn_name = line:match("^startup_name=([^|]+)|(.*)$")
      if sn_id then D.startup_names[sn_id] = sn_name end
    end
  end
  return D
end

-- Write a file through a temporary copy, so a failed write never leaves half a file
local function write_file(path, text)
  local tmp = path .. ".tmp"
  local f = io.open(tmp, "w")
  if not f then return false end
  f:write(text)
  f:close()
  os.remove(path)
  return os.rename(tmp, path) and true or false
end

function save_data(D)
  reaper.RecursiveCreateDirectory(PRESET_DIR, 0)
  reaper.RecursiveCreateDirectory(SCRIPT_DIR .. "/resources", 0)
  local ok, keep = true, {}
  for _, p in ipairs(D.profiles) do
    local out = { "# Lolol Startup Actions preset", "#format=2" }
    for _, key in ipairs({ "arrange", "midi" }) do
      for _, e in ipairs(p[key]) do
        local label = (e.name or ""):gsub("[\r\n]", " ")
        local comment = (e.comment or ""):gsub("[\r\n]", " "):gsub("|", "/")
        out[#out + 1] = key .. "=" .. (e.on and "1" or "0") .. "|" .. e.id .. "|" .. comment .. "|" .. label
      end
    end
    ok = write_file(PRESET_DIR .. "/" .. p.name .. ".ini", table.concat(out, "\n") .. "\n") and ok
    keep[#keep + 1] = p.name
  end
  -- presets that were renamed or deleted (Windows/macOS: "home.ini" is the same file as "Home.ini")
  for _, name in ipairs(preset_files()) do
    local kept = false
    for _, k in ipairs(keep) do if same_path(k, name) then kept = true break end end
    if not kept then os.remove(PRESET_DIR .. "/" .. name .. ".ini") end
  end
  local ids = {}
  for id, c in pairs(D.startup_comments or {}) do
    if c ~= "" then ids[#ids + 1] = id end
  end
  table.sort(ids)
  local out = { "# Lolol Startup Actions -- comments of the Reaper native startup tab" }
  for _, id in ipairs(ids) do
    out[#out + 1] = "startup_comment=" .. id .. "|" .. D.startup_comments[id]:gsub("[\r\n]", " ")
    local name = (D.startup_names or {})[id]
    if name and name ~= "" then out[#out + 1] = "startup_name=" .. id .. "|" .. name:gsub("[\r\n]", " ") end
  end
  ok = write_file(COMMENTS_FILE, table.concat(out, "\n") .. "\n") and ok
  return ok
end

local function find_profile(D, name)
  if not D then return nil end
  for i, p in ipairs(D.profiles) do
    if p.name == name then return p, i end
  end
  return nil
end

local function startup_profile_name()
  return reaper.GetExtState(EXT, "startup_profile")
end

local function set_startup_profile_name(name)
  reaper.SetExtState(EXT, "startup_profile", name or "", true)
end

----------------------------------------------------------------------------- running
local function run_main(list)
  local n = 0
  for _, e in ipairs(list) do
    if e.on then
      local cmd = cmd_of(e.id)
      if cmd ~= 0 then reaper.Main_OnCommandEx(cmd, 0, 0) n = n + 1 end
    end
  end
  return n
end

local function run_midi(me, list)
  local n = 0
  for _, e in ipairs(list) do
    if e.on then
      local cmd = cmd_of(e.id)
      if cmd ~= 0 then reaper.MIDIEditor_OnCommand(me, cmd) n = n + 1 end
    end
  end
  return n
end

local function count_on(list)
  local n = 0
  for _, e in ipairs(list) do if e.on then n = n + 1 end end
  return n
end

----------------------------------------------------------------------------- startup mode
if MODE == "startup" then
  local D = load_data()
  local p = find_profile(D, startup_profile_name())
  if p then
    if count_on(p.arrange) > 0 then
      reaper.defer(function() run_main(p.arrange) end) -- once REAPER has finished starting
    end
    if count_on(p.midi) > 0 then
      local function wait_midi()
        local me = reaper.MIDIEditor_GetActive()
        if not me then reaper.defer(wait_midi) return end
        run_midi(me, p.midi)
      end
      reaper.defer(wait_midi)
    end
  end
  return
end
