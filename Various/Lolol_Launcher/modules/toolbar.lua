-- toolbar.lua : top bar above the table (Recent / Templates switch, search, settings).

local I18n  = require("i18n")
local Model = require("model")
local Theme = require("theme")

local Toolbar = { focus_search = false }
local t = I18n.t

local function tab_button(ImGui, ctx, label, active)
  return Theme.toggle_button(ImGui, ctx, label, active)
end

-- Minimum width: both tabs, a 120 px search field and Settings.
function Toolbar.min_width(ImGui, ctx)
  local pad = ImGui.GetStyleVar(ctx, ImGui.StyleVar_FramePadding) * 2
  local w = 0
  for _, k in ipairs({ "tab_recent", "tab_templates", "btn_settings" }) do
    w = w + ImGui.CalcTextSize(ctx, t(k)) + pad
  end
  return w + 120 + 2 + 14 + 8 + 4
end

function Toolbar.draw(ImGui, ctx, A)
  if tab_button(ImGui, ctx, t("tab_recent"), Model.tab == "recent") then A.set_tab("recent") end
  ImGui.SameLine(ctx, 0, 2)
  if tab_button(ImGui, ctx, t("tab_templates"), Model.tab == "templates") then A.set_tab("templates") end
  Theme.tooltip(ImGui, ctx, "Ctrl+Tab")

  ImGui.SameLine(ctx, 0, 14)
  local pad = ImGui.GetStyleVar(ctx, ImGui.StyleVar_FramePadding) * 2
  local right_w = ImGui.CalcTextSize(ctx, t("btn_settings")) + pad + 8
  ImGui.SetNextItemWidth(ctx, math.max(120, ImGui.GetContentRegionAvail(ctx) - right_w))
  if Toolbar.focus_search then ImGui.SetKeyboardFocusHere(ctx); Toolbar.focus_search = false end
  local changed, text = ImGui.InputTextWithHint(ctx, "##search", t("search_hint"), Model.filter)
  if changed then Model.set_filter(text) end
  Toolbar.search_active = ImGui.IsItemActive(ctx)
  Theme.tooltip(ImGui, ctx, "Ctrl+F")

  ImGui.SameLine(ctx)
  if ImGui.Button(ctx, t("btn_settings")) then A.toggle_settings() end
end

return Toolbar
