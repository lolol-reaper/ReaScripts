-- @noindex
--[[ Lolol theme -- the look shared by the Lolol scripts (ReaImGui 0.10)
  Written by Laurent Lamy (lolol). Copy this file into the lib folder of each script.

  local theme = dofile(script_dir .. "/lib/theme.lua")
  theme.init(ImGui, ctx, font)   -- once, after CreateContext
  theme.ACCENT = 0x2BB3A3        -- colour of the script (band at the top, selected tab)
  each frame: theme.push_palette() and theme.push(FS) before Begin, pops after End

  Everything is sized from the font size, so the look follows Ctrl+wheel.
]]

local M = {
  ROUND = 0.20, PAD_X = 0.55, PAD_Y = 0.28, SEG_GAP = 3, TABLE_PAD_Y = 0.18,
  ACCENT = 0x2BB3A3, ACCENT_FILL = 0x55, -- accent colour, and how strongly it tints a selected segment (0-255)
  COL_OK = 0x5FB36A, COL_WARN = 0xD9A441,
}
local ImGui, ctx

-- ReaImGui raises an error when a name it does not know is read: look optional ones up safely
local function has(name)
  local ok, v = pcall(function() return ImGui[name] end)
  if ok then return v end
  return nil
end

local function rgba(rgb, a) return ((rgb & 0xFFFFFF) << 8) | (a or 0xFF) end
M.rgba = rgba

function M.init(imgui, context, font)
  ImGui, ctx, M.font = imgui, context, font
  M.GET_COLOR = has("GetColor")
  M.POLY = reaper.new_array ~= nil and has("DrawList_AddPolyline") ~= nil
end

local function theme_bg_native()
  local ok, c = pcall(reaper.GetThemeColor, "col_main_bg2", 0)
  if ok and type(c) == "number" and c >= 0 then return c end
  return 3355443
end

-- Same palette as the Lolol_Track Tags windows: the REAPER theme background, darkened,
-- and neutral shades of it. Returns how many colours were pushed.
function M.push_palette()
  local r, g, b = reaper.ColorFromNative(theme_bg_native())
  r, g, b = r * 0.35, g * 0.35, b * 0.35
  local function shade(k)
    local function f(c) return math.floor(c + (255 - c) * k + 0.5) end
    return (f(r) << 24) | (f(g) << 16) | (f(b) << 8) | 0xFF
  end
  local list = {
    { "Col_WindowBg", shade(0) }, { "Col_ChildBg", shade(0) }, { "Col_PopupBg", shade(0.05) },
    { "Col_TitleBg", shade(0.06) }, { "Col_TitleBgActive", shade(0.12) }, { "Col_TitleBgCollapsed", shade(0.06) },
    { "Col_FrameBg", shade(0.12) }, { "Col_FrameBgHovered", shade(0.18) }, { "Col_FrameBgActive", shade(0.24) },
    { "Col_Button", shade(0.14) }, { "Col_ButtonHovered", shade(0.22) }, { "Col_ButtonActive", shade(0.30) },
    { "Col_Header", shade(0.14) }, { "Col_HeaderHovered", shade(0.20) }, { "Col_HeaderActive", shade(0.26) },
    { "Col_Tab", shade(0.10) }, { "Col_TabHovered", shade(0.22) }, { "Col_TabSelected", shade(0.26) },
    { "Col_TabDimmed", shade(0.10) }, { "Col_TabDimmedSelected", shade(0.20) },
    { "Col_TableHeaderBg", shade(0.14) }, { "Col_TableBorderStrong", shade(0.22) },
    { "Col_TableBorderLight", shade(0.16) }, { "Col_TableRowBgAlt", shade(0.04) },
    { "Col_Separator", shade(0.20) }, { "Col_SeparatorHovered", shade(0.30) }, { "Col_SeparatorActive", shade(0.40) },
    { "Col_ScrollbarBg", shade(0.02) }, { "Col_ScrollbarGrab", shade(0.22) },
    { "Col_ScrollbarGrabHovered", shade(0.30) }, { "Col_ScrollbarGrabActive", shade(0.38) },
    { "Col_ResizeGrip", shade(0.18) }, { "Col_ResizeGripHovered", shade(0.30) }, { "Col_ResizeGripActive", shade(0.40) },
    { "Col_CheckMark", 0xE6E6E6FF }, { "Col_SliderGrab", 0xA8A8A8FF }, { "Col_SliderGrabActive", 0xE6E6E6FF },
    { "Col_TextSelectedBg", shade(0.30) }, { "Col_DragDropTarget", 0xD9A441FF },
  }
  local n = 0
  for _, e in ipairs(list) do
    local ok, idx = pcall(function() return ImGui[e[1]] end)
    if ok and idx then
      ImGui.PushStyleColor(ctx, idx, e[2])
      n = n + 1
    end
  end
  return n
