-- help.lua : help = the PDF next to the script (help/Lolol_Launcher help.pdf),
-- opened with the system's PDF viewer.

local P = require("platform")

local Help = { dir = nil }

function Help.pdf() return P.join(Help.dir, "Lolol_Launcher help.pdf") end

function Help.open()
  local pdf = Help.pdf()
  if P.exists(pdf) then P.open_file(pdf)
  else reaper.MB("Help file not found:\n" .. pdf, "Lolol Launcher", 0) end
end

return Help
