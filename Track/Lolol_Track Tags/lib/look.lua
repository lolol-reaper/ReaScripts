-- @noindex
--[[ Lolol look -- colours, logo and title bar shared with the other Lolol scripts (ReaImGui 0.10)
  Written by Laurent Lamy (lolol). The colours come from lib/themes.lua.

  look.init(ImGui)   once
  look.set(t)        a theme of lib/themes.lua; look.C holds its colours (0xRRGGBBAA)
  look.use(ctx)      at the start of each frame, before the other functions
]]

local M = { C = {}, SEG_GAP = 3 }
local C = M.C
local ImGui, ctx

-- ReaImGui raises an error when a name it does not know is read: look optional ones up safely
local function has(name)
  local ok, v = pcall(function() return ImGui[name] end)
  if ok then return v end
  return nil
end

local function rgba(rgb, a) return ((rgb & 0xFFFFFF) << 8) | (a or 0xFF) end

function M.init(imgui)
  ImGui = imgui
  M.GET_COLOR = has("GetColor")
end
function M.use(context) ctx = context end

----------------------------------------------------------------------------- colours
local function luminance(c)
  local function v(x)
    x = x / 255
    return x <= 0.03928 and x / 12.92 or ((x + 0.055) / 1.055) ^ 2.4
  end
  return 0.2126 * v(c >> 16 & 255) + 0.7152 * v(c >> 8 & 255) + 0.0722 * v(c & 255)
end

local function contrast(a, b)
  local x, y = luminance(a), luminance(b)
  if x < y then x, y = y, x end
  return (x + 0.05) / (y + 0.05)
end

-- First colour of the list that can be read on all the backgrounds, or else the best one
local function readable(backs, list)
  local best, best_c = list[1], 0
  for _, c in ipairs(list) do
    local k = math.huge
    for _, b in ipairs(backs) do k = math.min(k, contrast(c, b)) end
    if k >= 4.5 then return c end
    if k > best_c then best, best_c = c, k end
  end
  return best
end

function M.set(t)
  for k, v in pairs(t) do
    if type(v) == "number" then C[k] = rgba(v) end
  end
  -- not in the themes: readable green and red, and the field of a pattern with an error
  M.accent, M.dim = t.accent, t.dim
  M.ok   = readable({ t.bg, t.row }, { 0x5FB36A, 0x7CE38A, 0x1E6B2E, 0x0B3D16, 0x052A0D })
  M.err  = readable({ t.bg, t.row }, { 0xE0645C, 0xFF8A80, 0xA02018, 0x6E0F0A, 0x4A0600 })
  M.warn = t.warn
  M.err_field = luminance(t.text) > 0.3 and 0x5A2320 or 0xE0A8A2
end