end

local ui_vars, ui_cols = 0, 0

function M.with_alpha(col, a) return (col & ~0xFF) | math.floor(a * 255 + 0.5) end

function M.push(FS)
  local r = math.max(2, FS * M.ROUND)
  local vars = {
    { ImGui.StyleVar_FrameRounding, r }, { ImGui.StyleVar_ChildRounding, r },
    { ImGui.StyleVar_PopupRounding, r }, { ImGui.StyleVar_WindowRounding, r },
    { ImGui.StyleVar_TabRounding, r }, { ImGui.StyleVar_GrabRounding, r },
    { ImGui.StyleVar_ScrollbarRounding, r },
  }
  for _, v in ipairs(vars) do ImGui.PushStyleVar(ctx, v[1], v[2]) end
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_FramePadding, math.floor(FS * M.PAD_X + 0.5), math.floor(FS * M.PAD_Y + 0.5))
  ui_vars = #vars + 1
  -- wider zone to grab the window sides (style var of recent Dear ImGui versions only)
  local hover_pad = has("StyleVar_WindowBorderHoverPadding")
  if hover_pad and pcall(ImGui.PushStyleVar, ctx, hover_pad, math.max(8, FS * 0.7)) then
    ui_vars = ui_vars + 1
  end
  local cols = {
    { ImGui.Col_FrameBg, 0.60 }, { ImGui.Col_FrameBgHovered, 0.60 }, { ImGui.Col_FrameBgActive, 0.60 },
    { ImGui.Col_TableBorderLight, 0.45 }, { ImGui.Col_TableBorderStrong, 0.45 },
    { ImGui.Col_Border, 0.55 }, { ImGui.Col_Separator, 0.55 },
  }
  for _, c in ipairs(cols) do
    ImGui.PushStyleColor(ctx, c[1], M.with_alpha(ImGui.GetStyleColor(ctx, c[1]), c[2]))
  end
  ui_cols = #cols
end

function M.pop()
  ImGui.PopStyleColor(ctx, ui_cols)
  ImGui.PopStyleVar(ctx, ui_vars)
end

function M.text_h()
  local _, h = ImGui.CalcTextSize(ctx, "X")
  return h
end

function M.live(idx)
  if M.GET_COLOR then return ImGui.GetColor(ctx, idx) end
  return ImGui.GetStyleColor(ctx, idx)
end

-- Heading: upper case, a little larger, slightly faded
function M.section(label)
  ImGui.PushStyleColor(ctx, ImGui.Col_Text, M.with_alpha(ImGui.GetStyleColor(ctx, ImGui.Col_Text), 0.75))
  ImGui.PushFont(ctx, M.font, ImGui.GetFontSize(ctx) * 1.07)
  ImGui.Text(ctx, label:upper())
  ImGui.PopFont(ctx)
  ImGui.PopStyleColor(ctx)
  ImGui.Spacing(ctx)
end

-- Tick inside a box: bright when ticked, a faint dark one when not (so it reads as a box)
-- A tick: one continuous line through three points, so the bottom point is cleanly joined.
-- Points are fractions of the box size (ax, ay, bx, by, cx, cy).
local TICK_BOX  = { 0.24, 0.54, 0.42, 0.76, 0.76, 0.24 }
local TICK_MARK = { 0.18, 0.55, 0.42, 0.78, 0.84, 0.24 }
function M.tick(dl, x, y, size, col, thickness, pts)
  pts = pts or TICK_BOX
  local ax, ay = x + size * pts[1], y + size * pts[2]
  local bx, by = x + size * pts[3], y + size * pts[4]
  local cx, cy = x + size * pts[5], y + size * pts[6]
  if M.POLY then
    ImGui.DrawList_AddPolyline(dl, reaper.new_array({ ax, ay, bx, by, cx, cy }), col, ImGui.DrawFlags_None, thickness)
  else
    ImGui.DrawList_AddLine(dl, ax, ay, bx, by, col, thickness)
    ImGui.DrawList_AddLine(dl, bx, by, cx, cy, col, thickness)
    ImGui.DrawList_AddCircleFilled(dl, bx, by, thickness * 0.5, col)
  end
