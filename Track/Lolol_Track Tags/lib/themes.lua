-- @noindex
-- Color themes. To add one, copy a block and change its id and name.
-- Colors are 0xRRGGBB. Missing ones are taken from `common`.
local common = {
  bright = 0xFFFFFF, icon = 0xA8A8A8, letters = 0xF0F0F0, title_text = 0xF0F0F0,
  on = 0x2E7D46, off = 0x8A2E2E, state_text = 0xFFFFFF, free = 0x2A4A33,
  warn = 0xF0B060, star = 0xF2C14E,
}

local list = {
  { id = "magenta", name = "Magenta", accent = 0xF36FB2, accent_bg = 0x7B2D5A, accent_hi = 0x943970,
    off = 0x8A3A1E,
    bg = 0x23171E, bar = 0x36222E, btn = 0x472D3C, btn_hi = 0x5C3D50, field = 0x160E13, row = 0x2C1E26,
    border = 0x664559, line = 0x432E3A, text = 0xECDEE6, dim = 0xB89CAB },
  { id = "violet", name = "Violet", accent = 0xAE93FD, accent_bg = 0x4E3C8C, accent_hi = 0x5F4EA6,
    bg = 0x1D192C, bar = 0x2B2541, btn = 0x393155, btn_hi = 0x4B4171, field = 0x110E1C, row = 0x242037,
    border = 0x544A78, line = 0x362E4F, text = 0xE2DEEF, dim = 0xA69EC1 },
  { id = "night", name = "Night blue", accent = 0x6FA8FF, accent_bg = 0x1F4A8A, accent_hi = 0x295CA8,
    bg = 0x101A28, bar = 0x1A2A40, btn = 0x243750, btn_hi = 0x304867, field = 0x0A111B, row = 0x152131,
    border = 0x37506F, line = 0x223550, text = 0xD6E2EE, dim = 0x8FA5BC },
  { id = "turquoise", name = "Turquoise", accent = 0x3CC8EC, accent_bg = 0x0E5876, accent_hi = 0x146E92,
    bg = 0x0E1F29, bar = 0x163240, btn = 0x1F4354, btn_hi = 0x2A576C, field = 0x08141B, row = 0x132833,
    border = 0x336176, line = 0x1D3D4C, text = 0xD6E8F0, dim = 0x8FB2C1 },
  { id = "green", name = "Green", accent = 0xA5D84A, accent_bg = 0x3B5E1C, accent_hi = 0x4A7424,
    on = 0x1F8A6A,
    bg = 0x171E17, bar = 0x243024, btn = 0x303E30, btn_hi = 0x3F513F, field = 0x0E130E, row = 0x1D261D,
    border = 0x485B48, line = 0x2D3B2D, text = 0xDEE6D8, dim = 0x9BAA94 },
  { id = "orange", name = "Orange", accent = 0xFF8C3C, accent_bg = 0x96440F, accent_hi = 0xAF551A,
    bg = 0x211D1B, bar = 0x322B27, btn = 0x433934, btn_hi = 0x584A43, field = 0x141110, row = 0x292422,
    border = 0x63544B, line = 0x3E3530, text = 0xEBE4DF, dim = 0xB4A79E },
  { id = "yellow", name = "Yellow", accent = 0xFFE63D, accent_bg = 0x766C00, accent_hi = 0x8D8200,
    bg = 0x1D1F18, bar = 0x2D3024, btn = 0x3E4231, btn_hi = 0x535840, field = 0x11120E, row = 0x25281E,
    border = 0x5A5F45, line = 0x393D2D, text = 0xF0F2E0, dim = 0xB1B59B },
  { id = "burgundy", name = "Burgundy", accent = 0xFF7F7F, accent_bg = 0x7E2530, accent_hi = 0x973340,
    off = 0xA03C14,
    bg = 0x24161A, bar = 0x382126, btn = 0x4A2C32, btn_hi = 0x5F3B42, field = 0x160D0F, row = 0x2C1C20,
    border = 0x694349, line = 0x452C31, text = 0xECDEE0, dim = 0xB89EA2 },
  { id = "slate", name = "Slate", accent = 0x9DC0E0, accent_bg = 0x3F5870, accent_hi = 0x4E6A85,
    bg = 0x1F252B, bar = 0x2D353D, btn = 0x3B4650, btn_hi = 0x4C5965, field = 0x14181C, row = 0x262D34,
    border = 0x566472, line = 0x38424C, text = 0xE0E6EB, dim = 0x9FADB9 },
  { id = "dark", name = "Dark gray", accent = 0xD3D7DD, accent_bg = 0x686D75, accent_hi = 0x7A8089,
    bg = 0x2B2D30, bar = 0x3B3E42, btn = 0x4B4F54, btn_hi = 0x5E6369, field = 0x1E2022, row = 0x323539,
    border = 0x666B72, line = 0x45494E, text = 0xEDEEF0, dim = 0xB1B6BD },
  { id = "light", name = "Light gray", accent = 0x1C0D5E, accent_bg = 0x8478CC, accent_hi = 0x766ABF,
    logo = 0xFFC04D, logo_bg = 0x4A33A8, bright = 0x000000, icon = 0x17191C, title_text = 0x000000, warn = 0x421800, off = 0xA83232, free = 0xA9D6B5, star = 0x5E3A00,
    bg = 0x8F949A, bar = 0x7C8188, btn = 0x737980, btn_hi = 0x656B72, field = 0xA3A7AC, row = 0x858A91,
    border = 0x4C5259, line = 0x6C7279, text = 0x000000, dim = 0x1A1C1F },
  { id = "black", name = "Black", accent = 0x5AC8FF, accent_bg = 0x1D4F70, accent_hi = 0x28658D,
    bg = 0x000000, bar = 0x121212, btn = 0x242424, btn_hi = 0x3A3A3A, field = 0x0A0A0A, row = 0x0E0E0E,
    border = 0x3D3D3D, line = 0x222222, text = 0xFFFFFF, dim = 0xB0B0B0 },
  { id = "reaper", name = "REAPER", make = true },
  { id = "tracktags", name = "Copper", accent = 0xE0934A, accent_bg = 0x78624C, accent_hi = 0x8C7359,
    bg = 0x121212, bar = 0x2E2E2E, btn = 0x333333, btn_hi = 0x464646, field = 0x1C1C1C, row = 0x1E1E1E,
    border = 0x4A4A4A, line = 0x2A2A2A, text = 0xF0F0F0, dim = 0xA8A8A8 },
}

