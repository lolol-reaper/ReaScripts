-- history.lua : undo / redo for line states (greyed and removed lines).
-- Each action pushes a snapshot of the state taken *before* the change.

local Storage = require("storage")
local Config  = require("config")

local History = { undo_stack = {}, redo_stack = {} }

local function snapshot(data, label)
  return { label = label, greyed = Storage.deep_copy(data.greyed), hidden = Storage.deep_copy(data.hidden) }
end

local function restore(data, snap)
  data.greyed, data.hidden = Storage.deep_copy(snap.greyed), Storage.deep_copy(snap.hidden)
end

-- Call before modifying data.greyed / data.hidden.
function History.push(data, label)
  local u = History.undo_stack
  u[#u + 1] = snapshot(data, label)
  if #u > Config.UNDO_MAX then table.remove(u, 1) end
  History.redo_stack = {}
end

function History.can_undo() return #History.undo_stack > 0 end
function History.can_redo() return #History.redo_stack > 0 end
function History.undo_label() local s = History.undo_stack[#History.undo_stack]; return s and s.label end
function History.redo_label() local s = History.redo_stack[#History.redo_stack]; return s and s.label end

function History.undo(data)
  local snap = table.remove(History.undo_stack)
  if not snap then return false end
  History.redo_stack[#History.redo_stack + 1] = snapshot(data, snap.label)
  restore(data, snap)
  return true
end

function History.redo(data)
  local snap = table.remove(History.redo_stack)
  if not snap then return false end
  History.undo_stack[#History.undo_stack + 1] = snapshot(data, snap.label)
  restore(data, snap)
  return true
end

return History