end

local function draw_tick(dl, x, y, size, col)
  M.tick(dl, x, y, size, col, math.max(1, size * 0.15), TICK_BOX)
end

-- Tick box the height of a line of text (as in Lolol Track Tags), vertically centred on the
-- row; the label (optional) is clickable too. centred = true inside a narrow table cell.
-- Returns changed, value.
function M.checkbox(id, value, label, centred)
  local fh  = ImGui.GetFrameHeight(ctx)
  local box = math.floor(math.max(fh * 0.62, M.text_h()) + 0.5)
  local gap = label and select(1, ImGui.GetStyleVar(ctx, ImGui.StyleVar_ItemInnerSpacing)) or 0
  local lw  = label and (ImGui.CalcTextSize(ctx, label) + gap) or 0
  if centred then
    local avail = ImGui.GetContentRegionAvail(ctx)
    if avail > box then ImGui.SetCursorPosX(ctx, ImGui.GetCursorPosX(ctx) + (avail - box) * 0.5) end
  end
  local x, y = ImGui.GetCursorScreenPos(ctx)
  local clicked = ImGui.InvisibleButton(ctx, id, box + lw, fh)
  local hot = ImGui.IsItemHovered(ctx)
  local dl = ImGui.GetWindowDrawList(ctx)
  local by = y + (fh - box) * 0.5
  local round = ImGui.GetStyleVar(ctx, ImGui.StyleVar_FrameRounding)
  ImGui.DrawList_AddRectFilled(dl, x, by, x + box, by + box,
    M.live(hot and ImGui.Col_FrameBgHovered or ImGui.Col_FrameBg), round)
  if clicked then value = not value end
  draw_tick(dl, x, by, box, value and M.live(ImGui.Col_CheckMark) or 0x0000004D)
  if label then
    ImGui.DrawList_AddText(dl, x + box + gap, y + (fh - M.text_h()) * 0.5, M.live(ImGui.Col_Text), label)
  end
  return clicked, value
end

-- Thin band in the colour of the script, along the top of the window (under the title bar)
function M.top_band()
  local wx, wy = ImGui.GetWindowPos(ctx)
  local ww = ImGui.GetWindowSize(ctx)
  local title_h = ImGui.GetFrameHeight(ctx)
  local t = math.max(3, math.floor(ImGui.GetFontSize(ctx) * 0.25 + 0.5))
  ImGui.DrawList_AddRectFilled(ImGui.GetWindowDrawList(ctx), wx, wy + title_h, wx + ww, wy + title_h + t, rgba(M.ACCENT))
end

