-- recent.lua : reads REAPER's recent project list from reaper.ini.
-- REAPER stores it in the [Recent] section as recent01=..., recent02=...
-- This module only reads the file, it never writes reaper.ini.

local P = require("platform")

local Recent = {}

function Recent.list()
  local paths, seen = {}, {}
  local f = io.open(reaper.get_ini_file(), "r")
  if not f then return paths end
  local in_section, entries = false, {}
  for line in f:lines() do
    local section = line:match("^%s*%[(.-)%]")
    if section then
      in_section = (section:lower() == "recent")
    elseif in_section then
      local n, path = line:match("^%s*[Rr]ecent(%d+)%s*=%s*(.-)%s*$")
      if n and path ~= "" then entries[#entries + 1] = { n = tonumber(n), path = path } end
    end
  end
  f:close()
  table.sort(entries, function(a, b) return a.n < b.n end)
  for _, e in ipairs(entries) do
    local k = P.key(e.path)
    if not seen[k] then
      seen[k] = true
      paths[#paths + 1] = P.normalize(e.path)
    end
  end
  return paths
end

return Recent
