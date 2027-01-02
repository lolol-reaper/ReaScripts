-- @noindex
local App = ...
local r, core, act = reaper, App.core, App.actions
local M = {}
local MAX_FILE, MAX_TOTAL, MAX_LUA = 1024 * 1024, 4 * 1024 * 1024, 60

local function count(dir)
  local n = 0
  while n < 1000 and r.EnumerateFiles(dir, n) do n = n + 1 end
  return n
end

local function plural(n, word) return n .. " " .. word .. (n == 1 and "" or "s") end

---------------------------------------------------------------- description written in the file
local function clean(s)
  s = s:gsub("[*`#]+", " "):gsub("[ \t]+", " ")
  s = core.trim(s)
  if #s > 700 then
    s = s:sub(1, 700):gsub("[\128-\191]*$", ""):gsub("[\192-\255]$", ""):gsub("%s%S*$", "") .. "..."
  end
  return s ~= "" and s or nil
end

local function header(src)
  local lines, n = {}, 0
  for line in (src:sub(1, 40000) .. "\n"):gmatch("(.-)\r*\n") do
    n = n + 1
    if n > 250 then break end
    lines[n] = line
  end
  local desc, about
  for i, line in ipairs(lines) do
    local bare = line:gsub("^%s*[%-/#*;]*%s*", "")
    if not desc then
      desc = bare:match("^@description%s+(.+)") or bare:match("^[Dd]escription:%s*(.+)") or bare:match("^ReaScript [Nn]ame:%s*(.+)")
    end
    if not about then
      local rest = bare:match("^@about%s*(.*)$") or bare:match("^[Aa]bout:%s*(.*)$")
      if rest then
        local t = { rest }
        for k = i + 1, #lines do
          local l = lines[k]
          if not l:match("^%s*%-%-") and not l:match("^%s*//") and not l:match("^%s*#") and not l:match("^%s*%*") and not l:match("^%s+%S") and l ~= "" then break end
          local b = l:gsub("^%s*[%-/*;]+", "")
          if b:match("^%s*@%a") or l:match("%]%]") then break end
          b = core.trim(b)
          -- Titles and the headings of long help texts are not a description.
          if b:match("^#") then if #table.concat(t) > 0 then break end
          elseif b == "" then if #table.concat(t) > 0 then break end
          else t[#t + 1] = b end
        end
        about = clean(table.concat(t, " "))
      end
    end
  end
  desc = desc and clean(desc)
  if about and desc and core.norm(about):find(core.norm(desc), 1, true) then return about end
  if about and desc then return desc .. "\n" .. about end
  return about or desc
end

---------------------------------------------------------------- what the code stores outside of its folder
local function strip(src)
  return (src:gsub("%-%-%[(=*)%[.-%]%1%]", " "):gsub("%-%-[^\n]*", ""))
end

local function scan(src, found)
  for args in src:gmatch("SetExtState%s*(%b())") do
    if not args:match(",%s*false%s*%)$") then
      found.ext = found.ext or {}
      local name = args:match("^%(%s*[\"']([^\"']+)[\"']")
      if name then found.ext[name] = true end
    end
  end
  if src:find("SetProjExtState%s*%(") then found.proj = true end
  if src:find("P_EXT", 1, true) then found.track = true end
  if src:find("CreateContext%s*%(") then found.imgui = true end
  if src:find("__startup.lua", 1, true) then found.startup = true end
  if src:find("BR_Win32_WritePrivateProfileString", 1, true) then found.ini = true end
  if src:find("AddRemoveReaScript", 1, true) then found.actions = true end
  for args in src:gmatch("io%.open%s*(%b())") do
    if args:match(",%s*[\"'][wa]") then found.files = true end
  end
end

local function stored(found)
  local out = {}
  if found.ext then
    local names = {}
    for n in pairs(found.ext) do names[#names + 1] = n end
    table.sort(names)
    if #names > 4 then names[5] = "..." end
    out[#out + 1] = "Settings in reaper-extstate.ini" .. (#names > 0 and " (" .. table.concat(names, ", ", 1, math.min(#names, 5)) .. ")" or "")
  end
  if found.imgui then out[#out + 1] = "Window size and position in the ReaImGui folder of REAPER" end
  if found.proj then out[#out + 1] = "Data in the project file (.RPP)" end
  if found.track then out[#out + 1] = "Data on tracks, items or takes, in the project file" end
  if found.startup then out[#out + 1] = "Mentions Scripts/__startup.lua" end
  if found.ini then out[#out + 1] = "Writes in an .ini file" end
  if found.actions then out[#out + 1] = "Can add or remove scripts in the action list" end
  if found.files then out[#out + 1] = "Writes its own files" end
  return out
end

---------------------------------------------------------------- one script
local function inspect(a)
  local path = a.script.abs
  local dir, file = path:match("^(.*)[/\\]([^/\\]+)$")
  local o = { dir = dir }
  local src = core.read(path)
  if not src then return o end
  src = src:sub(1, MAX_FILE)
  o.desc = header(src)

  local found, total = {}, #src
  scan(strip(src), found)

  local others = 0
  for _, e in pairs(act.kb.scr) do
    local p = e.info and e.info.abs or core.join(r.GetResourcePath(), "Scripts", e.rel)
    if p ~= path and p:match("^(.*)[/\\]") == dir then others = others + 1 end
  end
  local folder = dir:match("([^/\\]+)$") or dir
  local same = core.norm(folder) == core.norm((file:gsub("%.%w+$", "")))
  local files, subs, names = count(dir), {}, {}
  local i = 0
  while i < 100 do
    local d = r.EnumerateSubdirectories(dir, i)
    if not d then break end
    i = i + 1
    if d:sub(1, 1) ~= "." then names[#names + 1] = d end
  end
  table.sort(names)
  local root = core.norm(dir) == core.norm(core.join(r.GetResourcePath(), "Scripts"))

  if root then o.folder = "Not in its own folder: directly in Scripts"
  elseif not same and others > 0 then o.folder = "Shared folder, with " .. plural(others, "other action")
  else
    o.own = true
    if files == 1 and #names == 0 then o.folder = "Own folder, the script is alone in it"
    else o.folder = "Own folder, " .. plural(files, "file") end
    for k, d in ipairs(names) do
      if k > 12 then subs[#subs + 1] = "..." break end
      local n = count(core.join(dir, d))
      subs[#subs + 1] = d .. " (" .. (n >= 1000 and "1000+ files" or plural(n, "file")) .. ")"
    end
    if #subs > 0 then o.subs = table.concat(subs, ", ") end
  end

  if o.own then
    local n = 0
    local function read_dir(d, depth)
      local k = 0
      while n < MAX_LUA and total < MAX_TOTAL and k < 1000 do
        local f = r.EnumerateFiles(d, k)
        if not f then break end
        k = k + 1
        local p = core.join(d, f)
        if f:lower():match("%.lua$") and p ~= path then
          n = n + 1
          local s = core.read(p)
          if s and #s <= MAX_FILE then total = total + #s scan(strip(s), found) end
        end
      end
      if depth > 0 then return end
      for _, sd in ipairs(names) do read_dir(core.join(d, sd), 1) end
    end
    read_dir(dir, 0)
  end
  o.stored = stored(found)
  return o
end

local cache, version = {}, nil
function M.get(a)
  if version ~= act.kb then cache, version = {}, act.kb end
  if not cache[a.key] then
    local ok, o = pcall(inspect, a)
    cache[a.key] = ok and o or { dir = a.script.abs:match("^(.*)[/\\]") }
  end
  return cache[a.key]
end
M.header = header
return M
