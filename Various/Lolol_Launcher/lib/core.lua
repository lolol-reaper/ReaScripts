-- @noindex
-- core.lua : settings, texts, platform (Windows / Linux / macOS) and saving.
-- Each part below is a module, loaded with require("<name>") as usual.

---------------------------------------------------------------- config

package.preload["config"] = function(...)
-- config.lua : constants and default settings.

local Config = {}

Config.NAME     = "Lolol Launcher"
Config.VERSION  = ""             -- set at start from the @version line of Lolol_Launcher.lua
Config.FONT_SIZE = 13            -- same text size as the other Lolol scripts
Config.ACCENT    = 0x5B8DEF      -- colour of this script (band at the top, selected tab), see lib/theme.lua
Config.RECENT_MIN, Config.RECENT_MAX = 10, 50
Config.EXT_KEY  = "Lolol_Launcher"   -- ExtState section / data folder name
Config.UNDO_MAX = 100

-- Column definitions. `id` is stable (saved in settings, used for sorting).
Config.COLUMNS = {
  { id = "rank",     width = 60,  stretch = false, recent_only = true },  -- position in REAPER's recent list
  { id = "name",     width = 260, stretch = true  },
  { id = "path",     width = 380, stretch = true  },
  { id = "modified", width = 130, stretch = false },
  { id = "created",  width = 130, stretch = false },
  { id = "size",     width = 80,  stretch = false },
}

Config.DEFAULT_SETTINGS = {
  columns         = { rank = true, name = true, path = true, modified = true, created = false, size = true },
  date_format     = "%d/%m/%Y %H:%M",
  skip_if_project = true,          -- launched with REAPER: not shown when REAPER already loaded a project
  close_on_open   = true,          -- close the launcher after opening a project
  open_in_new_tab = false,         -- Enter / double-click opens in a new tab
  confirm_remove  = true,          -- ask before removing lines
  show_full_path  = false,         -- false = folder only, shortened from the left
  templates_subdirs = true,        -- scan ProjectTemplates sub folders
  max_recent      = 50,            -- number of recent projects shown (10 to 50)
  favs_first      = true,          -- favorites always at the top, whatever the sort
  missing_last    = false,         -- missing files always at the bottom, whatever the sort
  missing_alpha   = 0.55,          -- opacity of missing lines
}

-- Layout remembered between sessions (window position/size, column widths, sort).
Config.DEFAULT_LAYOUT = {
  windows = {},     -- [window id] = { x, y, w, h }
  widths  = {},     -- [column id] = pixels
  sort    = {},     -- [tab] = { col = "name", asc = true }
}

return Config
end

---------------------------------------------------------------- i18n

package.preload["i18n"] = function(...)
-- i18n.lua : user interface strings (English). Add a table to S for another language.

local I18n = { lang = "en" }

local S = {
  en = {
    tab_recent = "Recent", tab_templates = "Templates",
    search_hint = "Search (name or path)...",
    col_rank = "Recent", col_name = "Name", col_path = "Path", col_modified = "Modified", col_created = "Created", col_size = "Size",
    btn_open = "Open", btn_open_tab = "Open in new tab", btn_fav = "Favorite", btn_unfav = "Not favorite",
    btn_remove_sel = "Remove selected",
    btn_undo = "Undo", btn_redo = "Redo",
    set_launch = "Launch with REAPER", set_skip = "...but not when REAPER loads a project on its own",
    btn_settings = "Settings",
    btn_new_project = "New project", btn_new_tab = "New tab", btn_open_file = "Open file...",
    tip_new_project = "File: New project", tip_new_tab = "File: New project tab", tip_open_file = "File: Open project",
    tip_open_multi = "Several lines selected: only the first one opens",
    tip_open_tab_multi = "Several lines selected: each opens in its own new tab", btn_help = "Help", btn_close = "Close",
    ctx_open = "Open", ctx_open_tab = "Open in new tab", ctx_open_template = "New project from template",
    ctx_fav = "Add to favorites", ctx_unfav = "Remove from favorites", ctx_remove = "Remove from list",
    ctx_folder = "Show in folder", ctx_copy = "Copy path", ctx_select_all = "Select all",
    status_items = "%d line(s)", status_sel = "%d selected",
    confirm_remove = "Remove %d line(s) from the Lolol Launcher list?\n\n"
      .. "Only the launcher list changes: REAPER's File > Recent projects menu is not modified\n"
      .. "and no file is deleted. A removed line comes back if the project is opened or saved again.\n"
      .. "Ctrl+Z to undo.",
    missing_tip = "File not found on disk",
    no_js = "js_ReaScriptAPI missing: limited dates and size.",
    set_general = "General", set_columns = "Columns", set_display = "Display",
    set_date = "Date format", set_max_recent = "Recent projects shown (10 to 50)",
    set_close = "Close launcher after opening", set_newtab = "Open in a new tab by default",
    set_confirm = "Confirm before removing lines", set_fullpath = "Show full path",
    set_subdirs = "Scan template sub folders", 
    set_missing_alpha = "Missing lines opacity",
    set_favs_first = "Keep favorites at the top, whatever the sort",
    set_missing_last = "Keep missing files at the bottom, whatever the sort",
    set_reset = "Reset to defaults",
  },
}

