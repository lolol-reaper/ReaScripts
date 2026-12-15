-- @noindex
-- window.lua : settings view, Help window and the main window loop.
-- Each part below is a module, loaded with require("<name>") as usual.

---------------------------------------------------------------- settings

package.preload["settings"] = function(...)
-- settings.lua : settings, shown in the main window in place of the list
-- (the Settings button switches between the two).

local Config  = require("config")
local I18n    = require("i18n")
local Model   = require("model")
local Storage = require("storage")
local Theme   = require("theme")
local Startup = require("startup")

local Settings = { open = false }
local t = I18n.t

local DATE_FORMATS = { "%d/%m/%Y %H:%M", "%d/%m/%y", "%Y-%m-%d %H:%M", "%Y-%m-%d", "%m/%d/%Y %H:%M" }

-- Lolol tick box (lib/theme.lua)
local function checkbox(ImGui, ctx, s, key, label, on_change)
  local changed, v = Theme.checkbox("##" .. key, s[key], label)
  if changed then s[key] = v; if on_change then on_change() end end
  return changed
end

-- Tick boxes on one line, going to the next line when the column is full.
local function flow_checkbox(ImGui, ctx, first, id, value, label)
  local w = ImGui.CalcTextSize(ctx, label) + ImGui.GetFrameHeight(ctx) * 2
  if not first then
    ImGui.SameLine(ctx)
    if ImGui.GetContentRegionAvail(ctx) < w then ImGui.NewLine(ctx) end
  end
  return Theme.checkbox(id, value, label)
end

local function general(ImGui, ctx, s)
  local changed = false
  Theme.section(t("set_general"))
  if Settings.launch == nil then Settings.launch = Startup.enabled() end
  local chl, l = Theme.checkbox("##launch", Settings.launch, t("set_launch"))
  if chl and Startup.set(l) then Settings.launch = l end
  ImGui.BeginDisabled(ctx, not Settings.launch)
  ImGui.Indent(ctx)
  changed = checkbox(ImGui, ctx, s, "skip_if_project", t("set_skip")) or changed
  ImGui.Unindent(ctx)
  ImGui.EndDisabled(ctx)
  changed = checkbox(ImGui, ctx, s, "close_on_open", t("set_close")) or changed
  changed = checkbox(ImGui, ctx, s, "open_in_new_tab", t("set_newtab")) or changed
  changed = checkbox(ImGui, ctx, s, "confirm_remove", t("set_confirm")) or changed
  changed = checkbox(ImGui, ctx, s, "templates_subdirs", t("set_subdirs"), function()
    if Model.tab == "templates" then Model.refresh() end
  end) or changed
  ImGui.SetNextItemWidth(ctx, ImGui.GetFontSize(ctx) * 9)
  local chm, n = ImGui.SliderInt(ctx, t("set_max_recent"), s.max_recent, Config.RECENT_MIN, Config.RECENT_MAX)
  if chm then s.max_recent = n; Model.dirty = true; changed = true end
  return changed
end

local function columns_display(ImGui, ctx, s)
  local changed = false
  Theme.section(t("set_columns"))
  for i, c in ipairs(Config.COLUMNS) do
    local ch, v = flow_checkbox(ImGui, ctx, i == 1, "##col_" .. c.id, s.columns[c.id], t("col_" .. c.id))
    if ch then s.columns[c.id] = v; changed = true end
  end
  ImGui.Spacing(ctx)
  Theme.section(t("set_display"))
  ImGui.SetNextItemWidth(ctx, ImGui.GetFontSize(ctx) * 12)
  if ImGui.BeginCombo(ctx, t("set_date"), os.date(s.date_format)) then
    for _, fmt in ipairs(DATE_FORMATS) do
      if ImGui.Selectable(ctx, os.date(fmt), s.date_format == fmt) then s.date_format = fmt; changed = true end
    end
    ImGui.EndCombo(ctx)
  end
  changed = checkbox(ImGui, ctx, s, "show_full_path", t("set_fullpath")) or changed
  changed = checkbox(ImGui, ctx, s, "favs_first", t("set_favs_first"), function() Model.dirty = true end) or changed
  changed = checkbox(ImGui, ctx, s, "missing_last", t("set_missing_last"), function() Model.dirty = true end) or changed
  ImGui.SetNextItemWidth(ctx, ImGui.GetFontSize(ctx) * 9)
  local cha, a = ImGui.SliderInt(ctx, t("set_missing_alpha"), math.floor(s.missing_alpha * 100 + 0.5), 10, 100, "%d%%")
  if cha then s.missing_alpha = a / 100; changed = true end
  return changed
