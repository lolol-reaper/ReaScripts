-- theme.lua : colours and style of the window.
-- Change the values in Theme.C to restyle the whole script.
-- Colours are 0xRRGGBBAA.

local Theme = {}

Theme.C = {
  bg          = 0x1B1D22FF,
  panel       = 0x23262DFF,
  frame       = 0x2C3038FF,
  frame_hover = 0x363B45FF,
  border      = 0x3A3F4AFF,
  text        = 0xE4E6EBFF,
  text_dim    = 0x8A909CFF,
  accent      = 0x5B8DEFFF,
  accent_soft = 0x5B8DEF55,
  accent_hov  = 0x5B8DEF33,
  header      = 0x2A2E36FF,
  row_alt     = 0xFFFFFF06,
  missing     = 0xFF9A3CFF,   -- orange : file not found
  danger      = 0xD9534FFF,
}

local function rgba_mul_alpha(col, a)
  local alpha = math.floor((col & 0xFF) * a + 0.5)
  return (col & 0xFFFFFF00) | alpha
end
Theme.with_alpha = rgba_mul_alpha

-- Returns the number of colours and vars pushed, for Theme.pop.
function Theme.push(ImGui, ctx)
  local C = Theme.C
  local colors = {
    { ImGui.Col_WindowBg,            C.bg },
    { ImGui.Col_ChildBg,             C.panel },
    { ImGui.Col_PopupBg,             C.panel },
    { ImGui.Col_Border,              C.border },
    { ImGui.Col_Text,                C.text },
    { ImGui.Col_TextDisabled,        C.text_dim },
    { ImGui.Col_FrameBg,             C.frame },
    { ImGui.Col_FrameBgHovered,      C.frame_hover },
    { ImGui.Col_FrameBgActive,       C.frame_hover },
    { ImGui.Col_TitleBg,             C.bg },
    { ImGui.Col_TitleBgActive,       C.panel },
    { ImGui.Col_Button,              C.frame },
    { ImGui.Col_ButtonHovered,       C.frame_hover },
    { ImGui.Col_ButtonActive,        C.accent_soft },
    { ImGui.Col_Header,              C.accent_soft },
    { ImGui.Col_HeaderHovered,       C.accent_hov },
    { ImGui.Col_HeaderActive,        C.accent_soft },
    { ImGui.Col_TableHeaderBg,       C.header },
    { ImGui.Col_TableBorderStrong,   C.border },
    { ImGui.Col_TableBorderLight,    C.border },
    { ImGui.Col_TableRowBgAlt,       C.row_alt },
    { ImGui.Col_CheckMark,           C.accent },
    { ImGui.Col_SliderGrab,          C.accent },
    { ImGui.Col_SliderGrabActive,    C.accent },
    { ImGui.Col_Tab,                 C.frame },
    { ImGui.Col_TabHovered,          C.frame_hover },
    { ImGui.Col_TabActive or ImGui.Col_TabSelected, C.accent_soft },
    { ImGui.Col_Separator,           C.border },
    { ImGui.Col_ResizeGrip,          C.frame },
    { ImGui.Col_ScrollbarBg,         C.bg },
  }
  for _, c in ipairs(colors) do ImGui.PushStyleColor(ctx, c[1], c[2]) end
  local vars = {
    -- sizes from the font size, like Lolol_Startup Actions (13 px font)
    { ImGui.StyleVar_WindowRounding, 3 },
    { ImGui.StyleVar_FrameRounding,  3 },
    { ImGui.StyleVar_PopupRounding,  3 },
    { ImGui.StyleVar_TabRounding,    3 },
    { ImGui.StyleVar_GrabRounding,   3 },
    { ImGui.StyleVar_FramePadding,   7, 4 },
    { ImGui.StyleVar_ItemSpacing,    8, 4 },
    { ImGui.StyleVar_CellPadding,    4, 4 },
    { ImGui.StyleVar_WindowPadding,  8, 8 },
  }
  for _, v in ipairs(vars) do ImGui.PushStyleVar(ctx, v[1], v[2], v[3]) end
  return #colors, #vars
end

function Theme.pop(ImGui, ctx, n_colors, n_vars)
  ImGui.PopStyleVar(ctx, n_vars)
  ImGui.PopStyleColor(ctx, n_colors)
end

-- Small helpers used by the other UI modules ---------------------------------

-- Button drawn with the accent colour (main action).
function Theme.accent_button(ImGui, ctx, label, w)
  ImGui.PushStyleColor(ctx, ImGui.Col_Button, Theme.C.accent_soft)
  ImGui.PushStyleColor(ctx, ImGui.Col_ButtonHovered, Theme.C.accent)
  local r = ImGui.Button(ctx, label, w or 0)
  ImGui.PopStyleColor(ctx, 2)
  return r
end

-- On/off button: accent background when on.
function Theme.toggle_button(ImGui, ctx, label, on)
  local C = Theme.C
  ImGui.PushStyleColor(ctx, ImGui.Col_Button, on and C.accent_soft or C.frame)
  ImGui.PushStyleColor(ctx, ImGui.Col_ButtonHovered, on and C.accent or C.frame_hover)
  local r = ImGui.Button(ctx, label)
  ImGui.PopStyleColor(ctx, 2)
  return r
end

function Theme.tooltip(ImGui, ctx, text)
  if text and ImGui.IsItemHovered(ctx, ImGui.HoveredFlags_DelayShort) then
    ImGui.SetTooltip(ctx, text)
  end
end

return Theme
