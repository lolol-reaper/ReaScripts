-- sidebar.lua : buttons on the left of the table.
-- Group 1: open the selected lines. Group 2: REAPER file actions.

local I18n  = require("i18n")
local Model = require("model")
local Theme = require("theme")

local Sidebar = {}
local t = I18n.t

local LABELS = { "btn_open", "btn_open_tab", "btn_new_project", "btn_new_tab", "btn_open_file" }

-- Width of the column: widest label + frame padding.
function Sidebar.width(ImGui, ctx)
  local w = 0
  for _, k in ipairs(LABELS) do w = math.max(w, (ImGui.CalcTextSize(ctx, t(k)))) end
  local pad_x = ImGui.GetStyleVar(ctx, ImGui.StyleVar_FramePadding)
  return math.floor(w + pad_x * 2 + 8)
end

-- Height needed by the buttons (used for the minimum window size).
function Sidebar.height(ImGui, ctx)
  return ImGui.GetFrameHeightWithSpacing(ctx) * #LABELS + ImGui.GetFrameHeight(ctx)
end

function Sidebar.draw(ImGui, ctx, A, width)
  local sel = Model.selected_rows()
  local can_open = false
  for _, r in ipairs(sel) do if r.exists then can_open = true; break end end
  local multi = #sel > 1

  ImGui.BeginGroup(ctx)
  if not can_open then ImGui.BeginDisabled(ctx) end
  if ImGui.Button(ctx, t("btn_open"), width) then A.open_selected(false) end
  Theme.tooltip(ImGui, ctx, multi and t("tip_open_multi") or "Enter / double-click")
  if ImGui.Button(ctx, t("btn_open_tab"), width) then A.open_selected(true) end
  Theme.tooltip(ImGui, ctx, multi and t("tip_open_tab_multi") or "Ctrl+Enter / middle-click")
  if not can_open then ImGui.EndDisabled(ctx) end

  ImGui.Dummy(ctx, width, ImGui.GetFrameHeight(ctx))   -- space between the two groups

  if ImGui.Button(ctx, t("btn_new_project"), width) then A.reaper_command(40023) end
  Theme.tooltip(ImGui, ctx, t("tip_new_project"))
  if ImGui.Button(ctx, t("btn_new_tab"), width) then A.reaper_command(40859) end
  Theme.tooltip(ImGui, ctx, t("tip_new_tab"))
  if ImGui.Button(ctx, t("btn_open_file"), width) then A.reaper_command(40025) end
  Theme.tooltip(ImGui, ctx, t("tip_open_file"))
  ImGui.EndGroup(ctx)
end

return Sidebar
