-- settings.lua : settings window.

local Config  = require("config")
local I18n    = require("i18n")
local Model   = require("model")
local Storage = require("storage")
local Theme   = require("theme")

local Settings = { open = false }
local t = I18n.t

local DATE_FORMATS = { "%d/%m/%Y %H:%M", "%d/%m/%y", "%Y-%m-%d %H:%M", "%Y-%m-%d", "%m/%d/%Y %H:%M" }

local function checkbox(ImGui, ctx, s, key, label, on_change)
  local changed, v = ImGui.Checkbox(ctx, label, s[key])
  if changed then s[key] = v; if on_change then on_change() end end
  return changed
end

function Settings.draw(ImGui, ctx, A, App)
  if not Settings.open then return end
  local s = Model.data.settings
  local changed = false

  App.restore_window("settings")
  local visible, open = ImGui.Begin(ctx, t("settings_title") .. "###lolol_launcher_settings", true,
    ImGui.WindowFlags_NoCollapse | ImGui.WindowFlags_AlwaysAutoResize)
  if visible then
    App.remember_window("settings")
    ImGui.SeparatorText(ctx, t("set_general"))
    changed = checkbox(ImGui, ctx, s, "close_on_open", t("set_close")) or changed
    changed = checkbox(ImGui, ctx, s, "open_in_new_tab", t("set_newtab")) or changed
    changed = checkbox(ImGui, ctx, s, "confirm_remove", t("set_confirm")) or changed
    changed = checkbox(ImGui, ctx, s, "templates_subdirs", t("set_subdirs"), function()
      if Model.tab == "templates" then Model.refresh() end
    end) or changed

    ImGui.SetNextItemWidth(ctx, 120)
    local chm, n = ImGui.SliderInt(ctx, t("set_max_recent"), s.max_recent, Config.RECENT_MIN, Config.RECENT_MAX)
    if chm then s.max_recent = n; Model.dirty = true; changed = true end

    ImGui.SeparatorText(ctx, t("set_columns"))
    for i, c in ipairs(Config.COLUMNS) do
      if i > 1 then ImGui.SameLine(ctx) end
      local ch, v = ImGui.Checkbox(ctx, t("col_" .. c.id), s.columns[c.id])
      if ch then s.columns[c.id] = v; changed = true end
    end

    ImGui.SeparatorText(ctx, t("set_display"))
    ImGui.SetNextItemWidth(ctx, 160)
    if ImGui.BeginCombo(ctx, t("set_date"), os.date(s.date_format)) then
      for _, fmt in ipairs(DATE_FORMATS) do
        if ImGui.Selectable(ctx, os.date(fmt), s.date_format == fmt) then s.date_format = fmt; changed = true end
      end
      ImGui.EndCombo(ctx)
    end
    changed = checkbox(ImGui, ctx, s, "show_full_path", t("set_fullpath")) or changed
    changed = checkbox(ImGui, ctx, s, "greyed_last", t("set_greyed_last"), function() Model.dirty = true end) or changed
    changed = checkbox(ImGui, ctx, s, "missing_last", t("set_missing_last"), function() Model.dirty = true end) or changed
    ImGui.SetNextItemWidth(ctx, 120)
    local cha, a = ImGui.SliderDouble(ctx, t("set_grey_alpha"), s.grey_alpha, 0.1, 1.0, "%.2f")
    if cha then s.grey_alpha = a; changed = true end

    ImGui.Separator(ctx)
    if ImGui.Button(ctx, t("set_reset")) then
      Model.data.settings = Storage.merge_defaults({}, Config.DEFAULT_SETTINGS)
      Model.dirty = true; changed = true
    end
    ImGui.TextColored(ctx, Theme.C.text_dim, t("set_data") .. " " .. Storage.file)
    ImGui.End(ctx)
  end
  if not open then Settings.open = false end
  if changed then A.save() end
end

return Settings
