-- @noindex
-- widgets.lua : parts of the main window (title, warning dialog, tabs + search, left buttons, table, bottom bar).
-- Each part below is a module, loaded with require("<name>") as usual.

---------------------------------------------------------------- frame

package.preload["frame"] = function(...)
-- frame.lua : script colour on every window: thin accent line under the title bar
-- and an accent dot left of the title. Call Frame.decorate() right after Begin.

local Theme = require("theme")

local Frame = { PAD = "    " }       -- titles start with these spaces: room for the dot
local ImGui, ctx

function Frame.init(imgui, context) ImGui, ctx = imgui, context end

function Frame.decorate()
  Theme.top_band()
  if ImGui.IsWindowDocked(ctx) then return end          -- no title bar when docked
  local wx, wy = ImGui.GetWindowPos(ctx)
  local th = ImGui.GetFrameHeight(ctx)
  local px = ImGui.GetStyleVar(ctx, ImGui.StyleVar_FramePadding)
  local r = math.max(3, ImGui.GetFontSize(ctx) * 0.32)
  local dl = ImGui.GetWindowDrawList(ctx)
  ImGui.DrawList_PushClipRect(dl, wx, wy, wx + ImGui.GetWindowSize(ctx), wy + th, false)  -- title bar is outside the content clip
  ImGui.DrawList_AddCircleFilled(dl, wx + px + r, wy + th * 0.5, r, Theme.rgba(Theme.ACCENT))
  ImGui.DrawList_PopClipRect(dl)
end

return Frame
end

---------------------------------------------------------------- dialogs

package.preload["dialogs"] = function(...)
-- dialogs.lua : confirmation popup before removing lines.
-- Uses an ImGui modal (not reaper.MB) so REAPER is never blocked.

local I18n  = require("i18n")
local Frame = require("frame")

