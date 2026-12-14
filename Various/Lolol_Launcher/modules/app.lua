-- app.lua : creates the ImGui context, owns the main loop, defines the
-- actions shared by buttons, context menus and keyboard shortcuts.

local ImGui    = require("imgui")("0.9")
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

local App = {}
local ctx, font
local want_close = false
local A = {}           -- actions

---------------------------------------------------------------- context / font

-- ImGui's own .ini is disabled: window position/size, column widths and
-- sort are saved by this script in state.lua (data.layout).
local function create_context()
  ctx  = ImGui.CreateContext(Config.EXT_KEY, ImGui.ConfigFlags_NoSavedSettings)
  font = ImGui.CreateFont("sans-serif", Config.FONT_SIZE)
  ImGui.Attach(ctx, font)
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

function A.set_tab(tab) Model.set_tab(tab) end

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

function A.toggle_grey()
  if Model.toggle_grey(Model.selected_rows()) then A.save() end
end

local function remove(rows)
  if #rows == 0 then return end
  local function go() if Model.remove(rows) then A.save() end end
  if Model.data.settings.confirm_remove then Dialogs.confirm_remove(rows, go) else go() end
end

function A.remove_missing()  remove(Model.missing_rows()) end
function A.undo()            if Model.undo() then A.save() end end
function A.redo()            if Model.redo() then A.save() end end
function A.refresh()         Model.refresh() end
function A.show_in_folder(row) P.show_in_folder(row.path) end
function A.toggle_settings() Settings.open = not Settings.open end
function A.help()            Help.open() end

---------------------------------------------------------------- keyboard

local function pressed(key) return ImGui.IsKeyPressed(ctx, key, false) end

local function shortcuts()
  if Dialogs.is_open() then return end
  if not ImGui.IsWindowFocused(ctx, ImGui.FocusedFlags_RootAndChildWindows) then return end
  local mods  = ImGui.GetKeyMods(ctx)
  local ctrl  = mods & ImGui.Mod_Ctrl  ~= 0
  local shift = mods & ImGui.Mod_Shift ~= 0
  local typing = ImGui.IsAnyItemActive(ctx)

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
  if pressed(ImGui.Key_F5) then A.refresh(); return end
  if ctrl and pressed(ImGui.Key_Tab) then
    A.set_tab(Model.tab == "recent" and "templates" or "recent"); return
  end
  if typing then return end

  if ctrl and pressed(ImGui.Key_A) then Model.select_all()
  elseif ctrl and shift and pressed(ImGui.Key_Z) then A.redo()
  elseif ctrl and pressed(ImGui.Key_Z) then A.undo()
  elseif ctrl and pressed(ImGui.Key_Y) then A.redo()
  elseif not ctrl and pressed(ImGui.Key_G) then A.toggle_grey()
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
  List.draw(ImGui, ctx, A, avail_h - top_h - Actionbar.height(ImGui, ctx))
  Actionbar.draw(ImGui, ctx, A)
  ImGui.EndGroup(ctx)
  Dialogs.draw(ImGui, ctx)
  shortcuts()
end

local function loop()
  local nc, nv = Theme.push(ImGui, ctx)
  ImGui.PushFont(ctx, font)
  restore_window("main", 920, 540, true)
  -- minimum size: no button may be hidden or overlap another
  local pad = 8 * 2
  local min_w = Sidebar.width(ImGui, ctx) + 8
    + math.max(Actionbar.min_width(ImGui, ctx), Toolbar.min_width(ImGui, ctx), 300) + pad
  local min_h = ImGui.GetFrameHeightWithSpacing(ctx)            -- toolbar
    + math.max(Sidebar.height(ImGui, ctx), ImGui.GetTextLineHeightWithSpacing(ctx) * 6)
    + Actionbar.height(ImGui, ctx) + ImGui.GetFrameHeight(ctx) + pad + 8   -- + title bar
  ImGui.SetNextWindowSizeConstraints(ctx, min_w, min_h, 1e6, 1e6)
  local visible, open = ImGui.Begin(ctx, Config.NAME .. "###lolol_launcher_main", true,
    ImGui.WindowFlags_NoCollapse)
  if visible then
    remember_window("main")
    draw_main()
    ImGui.End(ctx)
  end
  Settings.draw(ImGui, ctx, A, App)
  ImGui.PopFont(ctx)
  Theme.pop(ImGui, ctx, nc, nv)

  -- write the layout once the mouse is released (end of a move / resize)
  if layout_dirty and not ImGui.IsMouseDown(ctx, 0) then A.save(); layout_dirty = false end

  if open and not want_close then reaper.defer(loop) end
end

---------------------------------------------------------------- entry

function App.run(script_dir)
  local data = Storage.load()
  Model.init(data)
  Model.refresh()
  Help.dir = P.join(script_dir, "help")
  create_context()
  reaper.atexit(A.save)
  reaper.defer(loop)
end

return App