end

-- General on the left, Columns + Display on the right; one under the other
-- when the window is narrow.
function Settings.draw(ImGui, ctx, A, height)
  local s = Model.data.settings
  local changed = false
  if ImGui.BeginChild(ctx, "settings_view", 0, height, ImGui.ChildFlags_Borders) then
    local wide = ImGui.GetContentRegionAvail(ctx) > ImGui.GetFontSize(ctx) * 52
    if wide and ImGui.BeginTable(ctx, "settings_cols", 2) then
      ImGui.TableNextColumn(ctx)
      changed = general(ImGui, ctx, s) or changed
      ImGui.TableNextColumn(ctx)
      changed = columns_display(ImGui, ctx, s) or changed
      ImGui.EndTable(ctx)
    else
      changed = general(ImGui, ctx, s) or changed
      ImGui.Spacing(ctx)
      changed = columns_display(ImGui, ctx, s) or changed
    end
    ImGui.Spacing(ctx)
    ImGui.Separator(ctx)
    ImGui.Spacing(ctx)
    if ImGui.Button(ctx, t("set_reset")) then
      Model.data.settings = Storage.merge_defaults({}, Config.DEFAULT_SETTINGS)
      Model.dirty = true; changed = true
    end
    ImGui.EndChild(ctx)
  end
  if changed then A.save() end
end

return Settings
end

---------------------------------------------------------------- help

package.preload["help"] = function(...)
-- help.lua : Help window, as in Lolol_Startup Actions: an Open PDF button and the
-- version, then the help text (kept here, in the script) with titled sections,
-- bullets and tables. The full help is docs/Lolol_Launcher help.pdf.

local Config = require("config")
local P      = require("platform")
local Theme  = require("theme")
local Frame  = require("frame")

local Help = { dir = nil, open = false }