----------------------------------------------------------------------------- palette
-- Returns how many colours were pushed
function M.push()
  local cols = {
    { "Col_WindowBg", C.bg }, { "Col_ChildBg", C.bg }, { "Col_PopupBg", C.bar },
    { "Col_TitleBg", C.bar }, { "Col_TitleBgActive", C.bar }, { "Col_TitleBgCollapsed", C.bar },
    { "Col_Text", C.text }, { "Col_TextDisabled", C.dim }, { "Col_InputTextCursor", C.text },
    { "Col_FrameBg", C.btn }, { "Col_FrameBgHovered", C.btn_hi }, { "Col_FrameBgActive", C.btn_hi },
    { "Col_Button", C.btn }, { "Col_ButtonHovered", C.btn_hi }, { "Col_ButtonActive", C.accent_hi },
    { "Col_Header", C.accent_bg }, { "Col_HeaderHovered", C.accent_hi }, { "Col_HeaderActive", C.accent_hi },
    { "Col_Tab", C.bar }, { "Col_TabHovered", C.accent_hi }, { "Col_TabSelected", C.accent_bg },
    { "Col_TabDimmed", C.bar }, { "Col_TabDimmedSelected", C.accent_bg }, { "Col_TabSelectedOverline", C.accent },
    { "Col_TableHeaderBg", C.bar }, { "Col_TableRowBg", 0 }, { "Col_TableRowBgAlt", C.row },
    { "Col_TableBorderLight", C.line }, { "Col_TableBorderStrong", C.border },
    { "Col_Border", C.border }, { "Col_Separator", C.border },
    { "Col_SeparatorHovered", C.accent }, { "Col_SeparatorActive", C.accent },
    { "Col_ScrollbarBg", C.field }, { "Col_ScrollbarGrab", C.btn_hi },
    { "Col_ScrollbarGrabHovered", C.accent_hi }, { "Col_ScrollbarGrabActive", C.accent },
    { "Col_CheckMark", C.accent }, { "Col_SliderGrab", C.accent }, { "Col_SliderGrabActive", C.accent },
    { "Col_TextSelectedBg", (C.accent & ~0xFF) | 0x70 }, { "Col_NavCursor", C.accent }, { "Col_DragDropTarget", C.accent },
    { "Col_ResizeGrip", C.btn }, { "Col_ResizeGripHovered", C.accent }, { "Col_ResizeGripActive", C.accent },
    { "Col_ModalWindowDimBg", 0x00000080 },
  }
  local n = 0
  for _, c in ipairs(cols) do
    local idx = has(c[1])
    if idx then ImGui.PushStyleColor(ctx, idx, c[2]) n = n + 1 end
  end
  return n
end

----------------------------------------------------------------------------- lolol title bar
-- The active window keeps the colours of the theme. The title bar of the others is grey and a
-- little lighter, with a grey text, a grey logo and grey buttons.
local function blend(a, b, t)
  local out = 0
  for shift = 24, 8, -8 do
    local x, y = a >> shift & 0xFF, b >> shift & 0xFF
    out = out | math.floor(x + (y - x) * t + 0.5) << shift
  end
  return out | 0xFF
end

function M.title_colors(active)
  if active then return { bar = C.btn, text = C.title_text, icon = C.icon, border = C.border } end
  local b = C.btn
  local grey = math.floor((b >> 24 & 0xFF) * 0.3 + (b >> 16 & 0xFF) * 0.59 + (b >> 8 & 0xFF) * 0.11 + 0.5)
  local bar = blend(grey << 24 | grey << 16 | grey << 8, 0xFFFFFFFF, 0.1)
  return { bar = bar, text = blend(C.title_text, bar, 0.5), icon = blend(C.icon, bar, 0.5), border = blend(C.border, bar, 0.3) }
end

-- Framed lolol signature. Returns the top of its letters.
-- One size for every script: 43 x 23 pixels with a text of 13. It only follows the text size.
function M.signature_size(FS) return FS / 14, math.floor(FS * 1.77 + 0.5) end
function M.signature(dl, fx, fy, fh, s, off)   -- off: colour that fades it, in an inactive window
  local fw = 46 * s
  ImGui.DrawList_AddRectFilled(dl, fx, fy, fx + fw, fy + fh, C.logo_bg, 4)
  ImGui.DrawList_AddRect(dl, fx, fy, fx + fw, fy + fh, C.accent, 4, 0, math.max(1, 1.5 * s))
  local lx, ly = fx + (fw - 32.6 * s) / 2, math.floor(fy + fh / 2 - 7 * s)
  for i = 0, 2 do ImGui.DrawList_AddRectFilled(dl, lx + 15 * i * s, ly, lx + (15 * i + 2) * s, ly + 14 * s, C.letters, s) end
  for i = 0, 1 do ImGui.DrawList_AddCircle(dl, lx + (8.8 + 15 * i) * s, ly + 9.4 * s, 4.1 * s, C.logo, 0, 2.3 * s) end
  if off then ImGui.DrawList_AddRectFilled(dl, fx - 1, fy - 1, fx + fw + 1, fy + fh + 1, off & ~0xFF | 0x98) end
  return ly