-- One control cut into segments, rounded only at both ends. The selected segment is
-- clearly lighter, with white text and a turquoise edge; the others are dimmed.
-- No underline. Returns the value clicked, or nil.
function M.segmented(id, items, current)
  local pad = math.floor(ImGui.GetFontSize(ctx) * M.PAD_X + 0.5)
  local round = ImGui.GetStyleVar(ctx, ImGui.StyleVar_FrameRounding)
  local dl = ImGui.GetWindowDrawList(ctx)
  local fh = ImGui.GetFrameHeight(ctx)
  local picked
  for i, it in ipairs(items) do
    if i > 1 then ImGui.SameLine(ctx, 0, M.SEG_GAP) end
    local w = ImGui.CalcTextSize(ctx, it.label) + 2 * pad
    local x, y = ImGui.GetCursorScreenPos(ctx)
    if ImGui.InvisibleButton(ctx, id .. i, w, fh) then picked = it.value end
    local on = it.value == current
    local hot = ImGui.IsItemHovered(ctx)
    local idx = ImGui.Col_Button
    if on or ImGui.IsItemActive(ctx) then idx = ImGui.Col_ButtonActive
    elseif hot then idx = ImGui.Col_ButtonHovered end
    local flags = ImGui.DrawFlags_RoundCornersNone
    if #items == 1 then flags = ImGui.DrawFlags_RoundCornersAll
    elseif i == 1 then flags = ImGui.DrawFlags_RoundCornersLeft
    elseif i == #items then flags = ImGui.DrawFlags_RoundCornersRight end
    ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + fh, M.live(idx), round, flags)
    if on then
      -- lighter and tinted with the accent colour, with an accent edge
      ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + fh, rgba(M.ACCENT, M.ACCENT_FILL), round, flags)
      ImGui.DrawList_AddRect(dl, x + 0.5, y + 0.5, x + w - 0.5, y + fh - 0.5, rgba(M.ACCENT, 0xE0), round, flags, 1)
    end
    local tw, th = ImGui.CalcTextSize(ctx, it.label)
    local tcol = on and 0xFFFFFFFF or M.with_alpha(M.live(ImGui.Col_Text), hot and 0.80 or 0.55)
    ImGui.DrawList_AddText(dl, x + (w - tw) * 0.5, y + (fh - th) * 0.5, tcol, it.label)
    if it.tip and hot then ImGui.SetTooltip(ctx, it.tip) end
  end
  return picked
end

-- Square button, so a row of them lines up. glyph_scale (optional): a bigger glyph in the
-- same button (the "+" of Lolol Track Tags), drawn centred by hand.
function M.icon_button(label, glyph_scale)
  local s = ImGui.GetFrameHeight(ctx)
  if not glyph_scale then return ImGui.Button(ctx, label, s, s) end
  local text = label:match("^(.-)##") or label
  local clicked = ImGui.Button(ctx, "##" .. label, s, s)
  local x0, y0 = ImGui.GetItemRectMin(ctx)
  ImGui.PushFont(ctx, M.font, ImGui.GetFontSize(ctx) * glyph_scale)
  local tw, th = ImGui.CalcTextSize(ctx, text)
  ImGui.DrawList_AddText(ImGui.GetWindowDrawList(ctx), x0 + (s - tw) * 0.5, y0 + (s - th) * 0.5 - th * 0.04,
                         M.live(ImGui.Col_Text), text)
  ImGui.PopFont(ctx)
  return clicked
end

-- Button "+ Label": a bigger "+" (as in icon_button with glyph_scale), white, then the label
function M.plus_button(id, label, w, glyph_scale)
  local clicked = ImGui.Button(ctx, "##" .. id, w, 0)
  local x0, y0 = ImGui.GetItemRectMin(ctx)
  local x1, y1 = ImGui.GetItemRectMax(ctx)
  local dl = ImGui.GetWindowDrawList(ctx)
  ImGui.PushFont(ctx, M.font, ImGui.GetFontSize(ctx) * (glyph_scale or 1.5))
  local pw, ph = ImGui.CalcTextSize(ctx, "+")
  ImGui.PopFont(ctx)
  local lw, lh = ImGui.CalcTextSize(ctx, label)
  local gap = ImGui.GetFontSize(ctx) * 0.3
  local sx = x0 + ((x1 - x0) - (pw + gap + lw)) * 0.5
  ImGui.PushFont(ctx, M.font, ImGui.GetFontSize(ctx) * (glyph_scale or 1.5))
  ImGui.DrawList_AddText(dl, sx, y0 + ((y1 - y0) - ph) * 0.5 - ph * 0.04, 0xFFFFFFFF, "+")
  ImGui.PopFont(ctx)
  ImGui.DrawList_AddText(dl, sx + pw + gap, y0 + ((y1 - y0) - lh) * 0.5, M.live(ImGui.Col_Text), label)
  return clicked
end

-- Lower table rows: less vertical padding inside the controls of a table
function M.push_table_rows(FS)
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_FramePadding, math.floor(FS * M.PAD_X + 0.5), math.floor(FS * M.TABLE_PAD_Y + 0.5))
  -- action names centred in the height of the row, like the comment fields
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_SelectableTextAlign, 0, 0.5)
end
function M.pop_table_rows() ImGui.PopStyleVar(ctx, 2) end

function M.table_flags()
  return ImGui.TableFlags_BordersOuter | ImGui.TableFlags_RowBg | ImGui.TableFlags_ScrollY
       | ImGui.TableFlags_SizingStretchProp | ImGui.TableFlags_Resizable
