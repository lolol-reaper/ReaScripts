-- @noindex
----------------------------------------------------------------------------- ImGui setup
-- ReaImGui raises an error when a name it does not know is read: look optional ones up safely
local function has(name)
  local ok, v = pcall(function() return ImGui[name] end)
  if ok then return v end
  return nil
end

-- ReaImGui's own settings file is not used: window position, window size and column widths
-- are kept by the script itself (see LAYOUT below), so they come back at every opening.
local NO_SAVED = has("ConfigFlags_NoSavedSettings")
local ctx = NO_SAVED and ImGui.CreateContext("Lolol_Startup Actions", NO_SAVED)
                      or ImGui.CreateContext("Lolol_Startup Actions")
pcall(function() ImGui.SetConfigVar(ctx, ImGui.ConfigVar_WindowsResizeFromEdges, 1) end)
local font = ImGui.CreateFont("sans-serif")
ImGui.Attach(ctx, font)

-- Look: lib/theme.lua (Lolol theme, shared by the Lolol scripts)
local theme
do
  local ok, t = pcall(dofile, SCRIPT_DIR .. "/lib/theme.lua")
  if not ok or type(t) ~= "table" then
    reaper.MB("Missing or broken file: lib/theme.lua\n\n" .. tostring(t), "Lolol Startup Actions", 0)
    return
  end
  theme = t
end
theme.init(ImGui, ctx, font)
theme.ACCENT = 0x2BB3A3 -- turquoise: the colour of this script
local UI = setmetatable({}, { __index = theme })
local push_reaper_palette, with_alpha, live_col = theme.push_palette, theme.with_alpha, theme.live
local table_flags, tooltip, status_mark = theme.table_flags, theme.tooltip, theme.status_mark
local draw_grip, draw_row_frame = theme.grip, theme.row_frame

----------------------------------------------------------------------------- layout kept
-- Window position and size (pixels) and column widths (in font-size units, so they follow
-- Ctrl+wheel) are written to REAPER's ExtState as soon as the mouse button is released.
-- Saving at once matters: the window is often closed by running the script again, which
-- stops it before any delayed save could happen.
local LAYOUT = { cols = {}, last_cols = {}, frames = {} }