function I18n.set(lang) if S[lang] then I18n.lang = lang end end

-- I18n.t("key") or I18n.t("key", fmt args...)
function I18n.t(key, ...)
  local s = (S[I18n.lang] and S[I18n.lang][key]) or S.en[key] or key
  if select("#", ...) > 0 then return s:format(...) end
  return s
end

return I18n
end

---------------------------------------------------------------- platform

package.preload["platform"] = function(...)
-- platform.lua : everything that depends on the OS or on optional extensions.
-- Windows, Linux and macOS are handled here so the rest of the code stays portable.

local P = {}

local os_name = reaper.GetOS()
P.is_windows = os_name:find("Win") ~= nil
P.is_mac     = os_name:find("OSX") ~= nil or os_name:find("mac") ~= nil
P.is_linux   = not P.is_windows and not P.is_mac
P.sep        = P.is_windows and "\\" or "/"
P.has_js     = reaper.JS_File_Stat ~= nil
P.has_sws    = reaper.CF_ShellExecute ~= nil

-- Use the OS separator everywhere, collapse doubles (keeps a UNC \\ prefix).
function P.normalize(path)
  if not path or path == "" then return "" end
  local unc = P.is_windows and path:match("^[\\/][\\/]") and "\\\\" or ""
  path = path:gsub("[\\/]+", P.sep)
  if unc ~= "" then path = unc .. path:gsub("^[\\/]+", "") end
  return path
end

-- Key used to compare paths (case-insensitive on Windows).
function P.key(path)
  local n = P.normalize(path)
  return P.is_windows and n:lower() or n
end

function P.join(a, b)
  if a:sub(-1) == "/" or a:sub(-1) == "\\" then return a .. b end
  return a .. P.sep .. b
end

function P.dirname(path)  return path:match("^(.*)[\\/][^\\/]*$") or "" end
function P.basename(path) return path:match("[^\\/]+$") or path end
function P.stem(path)     return (P.basename(path):gsub("%.[^%.]+$", "")) end

function P.exists(path)
  if not path or path == "" then return false end
  if reaper.file_exists then return reaper.file_exists(path) end
  local f = io.open(path, "rb"); if f then f:close(); return true end
  return false
end

-- "2026.12.06 21:14:03" (or similar) -> epoch seconds
local function parse_time(s)
  if type(s) ~= "string" then return nil end
  local y, mo, d, h, mi, se = s:match("(%d+)%D(%d+)%D(%d+)%D+(%d+)%D(%d+)%D(%d+)")
  if not y then return nil end
  return os.time({ year = tonumber(y), month = tonumber(mo), day = tonumber(d),
                   hour = tonumber(h), min = tonumber(mi), sec = tonumber(se) })
end

-- Returns { size = bytes|nil, modified = epoch|nil, created = epoch|nil }
-- Note: "created" is the creation time on Windows; on Linux/macOS the OS
-- often only reports the last status change time.
function P.stat(path)
  local info = {}
  if P.has_js then
    local ok, size, _, mtime, ctime = reaper.JS_File_Stat(path)
    if ok == 0 then
      info.size, info.modified, info.created = size, parse_time(mtime), parse_time(ctime)
      return info
    end
  end
  local f = io.open(path, "rb")
  if f then info.size = f:seek("end"); f:close() end
  return info
end

