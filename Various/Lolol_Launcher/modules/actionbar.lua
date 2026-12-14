-- actionbar.lua : bottom bar.
-- Row 1: line actions on the left, "?" (help) and Close on the right.
-- Row 2: counters.

local I18n    = require("i18n")
local Model   = require("model")
local History = require("history")
local Theme   = require("theme")
local P       = require("platform")

local Actionbar = {}
local t = I18n.t

local function button(ImGui, ctx, label, enabled, tip)
  if not enabled then ImGui.BeginDisabled(ctx) end
  local r = ImGui.Button(ctx, label)
  if not enabled then ImGui.EndDisabled(ctx) end
  Theme.tooltip(ImGui, ctx, tip)
  return r and enabled
end

function Actionbar.height(ImGui, ctx)
  return ImGui.GetFrameHeightWithSpacing(ctx) * 2 + 4
end

-- Minimum width of row 1 (used for the minimum window size).
local ROW1 = { "btn_ungrey", "btn_remove_invalid", "btn_undo", "btn_redo", "btn_refresh" }
function Actionbar.min_width(ImGui, ctx)
  local pad = ImGui.GetStyleVar(ctx, ImGui.StyleVar_FramePadding) * 2
  local w = 0
  for _, k in ipairs(ROW1) do w = w + ImGui.CalcTextSize(ctx, t(k)) + pad end
  w = w + ImGui.CalcTextSize(ctx, " (000)")          -- missing counter
  local FS = ImGui.GetFontSize(ctx)
  w = w + FS * (6.5 + 2.2 + 0.4)                    -- "?" and Close
  return w + 4 * 2 + 16 * 3 + 16                    -- spacings used in draw()
end

function Actionbar.draw(ImGui, ctx, A)
  local sel = Model.selected_rows()
  local counts = Model.counts()

  -- line actions ---------------------------------------------------------
  local all_grey = #sel > 0
  for _, r in ipairs(sel) do if not Model.is_greyed(r) then all_grey = false; break end end
  if button(ImGui, ctx, t(all_grey and "btn_ungrey" or "btn_grey"), #sel > 0, "G") then A.toggle_grey() end
  ImGui.SameLine(ctx, 0, 4)
  ImGui.PushStyleColor(ctx, ImGui.Col_Text, counts.missing > 0 and Theme.C.missing or Theme.C.text_dim)
  if button(ImGui, ctx, t("btn_remove_invalid") .. " (" .. counts.missing .. ")", counts.missing > 0) then
    A.remove_missing()
  end
  ImGui.PopStyleColor(ctx)

  ImGui.SameLine(ctx, 0, 16)
  if button(ImGui, ctx, t("btn_undo"), History.can_undo(), "Ctrl+Z") then A.undo() end
  ImGui.SameLine(ctx, 0, 4)
  if button(ImGui, ctx, t("btn_redo"), History.can_redo(), "Ctrl+Y") then A.redo() end
  ImGui.SameLine(ctx, 0, 16)
  if button(ImGui, ctx, t("btn_refresh"), true, "F5") then A.refresh() end

  -- "?" (help) and Close, right aligned, as in Lolol_Startup Actions -------
  local FS = ImGui.GetFontSize(ctx)
  local wclose, whelp, gap = FS * 6.5, FS * 2.2, FS * 0.4
  local x = ImGui.GetWindowContentRegionMax(ctx) - wclose - gap - whelp
  ImGui.SameLine(ctx, math.max(ImGui.GetCursorPosX(ctx) + 16, x))
  if ImGui.Button(ctx, "?", whelp, 0) then A.help() end
  Theme.tooltip(ImGui, ctx, t("btn_help") .. " (F1)")
  ImGui.SameLine(ctx, 0, gap)
  if ImGui.Button(ctx, t("btn_close"), wclose, 0) then A.quit() end
  Theme.tooltip(ImGui, ctx, "Esc")

  -- status line ---------------------------------------------------------

  local parts = { t("status_items", counts.total) }
  if #sel > 0 then parts[#parts + 1] = t("status_sel", #sel) end
  ImGui.AlignTextToFramePadding(ctx)
  ImGui.TextColored(ctx, Theme.C.text_dim, table.concat(parts, "   ·   "))
  if not P.has_js then
    ImGui.SameLine(ctx, 0, 16)
    ImGui.TextColored(ctx, Theme.C.missing, t("no_js"))
  end
end

return Actionbar