local function ext_nums(key)
  local t = {}
  for v in reaper.GetExtState(EXT, key):gmatch("[^%s]+") do t[#t + 1] = tonumber(v) end
  return t
end

-- Before ImGui.Begin: puts back the kept position and size, on the first frame only
function LAYOUT.before_begin(FS)
  if LAYOUT.applied then return end
  LAYOUT.applied = true
  local r = ext_nums("window")
  if #r == 4 then
    ImGui.SetNextWindowPos(ctx, r[1], r[2], ImGui.Cond_Always)
    ImGui.SetNextWindowSize(ctx, r[3], r[4], ImGui.Cond_Always)
  else
    ImGui.SetNextWindowSize(ctx, FS * 56, FS * 40, ImGui.Cond_Always)
  end
end

-- After ImGui.Begin: keeps the position and size when they changed
local IS_DOCKED = has("IsWindowDocked")
function LAYOUT.after_begin()
  if ImGui.IsMouseDown(ctx, ImGui.MouseButton_Left) then return end
  if IS_DOCKED and ImGui.IsWindowDocked(ctx) then return end
  local x, y = ImGui.GetWindowPos(ctx)
  local w, h = ImGui.GetWindowSize(ctx)
  local cur = ("%d %d %d %d"):format(math.floor(x + 0.5), math.floor(y + 0.5), math.floor(w + 0.5), math.floor(h + 0.5))
  if cur ~= LAYOUT.last_win then
    LAYOUT.last_win = cur
    reaper.SetExtState(EXT, "window", cur, true)
  end
end

-- TableSetupColumn for every column, with the kept width (fixed column) or the kept
-- width used as weight (stretch column). cols = { { name, flags, default }, ... }
function LAYOUT.setup_columns(tbl, FS, cols)
  if LAYOUT.cols[tbl] == nil then
    local t = ext_nums("cols_" .. tbl)
    LAYOUT.cols[tbl] = (#t == #cols) and t or false
  end
  local kept = LAYOUT.cols[tbl]
  for i, c in ipairs(cols) do
    local v = kept and kept[i]
    if v and v > 0 then
      if c[2] == ImGui.TableColumnFlags_WidthFixed then v = v * FS end
    else
      v = c[3]
    end
    ImGui.TableSetupColumn(ctx, c[1], c[2], v)
  end
end

local function keep_columns(tbl, widths)
  LAYOUT.frames[tbl] = (LAYOUT.frames[tbl] or 0) + 1
  if LAYOUT.frames[tbl] < 3 then return end -- widths are settled after the first frames
  if ImGui.IsMouseDown(ctx, ImGui.MouseButton_Left) then return end
  for _, w in ipairs(widths) do if w <= 0.5 then return end end
  local parts = {}
  for i, w in ipairs(widths) do parts[i] = ("%.2f"):format(w) end
  local cur = table.concat(parts, " ")
  if LAYOUT.last_cols[tbl] == nil then LAYOUT.last_cols[tbl] = reaper.GetExtState(EXT, "cols_" .. tbl) end
  if cur ~= LAYOUT.last_cols[tbl] then
    LAYOUT.last_cols[tbl] = cur
    reaper.SetExtState(EXT, "cols_" .. tbl, cur, true)
  end
end

-- Header row painted in the colour of the selected segment; it also measures the column
-- widths so they can be kept (tbl = name used to keep them)
function UI.headers_row(tbl, names)
  ImGui.PushStyleColor(ctx, ImGui.Col_TableHeaderBg, ImGui.GetStyleColor(ctx, ImGui.Col_ButtonActive))
  ImGui.TableNextRow(ctx, ImGui.TableRowFlags_Headers)
  local FS = ImGui.GetFontSize(ctx)
  local widths, all = {}, true
  for i, name in ipairs(names) do
    if ImGui.TableSetColumnIndex(ctx, i - 1) then
      widths[i] = ImGui.GetContentRegionAvail(ctx) / FS
      ImGui.TableHeader(ctx, name)
    else
      all = false
    end
  end
  ImGui.PopStyleColor(ctx)
  if tbl and all then keep_columns(tbl, widths) end
end

----------------------------------------------------------------------------- minimum window size
-- Each row of buttons records how wide it needs to be; the window cannot be made smaller
-- than the widest row (nor lower than the controls above the table plus a few rows).
-- The sizes measured in one frame are the limits of the next frame.
local NEED = { w = 0, h = 0, last_w = 0, last_h = 0, win_x = 0 }

function NEED.start_frame()
  NEED.win_x = ImGui.GetWindowPos(ctx)
  NEED.w, NEED.h = 0, 0
end

function NEED.end_frame()
  NEED.last_w, NEED.last_h = NEED.w, NEED.h
end

-- Call after the last item of a row. extra: padding of a framed part around the row.
function NEED.row(extra)
  local x2 = ImGui.GetItemRectMax(ctx)
  local pad = ImGui.GetStyleVar(ctx, ImGui.StyleVar_WindowPadding)
  NEED.w = math.max(NEED.w, x2 - NEED.win_x + pad + (extra or 0))
end

function NEED.width(w) NEED.w = math.max(NEED.w, w) end
function NEED.height(h) NEED.h = math.max(NEED.h, h) end

----------------------------------------------------------------------------- helpers for Settings
local SWS_CLEAR_NAME = "SWS/S&M: Clear global startup action"
local sws_clear_found = nil -- nil = not looked for yet, false = not found

local SWS_SET_NAME = "SWS/S&M: Set global startup action"
local sws_set_found = nil

local function find_main_action(prefix)
  for _, a in ipairs(build_cache(SEC_MAIN)) do
    if a.name:sub(1, #prefix) == prefix then return cmd_of(a.id) end
  end
  return false
end

local function sws_clear_cmd()
  if sws_clear_found == nil then sws_clear_found = find_main_action(SWS_CLEAR_NAME) end
  return sws_clear_found or nil
end

local function sws_set_cmd()
  if sws_set_found == nil then sws_set_found = find_main_action(SWS_SET_NAME) end
  return sws_set_found or nil
end

local IS_WIN = reaper.GetOS():match("^Win") ~= nil
local function native_path(p)
  p = norm(p)
  if IS_WIN then p = p:gsub("/", "\\") end
  return p
end

local function open_folder(p)
  p = native_path(p)
  if reaper.CF_ShellExecute then reaper.CF_ShellExecute(p) return end
  if IS_WIN then os.execute('start "" "' .. p .. '"')
  elseif reaper.GetOS():match("^OSX") or reaper.GetOS():match("^mac") then os.execute('open "' .. p .. '" &')
  else os.execute('xdg-open "' .. p .. '" &') end
end
