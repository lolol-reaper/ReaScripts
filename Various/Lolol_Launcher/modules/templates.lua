-- templates.lua : lists the project templates (.RPP) of
-- <REAPER resource>/ProjectTemplates (and its sub folders if enabled).

local P = require("platform")

local Templates = {}

function Templates.folder()
  return P.join(reaper.GetResourcePath(), "ProjectTemplates")
end

function Templates.list(recursive)
  local files = P.scan(Templates.folder(), "rpp", recursive)
  table.sort(files, function(a, b) return a:lower() < b:lower() end)
  return files
end

return Templates