end

-- The signature at the start of a line (docked window, or system frame)
function M.logo(FS, active)
  local x, y = ImGui.GetCursorScreenPos(ctx)
  local z, lh = M.signature_size(FS)
  local h = ImGui.GetFrameHeight(ctx)
  M.signature(ImGui.GetWindowDrawList(ctx), x, math.floor(y + (h - lh) / 2), lh, z, active == false and C.bg or nil)
  ImGui.Dummy(ctx, 46 * z, h)
  ImGui.SameLine(ctx, 0, 10)
end

-- The bar itself is the one of ImGui, so that moving and closing the window work as usual. Its
-- text is transparent and the signature, the name and the two buttons are drawn over it.
-- A thin bar, with at least 2 pixels above and below the signature.
function M.title_pad(FS)
  local _, lh = M.signature_size(FS)
  return math.max(math.floor(FS * 0.35 + 0.5), math.ceil((lh + 4 - ImGui.GetTextLineHeight(ctx)) / 2))
end

-- active: true or false. Without it, the window is active when it has the keyboard.
function M.push_title(FS, active)
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_FramePadding, 8, M.title_pad(FS))
  ImGui.PushStyleColor(ctx, ImGui.Col_TitleBg, M.title_colors(active).bar)
  ImGui.PushStyleColor(ctx, ImGui.Col_TitleBgActive, M.title_colors(active ~= false).bar)
  ImGui.PushStyleColor(ctx, ImGui.Col_Text, 0)
end

function M.pop_title()
  ImGui.PopStyleColor(ctx, 3)
  ImGui.PopStyleVar(ctx)
end

-- Returns two values: true when the menu button is clicked, true when the X is clicked.
-- The button of ImGui under the X is small: the whole area that lights the X up also closes.
local x_pressed, last_width = {}, {}
function M.title_bar(name, FS, active)
  if active == nil then active = ImGui.IsWindowFocused(ctx, ImGui.FocusedFlags_ChildWindows) end
  local colors = M.title_colors(active)
  local x, y = ImGui.GetWindowPos(ctx)
  local w = ImGui.GetWindowSize(ctx)
  local dl, font_h = ImGui.GetWindowDrawList(ctx), ImGui.GetTextLineHeight(ctx)
  local h = font_h + M.title_pad(FS) * 2
  local cy = y + h / 2
  local s, lh = M.signature_size(FS)
  local keep_x, keep_y = ImGui.GetCursorScreenPos(ctx)
  ImGui.PushClipRect(ctx, x, y, x + w, y + h, false)
  local fx, fw = x + 7, 46 * s
  local ly = M.signature(dl, fx, math.floor(y + (h - lh) / 2), lh, s, not active and colors.bar or nil)
  -- the letters of the name stand on the same line as those of the logo
  ImGui.DrawList_AddText(dl, math.floor(fx + fw + 9 * s), math.floor(ly + 14 * s - font_h * 0.8), colors.text, name)
  local c = font_h * 0.32
  local bx = x + w - 8 - font_h / 2
  local mx, my = ImGui.GetMousePos(ctx)
  -- as high as the bar; the 4 pixels along the edges are kept to resize the window
  local half, edge = font_h * 0.95, 4
  local x1, x2, y1, y2 = bx - half, x + w - edge, y + edge, y + h
  ImGui.SetCursorScreenPos(ctx, x1, y1)
  ImGui.InvisibleButton(ctx, "##close", x2 - x1, y2 - y1) -- a click there does not move the window
  local over_x = mx >= x1 and mx < x2 and my >= y1 and my < y2
    and ImGui.IsWindowHovered(ctx, ImGui.HoveredFlags_AllowWhenBlockedByActiveItem)
  -- a double click on the edge resizes the window under the mouse: not a click on the X
  if ImGui.IsMouseClicked(ctx, 0) then x_pressed[name] = over_x and last_width[name] == w end
  last_width[name] = w
  local closed = false
  if ImGui.IsMouseReleased(ctx, 0) then closed, x_pressed[name] = x_pressed[name] and over_x or false, nil end
  local col = over_x and C.bright or colors.icon
  ImGui.DrawList_AddLine(dl, bx - c, cy - c, bx + c, cy + c, col, 1.5)
  ImGui.DrawList_AddLine(dl, bx - c, cy + c, bx + c, cy - c, col, 1.5)
  bx = bx - font_h * 1.9
  ImGui.SetCursorScreenPos(ctx, bx - half, y1)
  local clicked = ImGui.InvisibleButton(ctx, "##menu", half * 2, y2 - y1)
  col = ImGui.IsItemHovered(ctx) and C.bright or colors.icon
  for i = -1, 1 do ImGui.DrawList_AddLine(dl, bx - c * 1.2, cy + i * c * 0.85, bx + c * 1.2, cy + i * c * 0.85, col, 1.5) end
  ImGui.PopClipRect(ctx)
  ImGui.SetCursorScreenPos(ctx, keep_x, keep_y)
  return clicked, closed
