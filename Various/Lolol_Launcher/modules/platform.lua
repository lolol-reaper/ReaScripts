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

local function quote(s) return '"' .. s:gsub('"', '\\"') .. '"' end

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