end

function M.tooltip(text)
  if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, text) end
end

-- A green tick (true) or an orange "!" (false), the size of a line of text.
-- framed = true when the text of the line is aligned on buttons (AlignTextToFramePadding):
-- the mark is then lowered by the same amount, so it sits on the text, not above it.
function M.status_mark(ok, framed)
  local h = M.text_h()
  local x, y = ImGui.GetCursorScreenPos(ctx)
  if framed then
    local _, pady = ImGui.GetStyleVar(ctx, ImGui.StyleVar_FramePadding)
    y = y + pady
  end
  ImGui.Dummy(ctx, h, framed and ImGui.GetFrameHeight(ctx) or h)
  local dl = ImGui.GetWindowDrawList(ctx)
  if ok then
    local t = math.max(1.5, h * 0.12)
    M.tick(dl, x, y, h, rgba(M.COL_OK), t, TICK_MARK)
  else
    local tw = ImGui.CalcTextSize(ctx, "!")
    ImGui.DrawList_AddText(dl, x + (h - tw) * 0.5, y, rgba(M.COL_WARN), "!")
  end
  ImGui.SameLine(ctx, 0, h * 0.25)
end

-- Row grip, as in Lolol Track Tags: six dots (drag = move), then the row number.
-- Returns clicked (left button).
function M.grip(id, n, numw)
  local fh = ImGui.GetFrameHeight(ctx)
  local x, y = ImGui.GetCursorScreenPos(ctx)
  ImGui.PushStyleColor(ctx, ImGui.Col_Header, 0)
  ImGui.PushStyleColor(ctx, ImGui.Col_HeaderHovered, 0)
  ImGui.PushStyleColor(ctx, ImGui.Col_HeaderActive, 0)
  local clicked = ImGui.Selectable(ctx, id, false, ImGui.SelectableFlags_None, 0, fh)
  ImGui.PopStyleColor(ctx, 3)
  local hot = ImGui.IsItemHovered(ctx)
  local dl = ImGui.GetWindowDrawList(ctx)
  local fg = ImGui.GetStyleColor(ctx, ImGui.Col_Text)
  local gcol = (fg & ~0xFF) | (hot and 0xFF or 0xB0)
  local d = math.max(2, math.floor(fh * 0.11 + 0.5))
  local gx, gy = math.floor(x + 2), math.floor(y + fh * 0.5 - d * 2.5 + 0.5)
  for i = 0, 2 do
    for j = 0, 1 do
      ImGui.DrawList_AddRectFilled(dl, gx + j * d * 2, gy + i * d * 2, gx + j * d * 2 + d, gy + i * d * 2 + d, gcol)
    end
  end
  local th = ImGui.GetTextLineHeight(ctx)
  local nx = gx + d * 3 + 5
  local s = tostring(n)
  local sw = ImGui.CalcTextSize(ctx, s)
  ImGui.DrawList_AddText(dl, nx + (numw or sw) - sw, y + (fh - th) * 0.5, fg, s)
  return clicked
end

-- Selected row: a white frame around the whole row, as in Lolol Track Tags.
-- top = screen y of the row (taken before its first cell)
function M.row_frame(top, clip_top)
  local _, cpy = ImGui.GetStyleVar(ctx, ImGui.StyleVar_CellPadding)
  local y1 = top - cpy
  local y2 = top + ImGui.GetFrameHeight(ctx) + cpy
  local wx, wy = ImGui.GetWindowPos(ctx)
  local ww, wh = ImGui.GetWindowSize(ctx)
  if ImGui.GetScrollMaxY(ctx) > 0 then ww = ww - ImGui.GetStyleVar(ctx, ImGui.StyleVar_ScrollbarSize) end
  local dl = ImGui.GetWindowDrawList(ctx)
  ImGui.DrawList_PushClipRect(dl, wx, math.max(clip_top or wy, wy), wx + ww, wy + wh, false)
  ImGui.DrawList_AddRect(dl, wx + 1, y1 + 1, wx + ww - 1, y2 - 1, 0xFFFFFFFF, 0, 0, 2)
  ImGui.DrawList_PopClipRect(dl)
end

return M