---------------------------------------------------------------- "REAPER": made from the colors of the current REAPER theme
local function split(c) return c >> 16 & 255, c >> 8 & 255, c & 255 end

-- a mixed with b: 0 gives a, 1 gives b
local function mix(a, b, k)
  local r1, g1, b1 = split(a)
  local r2, g2, b2 = split(b)
  local function m(x, y) return math.floor(x + (y - x) * k + 0.5) end
  return m(r1, r2) << 16 | m(g1, g2) << 8 | m(b1, b2)
end

local function luminance(c)
  local function v(x)
    x = x / 255
    return x <= 0.03928 and x / 12.92 or ((x + 0.055) / 1.055) ^ 2.4
  end
  local r, g, b = split(c)
  return 0.2126 * v(r) + 0.7152 * v(g) + 0.0722 * v(b)
end

local function contrast(a, b)
  local x, y = luminance(a), luminance(b)
  if x < y then x, y = y, x end
  return (x + 0.05) / (y + 0.05)
end

-- First color that can be read on bg, or else the best one
local function readable(bg, min, ...)
  local best, best_c = nil, 0
  for _, c in ipairs { ... } do
    local k = contrast(c, bg)
    if k >= min then return c end
    if k > best_c then best, best_c = c, k end
  end
  return best
end

local function theme_color(key, default)
  local c = reaper.GetThemeColor and reaper.GetThemeColor(key, 0) or -1
  if c < 0 then return default end
  local r, g, b = reaper.ColorFromNative(c & 0xFFFFFF)
  return r << 16 | g << 8 | b
end

local function from_reaper(t)
  local bg = theme_color("col_main_bg2", 0x3A312A)
  local dark = luminance(bg) < 0.18
  local far = dark and 0xFFFFFF or 0x000000
  local text = readable(bg, 7, theme_color("col_main_text2", 0xEFE8E0), far)
  local orange = readable(bg, 4, 0xF09A45, 0xFFC48A, 0x8A3F00, 0x5A2600, far)
  t.bg, t.text = bg, text
  t.bar, t.row = mix(bg, far, 0.09), mix(bg, far, 0.045)
  t.btn, t.btn_hi = mix(bg, far, 0.17), mix(bg, far, 0.27)
  t.line, t.border = mix(bg, far, 0.13), mix(bg, far, 0.32)
  t.field = mix(bg, dark and 0x000000 or 0xFFFFFF, 0.35)
  t.dim = readable(bg, 4.5, mix(text, bg, 0.3), text)
  t.bright, t.icon, t.title_text = far, mix(text, bg, 0.2), text
  t.accent, t.warn = orange, orange
  t.accent_bg = readable(text, 4.5, mix(bg, 0xD9771E, 0.5), mix(bg, 0xD9771E, 0.35), mix(bg, 0xD9771E, 0.2), t.btn)
  t.accent_hi = mix(t.accent_bg, far, 0.12)
  t.letters = text
  if not dark then t.free, t.star = 0xA9D6B5, 0x6B4300 end
end

local by_id = {}
for _, t in ipairs(list) do
  if t.make then from_reaper(t) end
  for k, v in pairs(common) do if t[k] == nil then t[k] = v end end
  t.logo, t.logo_bg = t.logo or t.accent, t.logo_bg or t.accent_bg
  by_id[t.id] = t
end

return {
  list = list,
  get = function(id) return by_id[id] or list[1] end,
}
