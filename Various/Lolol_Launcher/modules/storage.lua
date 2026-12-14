-- storage.lua : saves settings and line states (greyed / removed) to disk.
-- The file lives in <REAPER resource>/Data/Lolol_Launcher/ so that a ReaPack
-- update of the script never erases it.

local P      = require("platform")
local Config = require("config")

local Storage = {}

Storage.dir  = P.join(P.join(reaper.GetResourcePath(), "Data"), Config.EXT_KEY)
Storage.file = P.join(Storage.dir, "state.lua")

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

-- Returns { settings = {...}, greyed = { [pathkey]=true }, hidden = { [pathkey]=true }, window = {...} }
function Storage.load()
  local data
  local f = io.open(Storage.file, "r")
  if f then
    local text = f:read("a"); f:close()
    local chunk = load("return " .. text, "state", "t", {})   -- empty env: data only
    local ok, res = pcall(chunk or function() end)
    if ok and type(res) == "table" then data = res end
  end
  data = data or {}
  data.settings = merge_defaults(data.settings or {}, Config.DEFAULT_SETTINGS)
  data.greyed   = data.greyed or {}
  data.hidden   = data.hidden or {}
  data.layout   = merge_defaults(data.layout or {}, Config.DEFAULT_LAYOUT)
  return data
end

function Storage.save(data)
  P.ensure_dir(Storage.dir)
  local tmp = Storage.file .. ".tmp"
  local f = io.open(tmp, "w")
  if not f then return false end
  f:write(serialize(data)); f:close()
  os.remove(Storage.file)
  return os.rename(tmp, Storage.file)
end

return Storage