-- Quote a path for the shell: "..." on Windows, '...' on Linux/macOS (no $ or ` expansion)
local function quote(s)
  if P.is_windows then return '"' .. s .. '"' end
  return "'" .. s:gsub("'", "'\\''") .. "'"
end

-- Open the folder containing `path`, selecting the file when possible.
function P.show_in_folder(path)
  if reaper.CF_LocateInExplorer and P.exists(path) then
    reaper.CF_LocateInExplorer(path); return
  end
  local dir = P.dirname(path)
  if P.is_windows then
    reaper.ExecProcess('explorer.exe /select,' .. quote(path), -1)
  elseif P.is_mac then
    os.execute("open -R " .. quote(path) .. " &")
  else
    os.execute("xdg-open " .. quote(dir) .. " >/dev/null 2>&1 &")
  end
end

-- Open any file with its default application (PDF, MD...).
function P.open_file(path)
  if reaper.CF_ShellExecute then reaper.CF_ShellExecute(path); return end
  if P.is_windows then
    os.execute('start "" ' .. quote(path))
  elseif P.is_mac then
    os.execute("open " .. quote(path) .. " &")
  else
    os.execute("xdg-open " .. quote(path) .. " >/dev/null 2>&1 &")
  end
end

-- Recursive list of files whose extension matches `ext` (lower case, no dot).
function P.scan(dir, ext, recursive, out)
  out = out or {}
  reaper.EnumerateFiles(dir, -1) -- clear REAPER's directory cache
  local i = 0
  while true do
    local f = reaper.EnumerateFiles(dir, i)
    if not f then break end
    if f:lower():match("%.([^%.]+)$") == ext then out[#out + 1] = P.join(dir, f) end
    i = i + 1
  end
  if recursive then
    reaper.EnumerateSubdirectories(dir, -1)
    i = 0
    while true do
      local d = reaper.EnumerateSubdirectories(dir, i)
      if not d then break end
      P.scan(P.join(dir, d), ext, true, out)
      i = i + 1
    end
  end
  return out
end

function P.ensure_dir(dir)
  reaper.RecursiveCreateDirectory(dir, 0)
end

return P
end

---------------------------------------------------------------- storage

package.preload["storage"] = function(...)
-- storage.lua : settings and window layout in REAPER's ExtState (section Lolol_Launcher),
-- favorites and removed lines in data/state.lua next to the script.

local P      = require("platform")
local Config = require("config")

local Storage = {}

-- file used before 0.9 (read once if nothing was saved the new way yet)
local OLD_FILE = P.join(P.join(P.join(reaper.GetResourcePath(), "Data"), Config.EXT_KEY), "state.lua")

function Storage.init(script_dir)
  Storage.dir  = P.join(script_dir, "data")
  Storage.file = P.join(Storage.dir, "state.lua")
end

local function serialize(v, indent)
  indent = indent or ""
  local t = type(v)
  if t == "string" then return string.format("%q", v)
  elseif t == "number" or t == "boolean" then return tostring(v)
  elseif t == "table" then
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local inner, parts = indent .. "  ", {}
    for _, k in ipairs(keys) do
      local ks = type(k) == "string" and string.format("[%q]", k) or ("[" .. tostring(k) .. "]")
      parts[#parts + 1] = inner .. ks .. " = " .. serialize(v[k], inner)
    end
    if #parts == 0 then return "{}" end
    return "{\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "}"
  end
  return "nil"
end

-- Copy missing keys of `defaults` into `t` (recursively).
local function merge_defaults(t, defaults)
  for k, v in pairs(defaults) do
    if t[k] == nil then
      if type(v) == "table" then t[k] = {}; merge_defaults(t[k], v) else t[k] = v end
    elseif type(v) == "table" and type(t[k]) == "table" then
      merge_defaults(t[k], v)
    end
  end
  return t
end
Storage.merge_defaults = merge_defaults

function Storage.deep_copy(v)
  if type(v) ~= "table" then return v end
  local c = {}
  for k, x in pairs(v) do c[k] = Storage.deep_copy(x) end
  return c
end

local function read_table(text)
  if not text or text == "" then return nil end
  local chunk = load("return " .. text, "state", "t", {})   -- empty env: data only
  local ok, res = pcall(chunk or function() end)
  return ok and type(res) == "table" and res or nil
end

local function read_file(path)
  local f = io.open(path, "r"); if not f then return nil end
  local text = f:read("a"); f:close()
  return read_table(text)
end

local function get_ext(key) return read_table(reaper.GetExtState(Config.EXT_KEY, key)) end
local function set_ext(key, v)
  reaper.SetExtState(Config.EXT_KEY, key, (serialize(v):gsub("\n%s*", " ")), true)
end

-- Returns { settings = {...}, favs = { [pathkey]=true }, hidden = { [pathkey]=date }, layout = {...} }
function Storage.load()
  local lines = read_file(Storage.file)
  local settings, layout = get_ext("settings"), get_ext("layout")
  local old = (not lines and not settings) and read_file(OLD_FILE) or {}
  lines = lines or old
  local data = {
    settings = merge_defaults(settings or old.settings or {}, Config.DEFAULT_SETTINGS),
    layout   = merge_defaults(layout or old.layout or {}, Config.DEFAULT_LAYOUT),
    favs     = lines.favs or {},
    hidden   = lines.hidden or {},
  }
  return data
end

function Storage.save(data)
  set_ext("settings", data.settings)
  set_ext("layout", data.layout)
  P.ensure_dir(Storage.dir)
  local tmp = Storage.file .. ".tmp"
  local f = io.open(tmp, "w")
  if not f then return false end
  f:write(serialize({ favs = data.favs, hidden = data.hidden })); f:close()
  os.remove(Storage.file)
  return os.rename(tmp, Storage.file)
end

return Storage
end

return true
