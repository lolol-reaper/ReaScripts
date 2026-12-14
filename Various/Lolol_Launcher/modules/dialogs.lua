-- dialogs.lua : confirmation popup before removing lines.
-- Uses an ImGui modal (not reaper.MB) so REAPER is never blocked.

local I18n  = require("i18n")
local Theme = require("theme")

local Dialogs = { pending = nil }   -- { rows = {...}, on_ok = fn }
local t = I18n.t
local ID = "Lolol Launcher##confirm"

function Dialogs.confirm_remove(rows, on_ok)
  Dialogs.pending = { rows = rows, on_ok = on_ok, opened = false }
end

function Dialogs.draw(ImGui, ctx)
  local p = Dialogs.pending
  if not p then return end
  if not p.opened then ImGui.OpenPopup(ctx, ID); p.opened = true end

  local vp = ImGui.GetWindowViewport(ctx)
  local cx, cy = ImGui.Viewport_GetCenter(vp)
  ImGui.SetNextWindowPos(ctx, cx, cy, ImGui.Cond_Appearing, 0.5, 0.5)
  if ImGui.BeginPopupModal(ctx, ID, true, ImGui.WindowFlags_AlwaysAutoResize) then
    ImGui.Text(ctx, t("confirm_remove", #p.rows))
    ImGui.Spacing(ctx)
    local ok = Theme.accent_button(ImGui, ctx, "OK", 100)
      or ImGui.IsKeyPressed(ctx, ImGui.Key_Enter) or ImGui.IsKeyPressed(ctx, ImGui.Key_KeypadEnter)
    ImGui.SameLine(ctx)
    local cancel = ImGui.Button(ctx, "Cancel", 100)
      or ImGui.IsKeyPressed(ctx, ImGui.Key_Escape)
    if ok then p.on_ok() end
    if ok or cancel then ImGui.CloseCurrentPopup(ctx); Dialogs.pending = nil end
    ImGui.EndPopup(ctx)
  else
    Dialogs.pending = nil      -- closed with the title bar X
  end
end

function Dialogs.is_open() return Dialogs.pending ~= nil end

return Dialogs
