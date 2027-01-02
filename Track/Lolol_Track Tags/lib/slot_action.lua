-- @noindex
-- Shared code of the actions (tag slots, ALL, MASTER): leaves a request that the Track Tags bar reads
-- (process_slot_requests in Lolol_Track Tags.lua). Does nothing when the bar is closed.
return function(mode, slot)
  -- REAPER 7.03+: a fast second press restarts the action instead of showing a dialog
  if reaper.set_action_options then reaper.set_action_options(1 | 2) end
  local old = reaper.GetExtState("lolo_TrackTags", "slot_request")
  if #old > 500 then old = "" end -- bar closed: nobody empties the list
  local now = math.floor(reaper.time_precise() * 1000)
  reaper.SetExtState("lolo_TrackTags", "slot_request", ("%s%s %d %d;"):format(old, mode, slot, now), false)
  reaper.defer(function() end) -- no undo point
end