end

-- Menu button (three lines) at the right end of the current line, when there is no lolol title
-- bar to show it. The cursor stays where it was. Returns true when clicked.
function M.menu_button()
  local kx, ky = ImGui.GetCursorScreenPos(ctx)
  local h = ImGui.GetFrameHeight(ctx)
  local x = kx + ImGui.GetContentRegionAvail(ctx) - h
  ImGui.SetCursorScreenPos(ctx, x, ky)
  local clicked = ImGui.InvisibleButton(ctx, "##menu", h, h)
  local col, c = ImGui.IsItemHovered(ctx) and C.bright or C.icon, h * 0.2
  local dl, mx, my = ImGui.GetWindowDrawList(ctx), x + h / 2, ky + h / 2
  for i = -1, 1 do ImGui.DrawList_AddLine(dl, mx - c * 1.2, my + i * c * 0.85, mx + c * 1.2, my + i * c * 0.85, col, 1.5) end
  ImGui.SetCursorScreenPos(ctx, kx, ky)
  return clicked
end

----------------------------------------------------------------------------- tabs
-- Current style colour, with the transparency of a disabled item
function M.live(idx)
  if M.GET_COLOR then return ImGui.GetColor(ctx, idx) end
  return ImGui.GetStyleColor(ctx, idx)
end

-- One control cut into segments, rounded only at both ends. The selected segment has the
-- accent colour. Returns the value clicked, or nil.
function M.segmented(id, items, current)
  local pad = math.floor(ImGui.GetFontSize(ctx) * 0.55 + 0.5)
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
    local hot = ImGui.IsItemHovered(ctx) and not M.quiet
    local idx = ImGui.Col_Button
    if on then idx = ImGui.Col_Header
    elseif ImGui.IsItemActive(ctx) then idx = ImGui.Col_ButtonActive
    elseif hot then idx = ImGui.Col_ButtonHovered end
    local flags = ImGui.DrawFlags_RoundCornersNone
    if #items == 1 then flags = ImGui.DrawFlags_RoundCornersAll
    elseif i == 1 then flags = ImGui.DrawFlags_RoundCornersLeft
    elseif i == #items then flags = ImGui.DrawFlags_RoundCornersRight end
    ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + fh, M.live(idx), round, flags)
    ImGui.DrawList_AddRect(dl, x + 0.5, y + 0.5, x + w - 0.5, y + fh - 0.5, on and C.accent or C.border, round, flags, 1)
    local tw, th = ImGui.CalcTextSize(ctx, it.label)
    local tcol = on and C.bright or C.text
    ImGui.DrawList_AddText(dl, x + (w - tw) * 0.5, y + (fh - th) * 0.5, tcol, it.label)
    if it.tip and hot then ImGui.SetTooltip(ctx, it.tip) end
  end
  return picked
end

return M
