-- @noindex
local dir = select(2, reaper.get_action_context()):match("^(.*)[/\\]")
dofile(dir .. "/../lib/slot_action.lua")("scroll", 11)