local HELP_TEXT = [[
# Lolol_Launcher — Help

Lolol_Launcher shows REAPER's recent projects and your project templates in one sortable list.

Requires **ReaImGui 0.10 or newer**. **js_ReaScriptAPI** is recommended (dates and sizes).

## The window

| Recent | REAPER's recent projects, in the order of File > Recent projects |
| Templates | the files of the ProjectTemplates folder |
| Settings | the settings, in place of the list |
| Search | filters on name and path; several words must all match |
| Left buttons | Open, Open in new tab, then New project, New tab, Open file... |

The list follows REAPER by itself: a project opened or saved appears without refreshing.

## The list

- Click a column header to sort (ascending, descending, then back to REAPER's order).
- **Recent** is the position in REAPER's Recent menu: 1 is the most recent.
- **Blue** lines are favorites. They stay at the top whatever the sort (Settings).
- **Orange** lines are files that are no longer on the disk.
- Click, Ctrl+click and Shift+click select several lines. Right-click opens a menu.

## Actions

| Open | opens the first selected line (Enter or double-click) |
| Open in new tab | opens every selected line, each in a new tab (Ctrl+Enter or middle-click) |
| Favorite | adds or removes the selected lines from the favorites (F) |
| Remove selected | removes the selected lines from the list (Del) |
| Undo / Redo | Ctrl+Z / Ctrl+Y |

Removing a line only changes the Lolol_Launcher list: REAPER's File > Recent projects menu is not modified and no file is deleted. A removed line comes back if the project is opened or saved again.

## Settings

- **Launch with REAPER**: opens the launcher each time REAPER starts (a few lines are added to Scripts/__startup.lua, and removed when unticked).
- **...but not when REAPER loads a project on its own**: the launcher stays closed if REAPER already opened a project at startup.
- Columns to show, date format, full path, favorites at the top, missing files at the bottom and their opacity, number of recent projects (10 to 50).

## Keys

| Enter / Ctrl+Enter | open / open in new tab |
| F | favorite |
| Del | remove from list |
| Ctrl+A | select all |
| Ctrl+F | search |
| Ctrl+Tab | Recent / Templates |
| F1 | this help |
| Esc | clear the search, then close (in Settings: back to the list) |

## Files

| Settings, window layout | REAPER ExtState, section Lolol_Launcher |
| Favorites, removed lines | data/state.lua, next to the script |
| This help | docs/, next to the script |

## Forum

Questions, bug reports and ideas: https://forum.cockos.com/showthread.php?p=2981527#post2981527
]]

local help_lines

local function md_plain(t)
  t = t:gsub("%*%*(.-)%*%*", "%1"):gsub("`(.-)`", "%1"):gsub("\\_", "_")
  return t
end

local function lines()
  if not help_lines then
    help_lines = {}
    for line in (HELP_TEXT .. "\n"):gmatch("([^\r\n]*)\r?\n") do help_lines[#help_lines + 1] = line end
  end
  return help_lines
end

local function draw_content(ImGui, ctx, FS)
  local indent = FS * 0.8
  for _, line in ipairs(lines()) do
    local h = line:match("^#+%s+(.*)$")
    local bullet = line:match("^%s*[%-%*]%s+(.*)$")
    if h then
      ImGui.Spacing(ctx)
      ImGui.SeparatorText(ctx, md_plain(h))
    elseif line:match("^%s*|") then
      if not line:match("^%s*|[%s%-:|]+|%s*$") then
        local cells = {}
        for c in line:gmatch("|([^|]*)") do
          c = c:gsub("^%s+", ""):gsub("%s+$", "")
          if c ~= "" then cells[#cells + 1] = md_plain(c) end
        end
        ImGui.Indent(ctx, indent)
        ImGui.TextWrapped(ctx, table.concat(cells, "  \u{2014}  "))
        ImGui.Unindent(ctx, indent)
      end
    elseif bullet then
      ImGui.Indent(ctx, indent)
      ImGui.Bullet(ctx)
      ImGui.TextWrapped(ctx, md_plain(bullet))
      ImGui.Unindent(ctx, indent)
    elseif line:match("^%s*$") then
      ImGui.Spacing(ctx)
    else
      ImGui.TextWrapped(ctx, md_plain(line))
    end
  end
end

function Help.pdf() return P.join(Help.dir, "Lolol_Launcher help.pdf") end

function Help.toggle() Help.open = not Help.open end

function Help.draw(ImGui, ctx)
  if not Help.open then return end
  local FS = ImGui.GetFontSize(ctx)
  ImGui.SetNextWindowSize(ctx, FS * 38, FS * 42, ImGui.Cond_Appearing)
  ImGui.SetNextWindowSizeConstraints(ctx, FS * 24, FS * 16, 1e6, 1e6)
  local visible, open = ImGui.Begin(ctx, Frame.PAD .. "Lolol Launcher Help##lolol_launcher_help", true, ImGui.WindowFlags_NoCollapse)
  if visible then
    Frame.decorate()
    local pdf = Help.pdf()
    local has_pdf = P.exists(pdf)
    ImGui.BeginDisabled(ctx, not has_pdf)
    if ImGui.Button(ctx, "Open PDF") then P.open_file(pdf) end
    ImGui.EndDisabled(ctx)
    ImGui.SameLine(ctx, 0, FS)
    ImGui.AlignTextToFramePadding(ctx)
    ImGui.TextColored(ctx, Theme.with_alpha(ImGui.GetStyleColor(ctx, ImGui.Col_Text), 0.55),
      Config.NAME .. " " .. Config.VERSION)
    if ImGui.BeginChild(ctx, "help_text", 0, 0, ImGui.ChildFlags_Borders) then
      draw_content(ImGui, ctx, FS)
      ImGui.EndChild(ctx)
    end
    ImGui.End(ctx)
  end
  if not open then Help.open = false end
end

return Help
end

---------------------------------------------------------------- app

package.preload["app"] = function(...)
-- app.lua : creates the ImGui context, owns the main loop, defines the
-- actions shared by buttons, context menus and keyboard shortcuts.

local ImGui    = require("imgui")("0.10")
local Config   = require("config")
local I18n     = require("i18n")
local P        = require("platform")
local Storage  = require("storage")
local Model    = require("model")
local Theme    = require("theme")
local Toolbar  = require("toolbar")
local List     = require("list")
local Actionbar= require("actionbar")
local Sidebar  = require("sidebar")
local Dialogs  = require("dialogs")
local Settings = require("settings")
local Help     = require("help")
local Frame    = require("frame")
local Recent   = require("recent")
local Startup  = require("startup")

local App = {}
local ctx, font
local want_close = false
local A = {}           -- actions

---------------------------------------------------------------- context / font

-- ImGui's own .ini is disabled: window position/size, column widths and
-- sort are saved by this script (ExtState, see storage).
-- Look: lib/theme.lua (Lolol theme, shared by the Lolol scripts).
local function create_context()
  ctx  = ImGui.CreateContext(Config.EXT_KEY, ImGui.ConfigFlags_NoSavedSettings)
  pcall(function() ImGui.SetConfigVar(ctx, ImGui.ConfigVar_WindowsResizeFromEdges, 1) end)
  font = ImGui.CreateFont("sans-serif")
  ImGui.Attach(ctx, font)
  Theme.init(ImGui, ctx, font)
  Frame.init(ImGui, ctx)
  Theme.ACCENT = Config.ACCENT
end

---------------------------------------------------------------- layout memory

local layout_dirty = false
function App.layout_changed() layout_dirty = true end

-- Call before ImGui.Begin: puts back the saved position / size, on the
-- first frame only (Cond_Always once, so nothing else can override it).
local applied = {}
local function restore_window(id, def_w, def_h, size_too)
  if applied[id] then return end
  applied[id] = true
  local w = Model.data.layout.windows[id]
  if w then
    ImGui.SetNextWindowPos(ctx, w.x, w.y, ImGui.Cond_Always)
    if size_too then ImGui.SetNextWindowSize(ctx, w.w, w.h, ImGui.Cond_Always) end
  elseif def_w then
    ImGui.SetNextWindowSize(ctx, def_w, def_h, ImGui.Cond_Always)
  end
end

-- Call between Begin and End: remembers the position / size when they changed.
-- Nothing is recorded while the mouse button is down or when the window is docked.
local function remember_window(id)
  if ImGui.IsMouseDown(ctx, ImGui.MouseButton_Left) then return end
  if ImGui.IsWindowDocked and ImGui.IsWindowDocked(ctx) then return end
  local x, y = ImGui.GetWindowPos(ctx)
  local w, h = ImGui.GetWindowSize(ctx)
  x, y, w, h = math.floor(x + 0.5), math.floor(y + 0.5), math.floor(w + 0.5), math.floor(h + 0.5)
  local s = Model.data.layout.windows[id]
  if not s or s.x ~= x or s.y ~= y or s.w ~= w or s.h ~= h then
    Model.data.layout.windows[id] = { x = x, y = y, w = w, h = h }
    layout_dirty = true
  end
end
App.restore_window, App.remember_window = restore_window, remember_window

---------------------------------------------------------------- actions

function A.save() Storage.save(Model.data) end

function A.set_tab(tab) Settings.open = false; Model.set_tab(tab) end

function A.open(row, new_tab)
  if Model.open(row, new_tab) and Model.data.settings.close_on_open then want_close = true end
end

-- Open (current tab): only the first selected line.
-- Open in new tab: every selected line, each in its own new tab.
function A.open_selected(new_tab)
  local rows = Model.selected_rows()
  if not new_tab then
    local first
    for _, r in ipairs(rows) do if r.exists then first = r; break end end
    rows = { first }
  end
  if Model.open_rows(rows, new_tab) > 0 and Model.data.settings.close_on_open then
    want_close = true
  end
end

function A.layout_changed() layout_dirty = true end

-- New project / New tab / Open file: REAPER's own actions.
function A.reaper_command(id)
  reaper.Main_OnCommand(id, 0)
  if Model.data.settings.close_on_open then want_close = true end
end

function A.quit() want_close = true end

function A.toggle_fav()
  if Model.toggle_fav(Model.selected_rows()) then A.save() end
end

local function remove(rows)
  if #rows == 0 then return end
  local function go() if Model.remove(rows) then A.save() end end
  if Model.data.settings.confirm_remove then Dialogs.confirm_remove(rows, go) else go() end
end

function A.remove_selected() remove(Model.selected_rows()) end
function A.undo()            if Model.undo() then A.save() end end
function A.redo()            if Model.redo() then A.save() end end
function A.show_in_folder(row) P.show_in_folder(row.path) end
function A.help()            Help.toggle() end

---------------------------------------------------------------- keyboard

local function pressed(key) return ImGui.IsKeyPressed(ctx, key, false) end

local function shortcuts()
  if Dialogs.is_open() then return end
  if not ImGui.IsWindowFocused(ctx, ImGui.FocusedFlags_RootAndChildWindows) then return end
  local mods  = ImGui.GetKeyMods(ctx)
  local ctrl  = mods & ImGui.Mod_Ctrl  ~= 0
  local shift = mods & ImGui.Mod_Shift ~= 0
  local typing = ImGui.IsAnyItemActive(ctx)

  -- Settings shown: Esc goes back to the list, F1 opens the help, nothing else
  if Settings.open then
    if pressed(ImGui.Key_Escape) then Settings.open = false end
    if pressed(ImGui.Key_F1) then A.help() end
    return
  end

  -- keys that also work while typing in the search box
  if pressed(ImGui.Key_Escape) then
    if Model.filter ~= "" then Model.set_filter("") else want_close = true end
    return
  end
  if pressed(ImGui.Key_Enter) or pressed(ImGui.Key_KeypadEnter) then
    if #Model.selected_rows() == 0 and Model.view[1] then Model.click(Model.view[1]) end
    A.open_selected(ctrl or Model.data.settings.open_in_new_tab); return
  end
  if ImGui.IsKeyPressed(ctx, ImGui.Key_DownArrow) then List.scroll_to = Model.move_selection(1, shift); return end
  if ImGui.IsKeyPressed(ctx, ImGui.Key_UpArrow)   then List.scroll_to = Model.move_selection(-1, shift); return end
  if ctrl and pressed(ImGui.Key_F) then Toolbar.focus_search = true; return end
  if pressed(ImGui.Key_F1) then A.help(); return end
  if ctrl and pressed(ImGui.Key_Tab) then
    A.set_tab(Model.tab == "recent" and "templates" or "recent"); return
  end
  if typing then return end

  if ctrl and pressed(ImGui.Key_A) then Model.select_all()
  elseif ctrl and shift and pressed(ImGui.Key_Z) then A.redo()
  elseif ctrl and pressed(ImGui.Key_Z) then A.undo()
  elseif ctrl and pressed(ImGui.Key_Y) then A.redo()
  elseif not ctrl and pressed(ImGui.Key_F) then A.toggle_fav()
  elseif pressed(ImGui.Key_Delete) then A.remove_selected()
  end
end

---------------------------------------------------------------- main window

-- Layout: buttons column on the left; on the right, in one column aligned
-- with the table: tabs + search, table, bottom bar.
local function draw_main()
  local _, avail_h = ImGui.GetContentRegionAvail(ctx)
  local side_w = Sidebar.width(ImGui, ctx)
  local top_h = ImGui.GetFrameHeightWithSpacing(ctx)

  ImGui.BeginGroup(ctx)
  ImGui.Dummy(ctx, side_w, ImGui.GetFrameHeight(ctx))   -- Open aligned with the table top
  Sidebar.draw(ImGui, ctx, A, side_w)
  ImGui.EndGroup(ctx)
  ImGui.SameLine(ctx)

  ImGui.BeginGroup(ctx)
  Toolbar.draw(ImGui, ctx, A)
  Model.update_view()
  local body_h = avail_h - top_h - Actionbar.height(ImGui, ctx)
  if Settings.open then Settings.draw(ImGui, ctx, A, body_h)
  else List.draw(ImGui, ctx, A, body_h) end
  Actionbar.draw(ImGui, ctx, A)
  ImGui.EndGroup(ctx)
  Dialogs.draw(ImGui, ctx)
  shortcuts()
end

local last_check = 0
local function loop()
  ImGui.PushFont(ctx, font, Config.FONT_SIZE)
  local FS = ImGui.GetFontSize(ctx)
  local n_pal = Theme.push_palette()
  Theme.push(FS)
  -- opaque backgrounds, as in the other Lolol scripts
  local n_opaque = 0
  for _, idx in ipairs({ ImGui.Col_WindowBg, ImGui.Col_ChildBg, ImGui.Col_PopupBg }) do
    local col = ImGui.GetStyleColor(ctx, idx)
    if idx == ImGui.Col_ChildBg and (col & 0xFF) == 0 then col = ImGui.GetStyleColor(ctx, ImGui.Col_WindowBg) end
    ImGui.PushStyleColor(ctx, idx, (col & ~0xFF) | 0xFF)
    n_opaque = n_opaque + 1
  end
  ImGui.SetNextWindowBgAlpha(ctx, 1.0)
  restore_window("main", FS * 70, FS * 40, true)
  -- minimum size: no button may be hidden or overlap another
  local pad = 8 * 2
  local min_w = Sidebar.width(ImGui, ctx) + 8
    + math.max(Actionbar.min_width(ImGui, ctx), Toolbar.min_width(ImGui, ctx), 300) + pad
  local min_h = ImGui.GetFrameHeightWithSpacing(ctx)            -- toolbar
    + math.max(Sidebar.height(ImGui, ctx), ImGui.GetTextLineHeightWithSpacing(ctx) * 6)
    + Actionbar.height(ImGui, ctx) + ImGui.GetFrameHeight(ctx) + pad + 8   -- + title bar
  ImGui.SetNextWindowSizeConstraints(ctx, min_w, min_h, 1e6, 1e6)
  local visible, open = ImGui.Begin(ctx, Frame.PAD .. Config.NAME .. "###lolol_launcher_main", true,
    ImGui.WindowFlags_NoScrollbar | ImGui.WindowFlags_NoScrollWithMouse | ImGui.WindowFlags_NoCollapse)
  if visible then
    Frame.decorate()
    remember_window("main")
    draw_main()
    ImGui.End(ctx)
  end
  Help.draw(ImGui, ctx)
  ImGui.PopStyleColor(ctx, n_opaque)
  Theme.pop()
  ImGui.PopStyleColor(ctx, n_pal)
  ImGui.PopFont(ctx)

  -- write the layout once the mouse is released (end of a move / resize)
  if layout_dirty and not ImGui.IsMouseDown(ctx, 0) then A.save(); layout_dirty = false end

  -- the list follows REAPER by itself: every 2 s, reload when the recent list changed
  local now = reaper.time_precise()
  if now - last_check > 2 then
    last_check = now
    if Model.tab == "recent" then
      local l = Recent.list()
      local same = #l == #Model.rows
      for i = 1, #l do if not same then break end; same = Model.rows[i].path == l[i] end
      if not same then Model.refresh() end
    end
  end

  if open and not want_close then reaper.defer(loop) end
end

---------------------------------------------------------------- entry

function App.run(script_dir)
  Startup.migrate()
  Storage.init(script_dir)
  local data = Storage.load()
  local function start()
    Model.init(data)
    Model.refresh()
    Help.dir = P.join(script_dir, "docs")
    create_context()
    reaper.atexit(A.save)
    reaper.defer(loop)
  end
  -- launched with REAPER: wait a little (REAPER may still be loading its project),
  -- then stay closed if a project is loaded
  if Startup.from_start() and data.settings.skip_if_project then
    local t0 = reaper.time_precise()
    local function wait()
      if reaper.time_precise() - t0 < 1.5 then return reaper.defer(wait) end
      if not Startup.project_loaded() then start() end
    end
    reaper.defer(wait)
  else
    start()
  end
end

return App
end

return true