local Dialogs = { pending = nil }   -- { rows = {...}, on_ok = fn }
local t = I18n.t
local ID = "    Lolol Launcher##confirm"   -- spaces: room for the accent dot (frame.lua)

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
    Frame.decorate()
    ImGui.Text(ctx, t("confirm_remove", #p.rows))
    ImGui.Spacing(ctx)
    local ok = ImGui.Button(ctx, "OK", ImGui.GetFontSize(ctx) * 6.5)
      or ImGui.IsKeyPressed(ctx, ImGui.Key_Enter) or ImGui.IsKeyPressed(ctx, ImGui.Key_KeypadEnter)
    ImGui.SameLine(ctx)
    local cancel = ImGui.Button(ctx, "Cancel", ImGui.GetFontSize(ctx) * 6.5)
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
end

---------------------------------------------------------------- toolbar

package.preload["toolbar"] = function(...)
-- toolbar.lua : top bar above the table (Recent / Templates switch, search, settings).

local I18n  = require("i18n")
local Model = require("model")
local Theme = require("theme")

local Toolbar = { focus_search = false }
local t = I18n.t


-- Minimum width: the three tabs and a 120 px search field.
function Toolbar.min_width(ImGui, ctx)
  local pad = ImGui.GetStyleVar(ctx, ImGui.StyleVar_FramePadding) * 2
  local w = 0
  for _, k in ipairs({ "tab_recent", "tab_templates", "btn_settings" }) do
    w = w + ImGui.CalcTextSize(ctx, t(k)) + pad
  end
  return w + 120 + Theme.SEG_GAP * 2 + 14 + 8
end

-- Recent | Templates | Settings: one segmented control, only one segment lit.
function Toolbar.draw(ImGui, ctx, A)
  local Settings = require("settings")
  local picked = Theme.segmented("tab", {
    { value = "recent",    label = t("tab_recent"),    tip = "Ctrl+Tab" },
    { value = "templates", label = t("tab_templates"), tip = "Ctrl+Tab" },
    { value = "settings",  label = t("btn_settings") },
  }, Settings.open and "settings" or Model.tab)
  if picked == "settings" then Settings.open = true
  elseif picked then A.set_tab(picked) end

  ImGui.SameLine(ctx, 0, 14)
  ImGui.SetNextItemWidth(ctx, math.max(120, ImGui.GetContentRegionAvail(ctx)))
  if Toolbar.focus_search and not Settings.open then ImGui.SetKeyboardFocusHere(ctx) end
  Toolbar.focus_search = false
  ImGui.BeginDisabled(ctx, Settings.open)
  local changed, text = ImGui.InputTextWithHint(ctx, "##search", t("search_hint"), Model.filter)
  if changed then Model.set_filter(text) end
  Toolbar.search_active = ImGui.IsItemActive(ctx)
  ImGui.EndDisabled(ctx)
  Theme.tooltip("Ctrl+F")
end

return Toolbar
end

---------------------------------------------------------------- sidebar

package.preload["sidebar"] = function(...)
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
  if require("settings").open then can_open = false end   -- nothing to open from the settings
  local multi = #sel > 1

  ImGui.BeginGroup(ctx)
  if not can_open then ImGui.BeginDisabled(ctx) end
  if ImGui.Button(ctx, t("btn_open"), width) then A.open_selected(false) end
  Theme.tooltip(multi and t("tip_open_multi") or "Enter / double-click")
  if ImGui.Button(ctx, t("btn_open_tab"), width) then A.open_selected(true) end
  Theme.tooltip(multi and t("tip_open_tab_multi") or "Ctrl+Enter / middle-click")
  if not can_open then ImGui.EndDisabled(ctx) end

  ImGui.Dummy(ctx, width, ImGui.GetFrameHeight(ctx))   -- space between the two groups

  if ImGui.Button(ctx, t("btn_new_project"), width) then A.reaper_command(40023) end
  Theme.tooltip(t("tip_new_project"))
  if ImGui.Button(ctx, t("btn_new_tab"), width) then A.reaper_command(40859) end
  Theme.tooltip(t("tip_new_tab"))
  if ImGui.Button(ctx, t("btn_open_file"), width) then A.reaper_command(40025) end
  Theme.tooltip(t("tip_open_file"))
  ImGui.EndGroup(ctx)
end

return Sidebar
end

---------------------------------------------------------------- list

package.preload["list"] = function(...)
-- list.lua : the sortable table of projects / templates.

local Config = require("config")
local I18n   = require("i18n")
local Model  = require("model")
local Theme  = require("theme")

local List = { scroll_to = nil }
local t = I18n.t

local function human_size(n)
  if not n then return "—" end
  local units, i = { "B", "KB", "MB", "GB" }, 1
  while n >= 1024 and i < #units do n = n / 1024; i = i + 1 end
  return (i == 1) and string.format("%d %s", n, units[i]) or string.format("%.1f %s", n, units[i])
end

-- Shorten text from the left ("…\folder\project") to fit `width` pixels.
local function ellipsize_left(ImGui, ctx, text, width)
  if width <= 0 or ImGui.CalcTextSize(ctx, text) <= width then return text end
  local dots = "…"
  local lo, hi = 1, #text
  while lo < hi do                         -- binary search on the start index
    local mid = (lo + hi) // 2
    if ImGui.CalcTextSize(ctx, dots .. text:sub(mid)) <= width then hi = mid else lo = mid + 1 end
  end
  -- don't cut inside a UTF-8 character
  while lo <= #text and (text:byte(lo) or 0) & 0xC0 == 0x80 do lo = lo + 1 end
  return dots .. text:sub(lo)
end

local function cell_text(ImGui, ctx, col, row, settings)
  if col == "rank" then return tostring(row.order)
  elseif col == "name" then return row.name
  elseif col == "path" then
    local p = settings.show_full_path and row.path or row.dir
    return ellipsize_left(ImGui, ctx, p, ImGui.GetContentRegionAvail(ctx))
  elseif col == "size" then return human_size(row.size)
  else
    local v = row[col]
    return v and os.date(settings.date_format, v) or "—"
  end
end

local function visible_columns(settings)
  local cols = {}
  for idx, c in ipairs(Config.COLUMNS) do
    local shown = settings.columns[c.id] and not (c.recent_only and Model.tab ~= "recent")
    if shown then cols[#cols + 1] = { def = c, uid = idx } end
  end
  if #cols == 0 then cols[1] = { def = Config.COLUMNS[2], uid = 2 } end
  return cols
end

local function context_menu(ImGui, ctx, row, A)
  local sel = Model.selected_rows()
  local n = #sel
  if Model.tab == "templates" then
    if ImGui.MenuItem(ctx, t("ctx_open_template"), "Enter", false, row.exists) then A.open_selected(false) end
    if ImGui.MenuItem(ctx, t("ctx_open_tab"), "Ctrl+Enter", false, row.exists) then A.open_selected(true) end
  else
    if ImGui.MenuItem(ctx, t("ctx_open"), "Enter", false, row.exists) then A.open_selected(false) end
    if ImGui.MenuItem(ctx, t("ctx_open_tab"), "Ctrl+Enter", false, row.exists) then A.open_selected(true) end
  end
  ImGui.Separator(ctx)
  local all_fav = true
  for _, r in ipairs(sel) do if not Model.is_fav(r) then all_fav = false; break end end
  local suffix = n > 1 and (" (" .. n .. ")") or ""
  if ImGui.MenuItem(ctx, t(all_fav and "ctx_unfav" or "ctx_fav") .. suffix, "F") then A.toggle_fav() end
  if ImGui.MenuItem(ctx, t("ctx_remove") .. suffix, "Del") then A.remove_selected() end
  ImGui.Separator(ctx)
  if ImGui.MenuItem(ctx, t("ctx_folder"), nil, false, row.exists or row.dir ~= "") then A.show_in_folder(row) end
  if ImGui.MenuItem(ctx, t("ctx_copy")) then ImGui.SetClipboardText(ctx, row.path) end
  ImGui.Separator(ctx)
  if ImGui.MenuItem(ctx, t("ctx_select_all"), "Ctrl+A") then Model.select_all() end
end

-- Header row drawn cell by cell: it also measures the column widths so they
-- can be remembered (works even when the list is empty). Widths are only
-- recorded after the first frames (settled) and when the mouse is released.
local frames = {}
function List.headers_row(ImGui, ctx, cols, sig, layout, A)
  -- header painted like the other Lolol scripts (colour of the selected segment)
  ImGui.PushStyleColor(ctx, ImGui.Col_TableHeaderBg, ImGui.GetStyleColor(ctx, ImGui.Col_ButtonActive))
  ImGui.TableNextRow(ctx, ImGui.TableRowFlags_Headers)
  local widths = {}
  for ci, c in ipairs(cols) do
    if ImGui.TableSetColumnIndex(ctx, ci - 1) then
      widths[c.def.id] = math.floor(ImGui.GetContentRegionAvail(ctx) + 0.5)
    end
    ImGui.TableHeader(ctx, t("col_" .. c.def.id))
  end
  ImGui.PopStyleColor(ctx)
  frames[sig] = (frames[sig] or 0) + 1
  if frames[sig] < 3 or ImGui.IsMouseDown(ctx, ImGui.MouseButton_Left) then return end
  for id, w in pairs(widths) do
    local saved = layout.widths[id]
    if w > 0 and (not saved or math.abs(w - saved) > 2) then
      layout.widths[id] = w; A.layout_changed()
    end
  end
end

function List.draw(ImGui, ctx, A, height)
  local settings = Model.data.settings
  local cols = visible_columns(settings)
  local text_col = ImGui.GetStyleColor(ctx, ImGui.Col_Text)
  -- missing lines: warning colour, see settings.missing_alpha
  local warn_col = Theme.with_alpha(Theme.rgba(Theme.COL_WARN), settings.missing_alpha)
  local fav_col  = Theme.rgba(Theme.ACCENT)

  -- Lolol table flags + sorting + a margin on the left
  local flags = Theme.table_flags()
    | ImGui.TableFlags_Sortable | ImGui.TableFlags_SortTristate | ImGui.TableFlags_PadOuterX

  -- the id changes with the column set so ImGui resets widths cleanly
  local sig = Model.tab
  for _, c in ipairs(cols) do sig = sig .. c.uid end
  local FS = ImGui.GetFontSize(ctx)
  Theme.push_table_rows(FS)
  if not ImGui.BeginTable(ctx, "list_" .. sig, #cols, flags, 0, height) then
    Theme.pop_table_rows(); return
  end

  -- saved widths and sort (see Config.DEFAULT_LAYOUT). Stretch columns use
  -- the saved pixel widths as weights, so their proportions are kept.
  local layout = Model.data.layout
  local sort = Model.sort
  ImGui.TableSetupScrollFreeze(ctx, 0, 1)
  for _, c in ipairs(cols) do
    local id = c.def.id
    local cf = c.def.stretch and ImGui.TableColumnFlags_WidthStretch or ImGui.TableColumnFlags_WidthFixed
    if sort and sort.col == id then
      cf = cf | ImGui.TableColumnFlags_DefaultSort
      if not sort.asc then cf = cf | ImGui.TableColumnFlags_PreferSortDescending end
    end
    local w = layout.widths[id] or c.def.width
    -- fixed columns never narrower than their title
    if not c.def.stretch then
      w = math.max(w, ImGui.CalcTextSize(ctx, t("col_" .. id)) + ImGui.GetFontSize(ctx) * 1.5)
    end
    ImGui.TableSetupColumn(ctx, t("col_" .. id), cf, w, c.uid)
  end
  List.headers_row(ImGui, ctx, cols, sig, layout, A)
  local _, body_top = ImGui.GetCursorScreenPos(ctx)

  -- sorting
  if ImGui.TableNeedSort(ctx) then
    local ok, _, uid, dir = ImGui.TableGetColumnSortSpecs(ctx, 0)
    if ok then
      Model.set_sort(Config.COLUMNS[uid].id, dir == ImGui.SortDirection_Ascending)
    else
      Model.set_sort(nil)
    end
    Model.update_view()
  end

  local mods = ImGui.GetKeyMods(ctx)
  local ctrl  = mods & ImGui.Mod_Ctrl  ~= 0
  local shift = mods & ImGui.Mod_Shift ~= 0
  local sel_flags = ImGui.SelectableFlags_SpanAllColumns | ImGui.SelectableFlags_AllowDoubleClick
  local fh = ImGui.GetFrameHeight(ctx)

  -- selected rows get a white frame (as in the other Lolol scripts), not a filled background
  ImGui.PushStyleColor(ctx, ImGui.Col_Header, 0)
  ImGui.PushStyleColor(ctx, ImGui.Col_HeaderActive, 0)
  for i, row in ipairs(Model.view) do
    ImGui.TableNextRow(ctx)
    local color = text_col
    if not row.exists then color = warn_col
    elseif Model.is_fav(row) then color = fav_col end
    local top

    for ci, c in ipairs(cols) do
      ImGui.TableSetColumnIndex(ctx, ci - 1)
      if ci == 1 then top = select(2, ImGui.GetCursorScreenPos(ctx)) end
      ImGui.PushStyleColor(ctx, ImGui.Col_Text, color)
      local text = cell_text(ImGui, ctx, c.def.id, row, settings)
      if ci == 1 then
        if ImGui.Selectable(ctx, text .. "##row" .. i, Model.is_selected(row), sel_flags, 0, fh) then
          if ImGui.IsMouseDoubleClicked(ctx, 0) then
            A.open(row, ctrl or settings.open_in_new_tab)
          else
            Model.click(row, ctrl, shift)
          end
        end
        ImGui.PopStyleColor(ctx)
        if ImGui.IsItemClicked(ctx, ImGui.MouseButton_Middle) then A.open(row, true) end
        if ImGui.IsItemClicked(ctx, ImGui.MouseButton_Right) and not Model.is_selected(row) then
          Model.click(row, false, false)
        end
        if ImGui.BeginPopupContextItem(ctx, "ctx" .. i) then
          context_menu(ImGui, ctx, row, A)
          ImGui.EndPopup(ctx)
        end
        if not row.exists then Theme.tooltip(t("missing_tip") .. "\n" .. row.path)
        elseif not settings.show_full_path then Theme.tooltip(row.path) end
        if List.scroll_to == i then ImGui.SetScrollHereY(ctx, 0.5); List.scroll_to = nil end
      else
        ImGui.AlignTextToFramePadding(ctx)
        ImGui.Text(ctx, text)
        ImGui.PopStyleColor(ctx)
      end
    end
    if Model.is_selected(row) then Theme.row_frame(top, body_top) end
  end
  ImGui.PopStyleColor(ctx, 2)
  ImGui.EndTable(ctx)
  Theme.pop_table_rows()
end

return List
end

---------------------------------------------------------------- actionbar

package.preload["actionbar"] = function(...)
-- actionbar.lua : bottom bar.
-- Row 1: line actions on the left, Help and Close on the right (as in Lolol_Startup Actions).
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
  if tip then Theme.tooltip(tip) end
  return r and enabled
end

function Actionbar.height(ImGui, ctx)
  return ImGui.GetFrameHeightWithSpacing(ctx) * 2 + 4
end

-- Minimum width of row 1 (used for the minimum window size).
local ROW1 = { "btn_unfav", "btn_remove_sel", "btn_undo", "btn_redo" }
function Actionbar.min_width(ImGui, ctx)
  local pad = ImGui.GetStyleVar(ctx, ImGui.StyleVar_FramePadding) * 2
  local w = 0
  for _, k in ipairs(ROW1) do w = w + ImGui.CalcTextSize(ctx, t(k)) + pad end
  local FS = ImGui.GetFontSize(ctx)
  w = w + FS * (6.5 + 4.5 + 0.4)                    -- Help and Close
  return w + FS * 3 * 2 + 8 + 16                    -- block gaps, Undo/Redo gap, gap before Help
end

function Actionbar.draw(ImGui, ctx, A)
  local x0 = ImGui.GetCursorPosX(ctx)
  local avail_w = ImGui.GetContentRegionAvail(ctx)
  local dim = Theme.with_alpha(ImGui.GetStyleColor(ctx, ImGui.Col_Text), 0.55)
  local warn = Theme.rgba(Theme.COL_WARN)
  local in_settings = require("settings").open
  local sel = in_settings and {} or Model.selected_rows()
  local counts = Model.counts()

  -- line actions ---------------------------------------------------------
  local all_fav = #sel > 0
  for _, r in ipairs(sel) do if not Model.is_fav(r) then all_fav = false; break end end
  -- Favorite: blue text, the colour of favorite lines
  ImGui.PushStyleColor(ctx, ImGui.Col_Text, Theme.rgba(Theme.ACCENT))
  if button(ImGui, ctx, t(all_fav and "btn_unfav" or "btn_fav"), #sel > 0, "F") then A.toggle_fav() end
  ImGui.PopStyleColor(ctx)
  -- blocks separated by a wide gap, as in Lolol_Track Tags
  local FS = ImGui.GetFontSize(ctx)
  local block = FS * 3
  ImGui.SameLine(ctx, 0, block)
  if button(ImGui, ctx, t("btn_remove_sel"), #sel > 0, "Del") then A.remove_selected() end
  ImGui.SameLine(ctx, 0, block)
  if button(ImGui, ctx, t("btn_undo"), History.can_undo() and not in_settings, "Ctrl+Z") then A.undo() end
  ImGui.SameLine(ctx)
  if button(ImGui, ctx, t("btn_redo"), History.can_redo() and not in_settings, "Ctrl+Y") then A.redo() end

  -- Help and Close, right aligned, as in Lolol_Startup Actions ------------
  -- (SetCursorPosX: inside a group, SameLine's x is relative to the group)
  local wclose, whelp, gap = FS * 6.5, FS * 4.5, FS * 0.4
  ImGui.SameLine(ctx)
  local x = x0 + avail_w - wclose - gap - whelp
  ImGui.SetCursorPosX(ctx, math.max(ImGui.GetCursorPosX(ctx) + 16, x))
  if ImGui.Button(ctx, t("btn_help"), whelp, 0) then A.help() end
  Theme.tooltip("F1")
  ImGui.SameLine(ctx, 0, gap)
  if ImGui.Button(ctx, t("btn_close"), wclose, 0) then A.quit() end
  Theme.tooltip("Esc")

  -- status line ---------------------------------------------------------

  local parts = { t("status_items", counts.total) }
  if #sel > 0 then parts[#parts + 1] = t("status_sel", #sel) end
  ImGui.AlignTextToFramePadding(ctx)
  ImGui.TextColored(ctx, dim, table.concat(parts, "   ·   "))
  if not P.has_js then
    ImGui.SameLine(ctx, 0, 16)
    ImGui.TextColored(ctx, warn, t("no_js"))
  end
end

return Actionbar
end

return true
