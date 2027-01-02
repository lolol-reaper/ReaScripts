-- @description Lolol_Track Tags (beta)
-- @version 0.9.42
-- @author Laurent Lamy (lolol), based on spk77 Track Tags
-- @provides
--   resources/tt_uncollapse.png
--   resources/tt_collapse.png
--   resources/tt_minimize.png
--   resources/tt_settings.png
--   resources/tt_type_rule.png
--   resources/tt_type_selection.png
--   resources/tt_type_folder.png
--   docs/Lolol_Track Tags help.md
--   docs/Lolol_Track Tags help.pdf
--   lib/regex.lua
--   lib/matcher.lua
--   lib/theme.lua
--   lib/themes.lua
--   lib/look.lua
--   lib/slot_action.lua
--   lib/LICENSE-AutoColor.txt
--   [main] actions/*.lua
-- @changelog
--   0.9.42 (beta)
--   + Two more actions in the Action List: "Toggle ALL" and "Toggle MASTER" (= click on these
--     buttons, even when they are hidden). Search "track tags toggle". The bar must be open
--   0.9.41 (beta): everything new since 0.9.33
--   + Keyboard shortcuts for tags: 16 slots, two actions per slot in the Action List,
--     "Toggle tag slot" (= click on the tag) and "Scroll to tag slot" (= right-click, scroll only).
--     Choose the slot of a tag in the new Slot column of the Tags window, then search "tag slot" in
--     the Action List to give the action any shortcut. The bar must be open
--   + New look, shared with the other Lolol scripts: thin title bar, 14 color themes ("REAPER"
--     follows the REAPER theme), text size. Settings > Interface
--   + Bar background: REAPER theme (as before), Color theme (the one of the windows) or Own colour
--   + Settings is now a window, opened by the Settings button next to Help
--   + Menu button (three lines), or right-click on an empty place of the Tags window: Settings,
--     Help, Dock / Undock, Close
--   + Escape closes one thing at a time: the entry of a text, a menu, Settings or Help, the selection
--     of rows, then the Tags window (never when it is docked)
--   + Folder tag: choose the folder (the selected one is proposed first). "All folders" is still
--     there, with a confirmation
--   + Shown as on in the action list and toolbars while the bar is open; running it again closes it
--   + Linux: system window frame for the Tags and Help windows, so that they can go past the screen
--     edges (can be turned off in Settings > Interface)
--   + Help updated
--   Tags, projects, configurations and settings of the older versions are kept.
--   0.9.33 (beta)
--   + Launch with REAPER: block in Scripts/__startup.lua marked
--     "-- Lolol_Track Tags BEGIN / END", as in the other Lolol scripts (the old block is converted)
--   0.9.32 (beta)
--   + Settings > Behaviour: Launch with REAPER (a few lines in Scripts/__startup.lua)
--   + Settings > Display: Hidden tags opacity (Tags tab)
--   + Tags and Help windows in the Lolol look: orange dot in the title, orange band at the top,
--     orange selected tab, other tabs dimmed, column titles as in the other Lolol scripts
--   + Colour swatches: thin edge, so they stay visible on any background; the bar colour
--     swatch is the size of a tick box
--   + "Show in this list" aligned with its tick boxes
--   0.9.31 (beta)
--   + Tags window: ONE "Tags" tab for every tag and separator of the bar, in the bar order.
--     "Show in this list": Rule tags / Selection tags / Folder tags
--   + Add buttons: + Rule tag, + Selection tag, + Folder tags, + Separator (under the selected
--     row); "Remove selected" button (also the Delete key)
--   + Rows can be moved (drag the grip, manual sorting); the bar follows, and the reverse
--   + Several rows can be selected and edited together; row menu (right-click or ...):
--     select the tracks, duplicate, copy as selection tag, update, remove
--   + Name column: drawn like the tag in the bar; it keeps its width when the window is
--     resized (drag its edge to change it), only Pattern / Tracks follows the window
--   + Tracks of the selection and folder tags in a greyed field (set automatically)
--   + Colour column: a colour of its own for any tag, or back to the colour of its tracks
--   + Separators: a Visible box in the Tags window; "Remove all separators" removed from the
--     bar menu (select them in the Tags window and remove them there)
--   + Match modes: Contains / Glob / Regex
--   + Tag names on the left of the bar buttons (new default); Settings > Buttons > Tag text in
--     the bar: Left / Centred
--   + Menus: New tag > Rule tag... / Selection tag / Folder tags; tag menu: "Update from the
--     selected tracks", "Edit rule..."
--   + One undo history for the window and the bar (Undo / Redo, Ctrl+Z / Ctrl+Shift+Z)
--   + Default configuration (Settings > Configuration): its tags are given to every project
--     that has no tags yet
--   + Moving tags needs manual sorting: the bar no longer switches to it by itself
--   + Duplicates are named "DRUMS 2", "DRUMS 3"...
--   + Faster and lighter with many tags and tracks; unused code removed
--   # Fix: the + track button (and a tag) could stop answering clicks when a hidden folder tag
--     had been at the same place in the bar
-- @links
--   Forum thread https://forum.cockos.com/showthread.php?t=313385
--   Repository https://github.com/lolol-reaper/ReaScripts
--   Original spk77 Track Tags thread https://forum.cockos.com/showthread.php?t=203446
--   AutoColor by MaXyM https://michal-bartak.github.io/Reaper-AutoColor/
-- @donation Ko-fi https://ko-fi.com/laurentlamy
-- @about
--   # Lolol_Track Tags (beta)
--
--   Show and hide groups of tracks with tags, from a bar docked anywhere in REAPER.
--   Built for live use: fast, light, and it never leaves REAPER in a bad state.
--
--   ## Three kinds of tags
--
--   - Rule tags: tracks are tagged automatically by name, FX, instrument... (AutoColor-style rules).
--   - Selection tags: a fixed list of tracks, made from the selected tracks.
--   - Folder tags: a folder track and everything inside it, always up to date.
--
--   ## Main features
--
--   - Tags window (ReaImGui) to manage every tag, with an overview of tagged / untagged tracks.
--   - Keyboard shortcuts: 16 tag slots, with their own actions in the Action List.
--   - Several tags at once, keep only / exclude, separators, manual ordering, undo / redo.
--   - Configurations saved in the project and in .ttconf files.
--   - Windows and Linux (macOS untested).
--
--   ## Requirements
--
--   - SWS extension
--   - js_ReaScriptAPI
--   - ReaImGui 0.10 or newer
--
--   ## Credits
--
--   - spk77: original Track Tags script (based on Tracktion 6 track tags).
--   - Michal Bartak (MaXyM): AutoColor, matching engine and window theme (MIT license).
--
--   Full guide: Help button of the tags window (docs/Lolol_Track Tags help.pdf).
--
--   The script is free. If you find it useful, you can support it on Ko-fi:
--   https://ko-fi.com/laurentlamy

local script =  {
                  title = "Track Tags",
                  project_filename = "",
                  project_id = nil,
                  win_id = -1,
                  guid = ""
                }
script.os = reaper.GetOS()
script.dir = (select(2, reaper.get_action_context()) or ""):match("^(.*)[/\\]") or (reaper.GetResourcePath() .. "/Scripts")
package.path = script.dir .. "/lib/?.lua;" .. package.path
if not reaper.file_exists(script.dir .. "/lib/matcher.lua") then
  reaper.ShowMessageBox("The lib folder was not found:\n" .. script.dir .. "/lib\n\n"
    .. "Reinstall the script with ReaPack, or copy the whole script folder (with lib and resources).", "Lolol Track Tags", 0)
  return
end
script.is_windows = script.os:find("Win") ~= nil
script.is_mac = script.os:find("OSX") ~= nil or script.os:find("macOS") ~= nil
-- Verdana is usually missing on Linux: use DejaVu Sans there (the saved setting is not changed)
function tt_font(name)
  if name == "Verdana" and not script.is_windows and not script.is_mac then return "DejaVu Sans" end
  return name
end
script.is_linux = not script.is_windows and not script.is_mac

local real_PreventUIRefresh = reaper.PreventUIRefresh
local prevent_ui_depth = 0
reaper.PreventUIRefresh = function(n)
  prevent_ui_depth = prevent_ui_depth + n
  return real_PreventUIRefresh(n)
end

local resize_grip = { size = 14, active = false, min_w = 60, min_h = 40 }

local GUI = {
              dock = 0,
              x = 0,
              y = 0,
              w = 0,
              h = 0,
              win_x = 0,
              win_y = 0,
              win_w = 0,
              win_h = 0,
              bg_col_int = 3355443,
              bg_col_r = 0,
              bg_col_g = 0,
              bg_col_b = 0,
              drag = false,
              drag_start_offset = 10,
              focus_arrange_view = true,
              edit_box_has_focus = false

            }

if script.os == "OSX32" or script.os == "OSX64" then
  GUI.reaper_titlebar_h = 22+8
else
  GUI.reaper_titlebar_h = 0
end

GUI.elements =  {
                  buttons = {folder_type = {}, selection_type = {}},
                  extra_buttons = {}, edit_boxes = {}, frames = {}
                }

local Element = {}

local main_menu =  {
                quit = false,
                show_only_tagged_tracks = true,
                button_ordering = 1,
                use_track_color = true,
                show_closest_parent = false,
                auto_create_folder_tags = false,
                show_titlebar = false,
                show_search_box = true,
                show_folder_buttons = true,
                show_master_button = true,
                show_track_count = false,
                show_type_icons = true,
                tag_text_left = true,
                show_plus_button = true,
                bar_bg_custom = false,
                bar_bg_theme = false,
                bar_bg_color = 0x202020,
                keep_pinned_visible = true,
                hidden_alpha = 0.55,
                show_all_button = true,
                all_paused = false
              }

local mouse = {
                cap = 0,
                last_cap = 0,
                x = -1,
                y = -1,
                last_x = -1,
                last_y = -1,
                x_screen = -1,
                y_screen = -1,
                last_x_screen = -1,
                last_y_screen = -1,
                ctrl = false,
                shift = false,
                alt = false,

                lmb_down = false,
                lmb_down_time = 0,
                rmb_down = false,
                rmb_down_time = 0,
                lmb_up_time = 0,
                rmb_up_time = 0,
                moved = false,
                down = false,
                click_outside = false,

                ox = -1,
                oy = -1,
                ox_screen = -1,
                oy_screen = -1
              }

local gui_w, last_gui_w = -1, -1
local gui_h, last_gui_h = -1, -1
local char
local GetProjectStateChangeCount = reaper.GetProjectStateChangeCount
local curr_proj_id, curr_proj_file_name
local proj_change_count, last_proj_change_count = -1, -1
local first_selected_track = -1
local last_selected_track = -1

local default_values = {}
default_values.buttons =  {
                            font = "Verdana",
                            font_size = 14,

                            start_x = 8,
                            start_y = 8,
                            w = 80,
                            h = 1.2,
                            min_w = 48,
                            min_h = 14,
                            pad_x = 5,
                            pad_y = 5,
                            edge_radius = 30,
                            edge_thickness = 2,

                            off_bg_col_r = 112/255,
                            off_bg_col_g = 124/255,
                            off_bg_col_b = 137/255,
                            off_bg_col_a = 1,

                            on_bg_col_r = 255/255,
                            on_bg_col_g = 255/255,
                            on_bg_col_b = 26/255,
                            on_bg_col_a = 1
                          }

local properties = {}
properties.buttons = {}

local initial_track_visibility_states = {}

local abs = math.abs
local floor = math.floor
local max = math.max
local sqrt = math.sqrt
local string_len = string.len
local string_sub = string.sub
local reaper = reaper
local EnumProjects = reaper.EnumProjects
local screen_left, screen_top, screen_right, screen_bottom = reaper.my_getViewport(0, 0, 0, 0, 0, 0, 0, 0, true)

-- monitor-aware helpers
local function get_monitor_workarea_for_rect(x, y, w, h)
  x, y, w, h = x or 0, y or 0, w or 1, h or 1
  return reaper.my_getViewport(0, 0, 0, 0, x, y, x+w, y+h, true)
end

local function get_main_monitor_workarea()
  if reaper.JS_Window_GetRect then
    local hwnd = reaper.GetMainHwnd()
    if hwnd then
      local ok, l, t, r, b = reaper.JS_Window_GetRect(hwnd)
      if ok then
        return reaper.my_getViewport(0, 0, 0, 0, l, t, r, b, true)
      end
    end
  end
  return screen_left, screen_top, screen_right, screen_bottom
end

local function same_monitor_rect(l1, t1, r1, b1, l2, t2, r2, b2)
  return l1 == l2 and t1 == t2 and r1 == r2 and b1 == b2
end

local search_box = {}
local main_frame = {}

------------------------------------------------------------
------------------------------------------------------------
local Tracks = {}
------------------------------------------------------------

------------------------------------------------------------
function Tracks:get_name(track, default_name)
  if track then
    local retval, tr_name = reaper.GetSetMediaTrackInfo_String(track, "P_NAME", "", false)
    if retval then
      tr_name = tr_name ~= "" and tr_name or default_name or "Track " .. tostring(floor(reaper.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")))
    return tr_name
    end
  end
  return default_name or ""
end

------------------------------------------------------------
function Tracks:get_visibility_states()
  local t = {}
  for i=1, reaper.CountTracks(0) do
    local tr = reaper.GetTrack(0, i-1)
    if tr then
      local tr_guid = reaper.GetTrackGUID(tr)
      reaper.IsTrackVisible(tr, false)
      local show_in_tcp = reaper.GetMediaTrackInfo_Value(tr, "B_SHOWINTCP")
      local show_in_mcp = reaper.GetMediaTrackInfo_Value(tr, "B_SHOWINMIXER")
      t[#t+1] = {
                  tr_guid = tr_guid,
                  show_in_tcp = show_in_tcp,
                  show_in_mcp = show_in_mcp
                }

    end
  end
  return t
end

------------------------------------------------------------
function Tracks:restore_initial_visibility_states()
  local t = initial_track_visibility_states
  for i=1, #t do
    local tr = reaper.BR_GetMediaTrackByGUID(0, t[i].tr_guid)
    if reaper.ValidatePtr(tr, "MediaTrack*") then
      reaper.SetMediaTrackInfo_Value(tr, "B_SHOWINTCP", t[i].show_in_tcp)
      reaper.SetMediaTrackInfo_Value(tr, "B_SHOWINMIXER", t[i].show_in_mcp)
    end
  end
  reaper.TrackList_AdjustWindows(false)
end

------------------------------------------------------------
function Tracks:show_or_hide(track, show_in_TCP, show_in_MCP)

  show_in_TCP = show_in_TCP and 1 or 0
  show_in_MCP = show_in_MCP and 1 or 0
  reaper.SetMediaTrackInfo_Value(track, "B_SHOWINTCP", show_in_TCP)
  reaper.SetMediaTrackInfo_Value(track, "B_SHOWINMIXER", show_in_MCP)
end

------------------------------------PICKLE------------------------------------

local Pickle = { clone = function (t) local nt={}; for i, v in pairs(t) do nt[i]=v end return nt end }

function pickle(t)
  return Pickle:clone():pickle_(t)
end

function Pickle:pickle_(root)
  if type(root) ~= "table" then error("can only pickle tables, not ".. type(root).."s") end
  self._tableToRef = {}
  self._refToTable = {}
  local savecount = 0
  self:ref_(root)
  local s = ""

  while #self._refToTable > savecount do
    savecount = savecount + 1
    local t = self._refToTable[savecount]
    s = s.."{\n"

    for i, v in pairs(t) do
        s = string.format("%s[%s]=%s,\n", s, self:value_(i), self:value_(v))
    end
    s = s.."},\n"
  end

  return string.format("{%s}", s)
end

function Pickle:value_(v)
  local vtype = type(v)
  if     vtype == "string" then return string.format("%q", v)
  elseif vtype == "number" then return v
  elseif vtype == "boolean" then return tostring(v)
  elseif vtype == "table" then return "{"..self:ref_(v).."}"
  else error("pickle a "..type(v).." is not supported")
  end
end

function Pickle:ref_(t)
  local ref = self._tableToRef[t]
  if not ref then
    if t == self then error("can't pickle the pickle class") end
    table.insert(self._refToTable, t)
    ref = #self._refToTable
    self._tableToRef[t] = ref
  end
  return ref
end
----------------------------------------------
----------------------------------------------
function unpickle(s)
  if type(s) ~= "string" then error("can't unpickle a "..type(s)..", only strings") end
  local gentables = load("return "..s)
  local tables = gentables()
  for tnum = 1, #tables do
    local t = tables[tnum]
    local tcopy = {}; for i, v in pairs(t) do tcopy[i] = v end
    for i, v in pairs(tcopy) do
      local ni, nv
      if type(i) == "table" then ni = tables[i[1]] else ni = i end
      if type(v) == "table" then nv = tables[v[1]] else nv = v end
      t[i] = nil
      t[ni] = nv
    end
  end
  return tables[1]
end
-----------------------------------/PICKLE------------------------------------

------------------------------------------------------------
function shallow_copy(orig)
  local orig_type = type(orig)
  local copy
  if orig_type == 'table' then
    copy = {}
    for orig_key, orig_value in pairs(orig) do
      copy[orig_key] = orig_value
    end
  else
    copy = orig
  end
  return copy
end

------------------------------------------------------------

------------------------------------------------------------
function scroll_to_track(track_id, relative_y_pos, include_envelopes)
  relative_y_pos = relative_y_pos or 0
  local p = "I_WNDH"
  if not include_envelopes then
    p = "I_TCPH"
  end

  if main_menu.show_only_tagged_tracks then
    return
  end
  if not reaper.ValidatePtr(track_id, "MediaTrack*") then
    return
  end
  if not reaper.IsTrackVisible(track_id, true) then
    return false
  end
  local tcp_y = reaper.GetMediaTrackInfo_Value(track_id, "I_TCPY")
  local tcp_h = reaper.GetMediaTrackInfo_Value(track_id, p)
  local mcp_x = reaper.GetMediaTrackInfo_Value(track_id, "I_MCPX")
  local mcp_w = reaper.GetMediaTrackInfo_Value(track_id, "I_MCPW")

  local arrange_id = reaper.JS_Window_FindChildByID(reaper.GetMainHwnd(), 0x3E8)
  local ok, ar_vsb_position, ar_vsb_page, ar_vsb_min, ar_vsb_max, ar_vsb_trackPos = reaper.JS_Window_GetScrollInfo(arrange_id, "v")
  if ok then
    ok = reaper.JS_Window_SetScrollPos(arrange_id, "v", tcp_y + ar_vsb_position - floor(relative_y_pos*(ar_vsb_page-tcp_h) + 0.5))
  end

  local mixer_id, is_docked = reaper.BR_Win32_GetMixerHwnd()
  local mcp_id = reaper.JS_Window_FindChild(mixer_id, "", true)
  local ok, pos, page, min, max, trackPos = reaper.JS_Window_GetScrollInfo(mcp_id, "h")
  if ok then
    local relative_x_pos = relative_y_pos
    ok = reaper.JS_Window_SetScrollPos(mcp_id, "h", mcp_x + pos - floor(relative_x_pos*(page-mcp_w) + 0.5))
  end
end

------------------------------------------------------------
function setCursorContext()
  local selectedEnv = nil
  local lastCursorContext = reaper.GetCursorContext2(true)
  if lastCursorContext < 0 then
    lastCursorContext = 1
  elseif lastCursorContext == 2 then
    selectedEnv = reaper.GetSelectedEnvelope(0)
  end
  reaper.SetCursorContext(lastCursorContext, selectedEnv)
end

------------------------------------------------------------
function set_all_tracks_visible(visibility)
  visibility = visibility or 1
  reaper.PreventUIRefresh(1)
  for i=1, reaper.CountTracks(0) do
    local tr = reaper.GetTrack(0, i-1)
    if tr then
      reaper.SetMediaTrackInfo_Value(tr, "B_SHOWINTCP", visibility)
      reaper.SetMediaTrackInfo_Value(tr, "B_SHOWINMIXER", visibility)
    end
  end
  reaper.PreventUIRefresh(-1)
  reaper.TrackList_AdjustWindows(false)
end

------------------------------------------------------------
local function tag_first_track_index(t)
  local tr = t.tracks and t.tracks[1]
  if tr and reaper.ValidatePtr2(0, tr, "MediaTrack*") then
    return reaper.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER")
  end
  return math.huge
end

local function tag_order_by_track(a, b)
  local ia = tag_first_track_index(a)
  local ib = tag_first_track_index(b)
  if ia ~= ib then return ia < ib end
  local la, lb = string.lower(a.lbl or ""), string.lower(b.lbl or "")
  if la ~= lb then return la < lb end
  return tostring(a.id) < tostring(b.id)
end

local function tag_order_by_name(a, b)
  local la, lb = string.lower(a.lbl or ""), string.lower(b.lbl or "")
  if la ~= lb then return la < lb end
  return tostring(a.id) < tostring(b.id)
end

function sort_buttons()
  local order = ""
  if main_menu.button_ordering == 2 then
    order = "alphabetical"
  else
    order = "track index"
  end
  local btns = GUI.elements.buttons
  local f_btns = btns.folder_type
  local s_btns = btns.selection_type
  if #f_btns < 2 and #s_btns < 2 then
    return
  end

  if #f_btns > 1 then
    local tr
    for i=1, #f_btns do
      tr = f_btns[i].tracks[1]
      if not tr then
        break
      end
    end
    if tr then
      if order == "track index" then
        table.sort(f_btns, tag_order_by_track)
      elseif order == "alphabetical" then
        table.sort(f_btns, tag_order_by_name)
      end
    end
  end
  if #s_btns > 1 then
    local tags, others = {}, {}
    for i = 1, #s_btns do
      local b = s_btns[i]
      if b.type ~= "separator" and b.tracks and b.tracks[1] then
        tags[#tags+1] = b
      else
        others[#others+1] = b
      end
    end
    if order == "track index" then
      table.sort(tags, tag_order_by_track)
    elseif order == "alphabetical" then
      table.sort(tags, tag_order_by_name)
    end
    local n = 0
    for i = 1, #tags do n = n + 1; s_btns[n] = tags[i] end
    for i = 1, #others do n = n + 1; s_btns[n] = others[i] end
  end
end

------------------------------------------------------------
function update_visibility()
  local btns = GUI.elements.buttons
  local anchor, anchor_y = tcp_top_anchor()
  local scrolled_to_top = false
  reaper.PreventUIRefresh(1)
  if main_menu.show_only_tagged_tracks and not main_menu.all_paused then
    local on, req, ex = {}, {}, {}
    for _, v in pairs(btns) do
      for i = 1, #v do
        local b = v[i]
        if b.type ~= "separator" and not b.hidden then
          if b.toggle_state then on[#on + 1] = b
          elseif b.required then req[#req + 1] = b
          elseif b.excluded then ex[#ex + 1] = b end
        end
      end
    end
    local tr_count = reaper.CountTracks(0)
    if #on == 0 and #req == 0 and #ex == 0 then
      set_all_tracks_visible(1)
    else
      local show, parents = {}, {}
      if #on > 0 then
        reaper.CSurf_OnScroll(0, -100000)
        scrolled_to_top = true
        for _, b in ipairs(on) do
          for t = 1, #b.tracks do
            local tr = b.tracks[t]
            if reaper.ValidatePtr(tr, "MediaTrack*") then
              show[tr] = true
              if (main_menu.show_closest_parent and t == 1 and b.type == "folder parent")
                 or (b.type == "rule" and b.rule and b.rule.parent) then
                local par_tr = reaper.GetParentTrack(tr)
                if par_tr then parents[#parents + 1] = { tr, par_tr } end
              end
            end
          end
        end
      else
        for i = 0, tr_count - 1 do show[reaper.GetTrack(0, i)] = true end
      end
      for _, b in ipairs(req) do
        local keep = {}
        for _, tr in ipairs(b.tracks) do keep[tr] = true end
        for tr in pairs(show) do
          if not keep[tr] then show[tr] = nil end
        end
      end
      for _, pc in ipairs(parents) do
        if show[pc[1]] then show[pc[2]] = true end
      end
      if main_menu.keep_pinned_visible then
        for i = 0, tr_count - 1 do
          local tr = reaper.GetTrack(0, i)
          if reaper.GetMediaTrackInfo_Value(tr, "B_TCPPIN") == 1 then show[tr] = true end
        end
      end
      for _, b in ipairs(ex) do
        for _, tr in ipairs(b.tracks) do show[tr] = nil end
      end
      for i = 0, tr_count - 1 do
        local tr = reaper.GetTrack(0, i)
        local vis = show[tr] == true
        Tracks:show_or_hide(tr, vis, vis)
      end
      for i = 1, tr_count do
        local tr = reaper.GetTrack(0, i - 1)
        if reaper.GetMediaTrackInfo_Value(tr, "B_SHOWINTCP") == 0 then
          for j = 1, reaper.CountTrackMediaItems(tr) do
            local item = reaper.GetTrackMediaItem(tr, j - 1)
            if item and reaper.IsMediaItemSelected(item) then
              reaper.SetMediaItemSelected(item, false)
            end
          end
        end
      end
    end
  else
    set_all_tracks_visible(1)
  end
  reaper.PreventUIRefresh(-1)
  reaper.TrackList_AdjustWindows(false)
  tcp_restore_anchor(anchor, anchor_y)
  reaper.UpdateArrange()
end

function tcp_top_anchor()
  local ps = GUI.pending_scroll
  if ps and reaper.ValidatePtr(ps.tr, "MediaTrack*") then
    return ps.tr, ps.target
  end
  if GUI.view_anchor and reaper.ValidatePtr(GUI.view_anchor, "MediaTrack*") then
    return GUI.view_anchor, GUI.view_anchor_y
  end
  return tcp_scan_top()
end

PINNED_DIVIDER_PX = 10
local function tcp_is_pinned(tr)
  return reaper.GetMediaTrackInfo_Value(tr, "B_TCPPIN") == 1
end

function tcp_pinned_bottom()
  local bottom = 0
  for i = 0, reaper.CountTracks(0) - 1 do
    local tr = reaper.GetTrack(0, i)
    if tcp_is_pinned(tr) and reaper.IsTrackVisible(tr, false) then
      local yb = reaper.GetMediaTrackInfo_Value(tr, "I_TCPY") + reaper.GetMediaTrackInfo_Value(tr, "I_WNDH")
      if yb > bottom then bottom = yb end
    end
  end
  if bottom > 0 then bottom = bottom + PINNED_DIVIDER_PX end
  return bottom
end

function tcp_scan_top()
  local pb = tcp_pinned_bottom()
  local view_h = 0
  if reaper.JS_Window_FindChildByID then
    local arrange = reaper.JS_Window_FindChildByID(reaper.GetMainHwnd(), 0x3E8)
    local ok, _, page = reaper.JS_Window_GetScrollInfo(arrange, "v")
    if ok then view_h = page end
  end
  local first, first_y
  for i = 0, reaper.CountTracks(0) - 1 do
    local tr = reaper.GetTrack(0, i)
    if reaper.IsTrackVisible(tr, false) and not tcp_is_pinned(tr) then
      local y = reaper.GetMediaTrackInfo_Value(tr, "I_TCPY")
      local h = reaper.GetMediaTrackInfo_Value(tr, "I_WNDH")
      if y + h > pb then
        if view_h > 0 and y > view_h then break end
        if not first then first, first_y = tr, y - pb end
        if reaper.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH") ~= 1 then return tr, y - pb end
      end
    end
  end
  return first, first_y
end

function tcp_restore_anchor(tr, old_y)
  old_y = math.max(0, old_y or 0)
  if not tr or not reaper.ValidatePtr(tr, "MediaTrack*") then return end
  if not reaper.IsTrackVisible(tr, false) then
    local par = reaper.GetParentTrack(tr)
    while par and not reaper.IsTrackVisible(par, false) do par = reaper.GetParentTrack(par) end
    if par then tr = par end
  end
  if not reaper.IsTrackVisible(tr, false) then
    local idx = reaper.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER")
    tr = nil
    for i = idx, reaper.CountTracks(0) - 1 do
      local t = reaper.GetTrack(0, i)
      if reaper.IsTrackVisible(t, false) and not tcp_is_pinned(t) then tr = t; break end
    end
    if not tr then return end
  end
  GUI.pending_scroll = { tr = tr, target = old_y, cycles = 0, last_y = nil, still = 0 }
end

-- Called at each cycle of the main loop
function tag_scroll_to_first_track(btn)
  local best, best_idx
  for _, tr in ipairs(btn.tracks or {}) do
    if reaper.ValidatePtr(tr, "MediaTrack*") and reaper.IsTrackVisible(tr, false)
       and reaper.GetMediaTrackInfo_Value(tr, "B_TCPPIN") ~= 1 then
      local idx = reaper.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER")
      if not best_idx or idx < best_idx then best, best_idx = tr, idx end
    end
  end
  if not best then return end
  GUI.pending_scroll = { tr = best, target = 0, cycles = 0, last_y = nil, still = 0 }
end

-- Right click on a tag = scroll to its first shown track
function tag_reveal_and_scroll(btn)
  local any_shown = false
  for _, tr in ipairs(btn.tracks or {}) do
    if reaper.ValidatePtr(tr, "MediaTrack*") and reaper.IsTrackVisible(tr, false) then any_shown = true; break end
  end
  if not any_shown then
    GUI.flash = { btn = btn, t0 = reaper.time_precise(), hidden = true }
    return
  end
  GUI.flash = { btn = btn, t0 = reaper.time_precise(), hidden = false }
  tag_scroll_to_first_track(btn)
end

local function tcp_view_key()
  if not reaper.JS_Window_FindChildByID then return nil end
  GUI.arrange_hwnd = GUI.arrange_hwnd or reaper.JS_Window_FindChildByID(reaper.GetMainHwnd(), 0x3E8)
  local ok, pos, page = reaper.JS_Window_GetScrollInfo(GUI.arrange_hwnd, "v")
  if not ok then GUI.arrange_hwnd = nil; return nil end
  local a = GUI.view_anchor
  local ay = (a and reaper.ValidatePtr(a, "MediaTrack*")) and reaper.GetMediaTrackInfo_Value(a, "I_TCPY") or -1
  return pos .. "|" .. page .. "|" .. reaper.GetProjectStateChangeCount(0) .. "|" .. reaper.CountTracks(0) .. "|" .. ay
end

function process_pending_scroll()
  local ps = GUI.pending_scroll
  if not ps then
    if not (gfx.mouse_x >= 0 and gfx.mouse_y >= 0 and gfx.mouse_x < gfx.w and gfx.mouse_y < gfx.h) then
      GUI.view_anchor, GUI.view_key = nil, nil
      return
    end
    local key = tcp_view_key()
    if key and key == GUI.view_key and GUI.view_anchor then return end
    local a, ay = tcp_scan_top()
    GUI.view_anchor, GUI.view_anchor_y, GUI.view_key = a, ay, key
    return
  end
  GUI.view_anchor, GUI.view_key = nil, nil
  local tr = ps.tr
  ps.cycles = ps.cycles + 1
  if ps.cycles > 60 or not reaper.ValidatePtr(tr, "MediaTrack*") or not reaper.IsTrackVisible(tr, false) then
    GUI.pending_scroll = nil
    return
  end
  local y = reaper.GetMediaTrackInfo_Value(tr, "I_TCPY") - (ps.target or 0) - tcp_pinned_bottom()
  if math.abs(y) <= 2 then GUI.pending_scroll = nil; return end
  if ps.last_y == y then
    ps.still = ps.still + 1
    if ps.still >= 4 then GUI.pending_scroll = nil; return end
  else
    ps.still = 0
  end
  ps.last_y = y
  if ps.cycles == 1 and reaper.JS_Window_FindChildByID then
    local arrange = reaper.JS_Window_FindChildByID(reaper.GetMainHwnd(), 0x3E8)
    local ok, pos = reaper.JS_Window_GetScrollInfo(arrange, "v")
    if ok then
      reaper.JS_Window_SetScrollPos(arrange, "v", math.max(0, floor(pos + y + 0.5)))
      reaper.TrackList_AdjustWindows(false)
      return
    end
  end
  local steps = floor(math.abs(y) / 8 + 0.5)
  if steps < 1 then steps = 1 end
  if steps > 400 then steps = 400 end
  reaper.CSurf_OnScroll(0, y > 0 and steps or -steps)
end

------------------------------------------------------------

local TT_HELP_BASE = "/docs/Lolol_Track Tags help"
function open_documentation()
  local path = script.dir .. TT_HELP_BASE .. ".pdf"
  if not reaper.file_exists(path) then path = script.dir .. TT_HELP_BASE .. ".md" end
  if not reaper.file_exists(path) then
    reaper.ShowMessageBox("The help was not found:\n" .. script.dir .. TT_HELP_BASE .. ".pdf", "Lolol Track Tags", 0)
    return
  end
  if reaper.CF_ShellExecute then
    reaper.CF_ShellExecute(path)
  else
    reaper.ShowMessageBox("Open this file to read the documentation:\n" .. path, "Lolol Track Tags", 0)
  end
end

-- The version is written only in the header of this file
local tt_header_version = nil
function tt_version()
  if tt_header_version then return tt_header_version end
  tt_header_version = ""
  local path = select(2, reaper.get_action_context())
  local f = path and io.open(path, "rb")
  if f then
    for _ = 1, 40 do
      local line = f:read("*l")
      if not line then break end
      local v = line:match("^%-%-%s*@version%s+(%S+)")
      if v then tt_header_version = v break end
    end
    f:close()
  end
  return tt_header_version
end

------------------------------------------------------------
function show_main_menu(x, y)
  gfx.x, gfx.y = x or gfx.mouse_x, y or gfx.mouse_y
  local m = main_menu
  local tokens, items = {}, {}
  -- item: label, action, opts { checked, disabled, last (closes the submenu), sep (separator after) }
  local function item(label, fn, o)
    o = o or {}
    local flags = (o.last and "<" or "") .. (o.disabled and "#" or "") .. (o.checked and "!" or "")
    tokens[#tokens + 1] = flags .. label .. (o.sep and "|" or "")
    items[#items + 1] = fn
  end
  -- Submenu header (not an entry)
  local function sub(label, closes_parent)
    tokens[#tokens + 1] = ">" .. (closes_parent and "<" or "") .. label
  end
  local function toggle(key, after)
    return function() m[key] = not m[key]; if after then after() end; store_state() end
  end

  sub("New tag")
  item("Selection tag (from the selected tracks)", create_button_from_selection,
       { disabled = reaper.CountSelectedTracks(0) == 0 })
  local folders = tt_missing_folders()
  if #folders == 0 then
    item("Folder tag (every folder has its tag)", function() end, { disabled = true })
  else
    -- "|" and a first "#!<>" have a meaning for gfx.showmenu
    local function clean(name) return " " .. name:gsub("|", "/") end
    sub("Folder tag")
    for _, f in ipairs(folders) do
      if f.selected then item("Selected folder: " .. clean(f.name), function() create_folder_tag(f.tr) end) end
    end
    if items[#items] and tokens[#tokens]:find("^Selected folder") then tokens[#tokens] = tokens[#tokens] .. "|" end
    for k = 1, math.min(#folders, 60) do
      local f = folders[k]
      item(("   "):rep(f.depth) .. clean(f.name), function() create_folder_tag(f.tr) end, { sep = k == math.min(#folders, 60) })
    end
    item(("All folders (%d)..."):format(#folders), function() create_all_folder_tags(#folders) end, { last = true })
  end
  item("Rule tag...", rule_editor_new_rule, { last = true })
  item("Edit tags...", function() rule_editor_open(nil) end, { sep = true })

  local ul, rl = tt_undo_label(), tt_redo_label()
  item(ul and ("Undo tags: " .. ul) or "Undo tags", tt_undo, { disabled = not ul })
  item(rl and ("Redo tags: " .. rl) or "Redo tags", tt_redo, { disabled = not rl, sep = true })

  local docked = gfx.dock(-1) & 1 == 1
  item(docked and "Undock" or "Dock", function()
    local dock_state = gfx.dock(-1)
    if dock_state & 1 == 0 then gfx.dock(dock_state + 1) else gfx.dock(dock_state - 1) end
    GUI.dock = dock_state
    set_window_style(m.show_titlebar and "" or "WS_BORDER", true)
  end)
  item("Show title bar", toggle("show_titlebar", function()
    set_window_style(m.show_titlebar and "" or "WS_BORDER", true) end),
    { checked = m.show_titlebar, disabled = docked })
  item("Settings...", function() rule_editor_open_tab("settings") end)
  item("Help...", function()
    rule_editor_open(nil)
    if RuleEditor.open then RuleEditor.help_open = true end
  end, { sep = true })

  item("Close", function()
    rules_flush()
    gfx.quit()
    m.quit = true
  end, { sep = true })
  tokens[#tokens + 1] = "#Track Tags v." .. tt_version()
  items[#items + 1] = false

  local ret = gfx.showmenu(table.concat(tokens, "|"))
  local fn = items[ret]
  if fn then
    fn()
    store_state()
    store_btns()
  end
end

------------------------------------------------------------
-- Font 2 = smaller font, for separator titles
function update_small_font()
  local p = properties.buttons
  gfx.setfont(2, tt_font(p.font), math.max(9, floor((p.font_size or 14) * 0.78 + 0.5)))
  gfx.setfont(1)
end

------------------------------------------------------------
local function roundrect(x, y, w, h, r, fill, antialias)
  r = floor(r)
  local aa = antialias or 1
  if fill == 0 or false then
    gfx.roundrect(x, y, w, h, r, aa)

  else

    gfx.circle(x + r, y + r, r, 1, aa)
    gfx.circle(x + w - r, y + r, r, 1, aa)
    gfx.circle(x + w - r, y + h - r, r , 1, aa)
    gfx.circle(x + r, y + h - r, r, 1, aa)

    gfx.rect(x, y + r, r, h - r * 2)
    gfx.rect(x + w - r, y + r, r + 1, h - r * 2)

    gfx.rect(x + r, y, w - r * 2, h + 1)
  end

end

------------------------------------------------------------
function Element:new(x,y,w,h, r,g,b,a, lbl,fnt,fnt_sz, lbl_r, lbl_g, lbl_b, lbl_a, norm_val, toggle_state)
  local elm = {}
  elm.x, elm.y, elm.w, elm.h = x or 0, y or 0, w or 100, h or 20
  elm.r, elm.g, elm.b, elm.a = r or 1, g or 1, b or 1, a or 1
  elm.lbl, elm.fnt, elm.fnt_sz  = lbl or "label", fnt or "Verdana", fnt_sz or 14
  elm.lbl_r, elm.lbl_g, elm.lbl_b, elm.lbl_a = lbl_r or 0.5, lbl_g or 0.5, lbl_b or 0.5, lbl_a or 1
  elm.norm_val = norm_val
  elm.toggle_state = toggle_state or false
  elm.type = ""
  setmetatable(elm, self)
  self.__index = self
  return elm
end

------------------------------------------------------------
function extended(Child, Parent)
  setmetatable(Child,{__index = Parent})
end

------------------------------------------------------------
function Element:pointIN(p_x, p_y)
  return p_x >= self.x and p_x <= self.x + self.w and p_y >= self.y and p_y <= self.y + self.h
end

------------------------------------------------------------
function Element:mouseIN()
  if self.scroll_hidden then return false end
  return self:pointIN(mouse.x, mouse.y)
end

------------------------------------------------------------
function Element:mouseLmbRelease()
  return mouse.cap & 1 == 0 and mouse.last_cap & 1 == 1 and
  self:pointIN(mouse.x, mouse.y)
end

------------------------------------------------------------
function Element:mouseRmbRelease()
  return mouse.cap & 2 == 0 and mouse.last_cap & 2 == 2 and
  self:pointIN(mouse.x, mouse.y)
end

------------------------------------------------------------
local Frame = {}
extended(Frame, Element)
local Frames = {}
------------------------------------------------------------

function Frames:create_new()
  local frames = GUI.elements.frames
  local f = Frame:new(
                          0,
                          0,
                          gfx.w,
                          gfx.h,
                          0.5,
                          0.5,
                          0.5,
                          1.0,
                          "Frame",
                          "Verdana",
                          14,
                          1,
                          1,
                          1,
                          1,
                          0,
                          false
                        )

  f.is_focused = false
  f.lbl_w, f.lbl_h = gfx.measurestr(f.lbl)

  f.onLmbRelease =  function()
                      if not f.is_focused then
                        f.is_focused = true
                      end
                    end

  f.onRmbRelease =  function(index)
                    end

  f.id = reaper.genGuid()
  frames[#frames+1] = f
  return f
end

------------------------------------------------------------
function Frame:handle_mouse_events(frame_index)
  if self:mouseLmbRelease() then
    self.onLmbRelease()

  elseif self:mouseRmbRelease() then
    self.onRmbRelease(frame_index)
  end
end

------------------------------------------------------------
local Button = {}
extended(Button, Element)
------------------------------------------------------------
function Button:set_lbl_color(r,g,b,a)
  self.lbl_r = r or 1
  self.lbl_g = g or 1
  self.lbl_b = b or 1
  self.lbl_a = a or 1
end

------------------------------------------------------------
function Button:set_color(r,g,b,a)
  self.r = r or 1
  self.g = g or 1
  self.b = b or 1
  self.a = a or 1
end

------------------------------------------------------------
function Button:set_to_default_color()
  local d = default_values.buttons
  if self.toggle_state then
    if TAG_TYPE_ICONS and TAG_TYPE_ICONS[self.type] then
      self:set_color(0.78, 0.79, 0.80, 1)
    else
      self:set_color(d.on_bg_col_r, d.on_bg_col_g, d.on_bg_col_b, d.on_bg_col_a)
    end
    self:set_lbl_color(0,0,0,1)
  else
    self:set_color(d.off_bg_col_r, d.off_bg_col_g, d.off_bg_col_b, d.off_bg_col_a)
    self:set_lbl_color(1,1,1,1)
  end
end

------------------------------------------------------------
-- label: white when off
function Button:set_lbl_for_bg()
  local r, g, b = self.r * 255, self.g * 255, self.b * 255
  if self.toggle_state and sqrt(0.241*r*r + 0.691*g*g + 0.068*b*b) >= 146.8 then
    self:set_lbl_color(0, 0, 0, 1)
  else
    self:set_lbl_color(1, 1, 1, 1)
  end
end

function Button:set_color_to_track_color()
  local custom = (self.type == "rule" and self.rule and self.rule.color) or self.custom_color
  if custom then
    self.r, self.g, self.b = ((custom >> 16) & 255) / 255, ((custom >> 8) & 255) / 255, (custom & 255) / 255
    self:set_lbl_for_bg()
    return
  end
  local tr = self.tracks[1]
  if self.type == "rule" then
    for i = 1, #self.tracks do
      local t = self.tracks[i]
      if reaper.ValidatePtr(t, "MediaTrack*") and reaper.GetTrackColor(t) ~= 0 then
        tr = t
        break
      end
    end
  end
  if not reaper.ValidatePtr(tr, "MediaTrack*") then
    if self.type == "rule" then self:set_to_default_color() end
    return
  end

  if not main_menu.use_track_color or not tr then
    self:set_to_default_color()
  else
    local tr_color = reaper.GetTrackColor(tr)
    if tr_color == 0 then
      self:set_to_default_color()
    else
      self.r, self.g, self.b = color_int_to_rgb(tr_color)
      self:set_lbl_for_bg()
    end
  end
end

------------------------------------------------------------
function update_buttons_color()
  local btns = GUI.elements.buttons
  for k, v in pairs(btns) do
    for i=1, #v do
      local btn = v[i]
      btn:set_color_to_track_color()
    end
  end
end

------------------------------------------------------------
function tt_theme_bg_native()
  local ok, c = pcall(reaper.GetThemeColor, "col_main_bg2", 0)
  if ok and type(c) == "number" and c >= 0 then return c end
  return 3355443
end

-- Bar background = REAPER theme, color theme of the windows, or the user's colour (Settings > Display)
function tt_apply_bar_bg()
  if main_menu.bar_bg_custom then
    local c = tonumber(main_menu.bar_bg_color) or 0x202020
    GUI.bg_col_int = reaper.ColorToNative((c >> 16) & 255, (c >> 8) & 255, c & 255)
  elseif main_menu.bar_bg_theme then
    local id = reaper.GetExtState("lolo_TrackTags", "theme")
    local c = require("themes").get(id ~= "" and id or "tracktags").bg
    GUI.bg_col_int = reaper.ColorToNative((c >> 16) & 255, (c >> 8) & 255, c & 255)
  else
    GUI.bg_col_int = tt_theme_bg_native()
  end
  local r, g, b = reaper.ColorFromNative(GUI.bg_col_int)
  gfx.clear = r + g * 256 + b * 65536
  GUI.bg_col_r, GUI.bg_col_g, GUI.bg_col_b = r / 255, g / 255, b / 255
end

function color_int_to_rgb(color_int)
  local r,g,b = reaper.ColorFromNative(color_int)
  r = r/255
  g = g/255
  b = b/255
  return r, g, b
end

------------------------------------------------------------
function update_all_buttons_w()
  local btns = GUI.elements.buttons
  for _,v in pairs(btns) do
    for i=1, #v do
      local b = v[i]
      b:update_lbl_size()
      b.w = properties.buttons.w
      if properties.buttons.h < 1 then properties.buttons.h = 1
      elseif properties.buttons.h > 3 then properties.buttons.h = 3 end
      b.h = floor(b.lbl_h*properties.buttons.h+0.5)
    end
  end
  local btn_create_new = GUI.elements.extra_buttons[1]
  btn_create_new:update_lbl_size()
  btn_create_new:update_w_by_lbl_w()
end

------------------------------------------------------------
function tag_set_excluded(btn, on)
  btn.excluded = on and true or false
  if btn.excluded then btn.toggle_state, btn.required = false, false end
  btn:set_color_to_track_color()
end

-- "keep only" (Alt+click): only the shown tracks that are also in this tag
function tag_set_required(btn, on)
  btn.required = on and true or false
  if btn.required then btn.toggle_state, btn.excluded = false, false end
  btn:set_color_to_track_color()
end

function clear_all_exclusions()
  for _, v in pairs(GUI.elements.buttons) do
    for i = 1, #v do v[i].excluded, v[i].required = false, false end
  end
end

------------------------------------------------------------
function Button:set_other_buttons_off(btn_index)
  local btns = GUI.elements.buttons
  local is_other_buttons_active = false
  for _,v in pairs(btns) do
    for i=1, #v do
      local b = v[i]
      if v ~= self then
        if not is_other_buttons_active and b.toggle_state then
          is_other_buttons_active = true
        end
        if b.toggle_state then
          b.toggle_state = false
          b:set_color_to_track_color()
        end

      end
    end
  end
  if is_other_buttons_active then
    self.toggle_state = true
  end
end

------------------------------------------------------------

------------------------------------------------------------
function validate_track_guids(guid_table)
  guid_table = guid_table or {}
  local track_ids = {}
  local new_index = 1
  local n = #guid_table
  for old_index = 1, n do
    local guid = guid_table[old_index]
    local tr = reaper.BR_GetMediaTrackByGUID(0, guid)
    if reaper.ValidatePtr(tr, "MediaTrack*") then
      track_ids[#track_ids + 1] = tr
      if old_index ~= new_index then
        guid_table[new_index] = guid_table[old_index]
        guid_table[old_index] = nil
      end
      new_index = new_index + 1
    else
      guid_table[old_index] = nil
    end
  end
  return guid_table, track_ids
end

------------------------------------------------------------
function Button:validate_track_guids()
  self.track_guids, self.tracks = validate_track_guids(self.track_guids)
end

------------------------------------------------------------
function Button:update_lbl_size()
  if self.type == "separator" then
    if (self.lbl or "") ~= "" then
      gfx.setfont(2)
      self.lbl_w = gfx.measurestr(self.lbl:upper()) + 12
      self.lbl_h = gfx.texth
      gfx.setfont(1)
      return
    end
    self.lbl_w = 12
    self.lbl_h = properties.buttons.min_h
    return
  end
  local w, h = gfx.measurestr(self.lbl)
  self.lbl_w = w
  if w < properties.buttons.min_w then
    self.lbl_w = properties.buttons.min_w
  end
  self.lbl_h = h
  if h < properties.buttons.min_h then
    self.lbl_h = properties.buttons.min_h
  end
end

------------------------------------------------------------
function Button:update_w_by_lbl_w(min_w, max_w)
  if self.type == "separator" then
    if (self.lbl or "") ~= "" then
      self.w = self.lbl_w or 40
      self.h = (self.lbl_h or 12) + 6
      return
    end
    self.w = 12
    self.h = floor(properties.buttons.min_h * properties.buttons.h + 0.5)
    return
  end
  self.w = properties.buttons.w
  if properties.buttons.h < 1 then properties.buttons.h = 1
  elseif properties.buttons.h > 3 then properties.buttons.h = 3 end
  self.h = floor(self.lbl_h*properties.buttons.h+0.5)
end

------------------------------------------------------------
TAG_TYPE_ICONS = {
  ["rule"]          = { { "quad", 6.8, -5, 0.9, 1.1, 4.5, 1.1, 5.5, -1.3 },
                        { "quad", 4.5, 1.1, 3.2, 5, 9.1, -1.3, 5.5, -1.3 } },
  ["selection"]     = { { "tri", 1.5, -5, 1.5, 3.4, 7.8, 0.9 },
                        { "quad", 3.5, 1.6, 5.0, 4.9, 6.6, 4.2, 5.1, 1.0 } },
  ["folder parent"] = { { "rect", 0.5, -3.8, 4.2, -2.4 }, { "rect", 0.5, -2.8, 9.3, 3.8 } },
}

function draw_tag_type_icon(kind, x, cy, sz)
  local shapes = TAG_TYPE_ICONS[kind]
  if not shapes then return end
  local u = sz / 10
  for _, sh in ipairs(shapes) do
    if sh[1] == "rect" then
      gfx.rect(floor(x + sh[2] * u + 0.5), floor(cy + sh[3] * u + 0.5),
               max(1, floor((sh[4] - sh[2]) * u + 0.5)), max(1, floor((sh[5] - sh[3]) * u + 0.5)), 1)
    else
      local pts = {}
      for i = 2, #sh, 2 do pts[#pts + 1] = x + sh[i] * u; pts[#pts + 1] = cy + sh[i + 1] * u end
      gfx.triangle(table.unpack(pts))
    end
  end
end

local TT_ICO_CACHE, TT_ICO_FIRST, TT_ICO_LAST, TT_ICO_TMP = {}, 900, 1018, 1019
local tt_ico_next = TT_ICO_FIRST
local function tt_clear_img(slot, w, h, r, g, b)
  gfx.setimgdim(slot, -1, -1)
  gfx.setimgdim(slot, w, h)
  gfx.dest = slot
  gfx.muladdrect(0, 0, w, h, 0, 0, 0, 0, r or 0, g or 0, b or 0, 0)
end

function draw_tag_type_icon_smooth(kind, x, cy, sz, r, g, b, a)
  if not TAG_TYPE_ICONS[kind] or sz < 4 then return end
  local key = kind .. "|" .. floor(r * 255) .. "|" .. floor(g * 255) .. "|" .. floor(b * 255) .. "|" .. sz
  local slot = TT_ICO_CACHE[key]
  if not slot then
    if tt_ico_next > TT_ICO_LAST then TT_ICO_CACHE, tt_ico_next = {}, TT_ICO_FIRST end
    slot = tt_ico_next
    tt_ico_next = tt_ico_next + 1
    local old_dest, old_mode = gfx.dest, gfx.mode
    local big, half = sz * 4, sz * 2
    tt_clear_img(TT_ICO_TMP, big, big, r, g, b)
    gfx.mode = 0
    gfx.set(r, g, b, 1)
    draw_tag_type_icon(kind, 0, big * 0.5, big)
    tt_clear_img(slot, half, half, r, g, b)
    gfx.a = 1
    gfx.blit(TT_ICO_TMP, 1, 0, 0, 0, big, big, 0, 0, half, half)
    gfx.dest, gfx.mode = old_dest, old_mode
    TT_ICO_CACHE[key] = slot
  end
  gfx.a = a or 1
  gfx.blit(slot, 1, 0, 0, 0, sz * 2, sz * 2, floor(x + 0.5), floor(cy - sz * 0.5 + 0.5), sz, sz)
end

function fill_roundrect_rows(x, y, w, h, r, left, right)
  x, y, w, h = floor(x + 0.5), floor(y + 0.5), floor(w + 0.5), floor(h + 0.5)
  r = math.min(floor(r + 0.5), floor(h * 0.5), floor(w * 0.5))
  for i = 0, h - 1 do
    local inset = 0
    if r > 0 then
      local d = (i < r) and (r - i - 0.5) or ((i >= h - r) and (i - (h - r) + 0.5) or nil)
      if d then inset = floor(r - math.sqrt(math.max(0, r * r - d * d)) + 0.5) end
    end
    local l = left and inset or 0
    local rr = right and inset or 0
    if w - l - rr > 0 then gfx.rect(x + l, y + i, w - l - rr, 1, 1) end
  end
end

function Button:draw_lbl()
  local x, y, w, h = self.x, self.y, self.w, self.h
  local pad_r = 4
  if main_menu.show_track_count and self ~= GUI.elements.extra_buttons[1] then
    local nt = #(self.tracks or {})
    if self.count_cc ~= proj_change_count or self.count_nt ~= nt then
      local n = 0
      for i = 1, nt do
        if reaper.ValidatePtr(self.tracks[i], "MediaTrack*") then n = n + 1 end
      end
      self.count_n, self.count_cc, self.count_nt = n, proj_change_count, nt
    end
    local n = self.count_n or 0
    gfx.setfont(2)
    local ns = tostring(n)
    local nw = gfx.measurestr(ns)
    gfx.set(self.lbl_r, self.lbl_g, self.lbl_b, 0.55)
    local et = properties.buttons.edge_thickness or 1
    local rad = properties.buttons.edge_radius / 100 * 0.5 * h
    local inset = 4 + et + floor(rad * 0.35 + 0.5)
    gfx.x, gfx.y = x + w - nw - inset, y + floor((h - gfx.texth) * 0.5 + 0.5)
    gfx.drawstr(ns)
    gfx.setfont(1)
    pad_r = nw + inset + 3
  end
  local pad_l = 4
  local band = false
  if main_menu.show_type_icons ~= false and TAG_TYPE_ICONS[self.type]
     and self ~= GUI.elements.extra_buttons[1] then
    local isz = max(6, floor(gfx.texth * 0.8 + 0.5))
    local ps = max(isz, floor(h * 0.64 + 0.5))
    local px, py = x + 4, floor(y + (h - ps) * 0.5 + 0.5)
    if self.toggle_state then
      draw_tag_type_icon_smooth(self.type, px + floor((ps - isz) * 0.5), y + h * 0.5, isz, 0.11, 0.12, 0.13, 0.9)
    else
      local bw = ps + 6
      local rad = floor(properties.buttons.edge_radius / 100 * 0.5 * h)
      gfx.set(self.r, self.g, self.b, 1)
      fill_roundrect_rows(x, y, bw, h, rad, true, false)
      local lum = 0.299 * self.r + 0.587 * self.g + 0.114 * self.b
      local ic = lum > 0.67 and 0.10 or 0.96
      draw_tag_type_icon_smooth(self.type, x + floor((bw - isz) * 0.5), y + h * 0.5, isz, ic, ic, ic, 1)
    end
    pad_l = 4 + ps + 4
    band = true
  end
  gfx.set(self.lbl_r, self.lbl_g, self.lbl_b, self.lbl_a)
  local tw = gfx.measurestr(self.lbl)
  gfx.y = y
  if main_menu.tag_text_left then
    -- Settings > Buttons > Tag text: Left
    local et = properties.buttons.edge_thickness or 1
    local rad = properties.buttons.edge_radius / 100 * 0.5 * h
    local lx = band and (pad_l + 2) or (4 + et + floor(rad * 0.3 + 0.5))
    gfx.x = x + lx
    gfx.drawstr(self.lbl, 0|4, x+w-pad_r, y+h)
  elseif (w - tw) * 0.5 >= math.max(pad_l, pad_r) then
    gfx.x = x
    gfx.drawstr(self.lbl, 1|4, x+w, y+h)
  elseif tw <= w - pad_l - pad_r then
    gfx.x = x + pad_l
    gfx.drawstr(self.lbl, 1|4, x+w-pad_r, y+h)
  else
    gfx.x = x + pad_l
    gfx.drawstr(self.lbl, 0|4, x+w-pad_r, y+h)
  end
end

------------------------------------------------------------
SEP_TITLE_NUDGE = -1

local TT_TXT_CACHE, TT_TXT_FIRST, TT_TXT_LAST = {}, 850, 899
local tt_txt_next = TT_TXT_FIRST
local function draw_text_smooth(txt, size, x, y, r, g, b)
  local bgr, bgg, bgb = GUI.bg_col_r or 0, GUI.bg_col_g or 0, GUI.bg_col_b or 0
  local key = txt .. "|" .. size .. "|" .. floor(r * 255) .. floor(g * 255) .. floor(b * 255)
           .. "|" .. floor(bgr * 255) .. floor(bgg * 255) .. floor(bgb * 255)
  local c = TT_TXT_CACHE[key]
  if not c then
    if tt_txt_next > TT_TXT_LAST then TT_TXT_CACHE, tt_txt_next = {}, TT_TXT_FIRST end
    local slot = tt_txt_next
    tt_txt_next = tt_txt_next + 1
    local old_dest, old_mode = gfx.dest, gfx.mode
    gfx.setfont(3, tt_font(properties.buttons.font), size * 2)
    local tw, th = gfx.measurestr(txt)
    tw, th = floor(tw + 4) // 2 * 2 + 2, floor(th + 2) // 2 * 2
    gfx.setimgdim(slot, -1, -1)
    gfx.setimgdim(slot, tw, th)
    gfx.dest = slot
    gfx.mode = 0
    gfx.set(bgr, bgg, bgb, 1)
    gfx.rect(0, 0, tw, th, 1)
    gfx.set(r, g, b, 1)
    gfx.x, gfx.y = 2, 1
    gfx.drawstr(txt)
    gfx.dest, gfx.mode = old_dest, old_mode
    c = { slot = slot, w = tw, h = th }
    TT_TXT_CACHE[key] = c
  end
  gfx.a = 1
  gfx.blit(c.slot, 1, 0, 0, 0, c.w, c.h, floor(x - 1 + 0.5), floor(y + 0.5), c.w // 2, c.h // 2)
end

function Button:draw(index)
  local x,y,w,h  = self.x, self.y, self.w, self.h
  if self.scroll_hidden then return x,y,w,h end
  if self.hidden and self.type ~= "separator" then
    return x,y,w,h
  end

  if self.type == "separator" then
    if not self.hidden and (self.lbl or "") ~= "" then
      gfx.setfont(2)
      local txt = self.lbl:upper()
      local a = self:mouseIN() and 1 or 0.9
      gfx.set(0.78, 0.80, 0.82, a)
      gfx.x = x + 2
      gfx.y = y + floor((h - gfx.texth) * 0.5 + gfx.texth * 0.12 + 0.5) + max(1, floor(gfx.texth * 0.25 + 0.5)) + SEP_TITLE_NUDGE
      local small = math.max(9, floor((properties.buttons.font_size or 14) * 0.78 + 0.5))
      local lv = a >= 1 and 0.86 or 0.78
      draw_text_smooth(txt, small, gfx.x, gfx.y, lv, lv + 0.02, lv + 0.04)
      gfx.setfont(1)
      return x,y,w,h
    end
    if self.hidden or not self:mouseIN() then
      return x,y,w,h
    end
    gfx.set(0.65, 0.65, 0.65, 0.35)
    local cy = floor(y + h * 0.5 + 0.5)
    gfx.line(x + 2, cy, x + w - 2, cy)
    return x,y,w,h
  end

  if self.type == "master action" or self.type == "folder action" or self.type == "all action" then
    local rr = properties.buttons.edge_radius/100*0.5*h
    local c = self:mouseIN() and 0.30 or 0.24
    gfx.set(c, c + 0.02, c + 0.03, 1)
    roundrect(x, y, w, h, rr, 1)
    if self.type == "master action" or self.type == "all action" then
      local tw = gfx.measurestr(self.lbl)
      local d = max(5, floor(gfx.texth * 0.45))
      local sx = floor(x + (w - (d + 6 + tw)) * 0.5)
      if self.toggle_state then gfx.set(0.95, 0.83, 0.23, 1) else gfx.set(0.42, 0.45, 0.48, 1) end
      gfx.circle(sx + d * 0.5, y + h * 0.5, d * 0.5, 1, 1)
      gfx.set(0.81, 0.83, 0.84, 1)
      gfx.x, gfx.y = sx + d + 6, y + floor((h - gfx.texth) * 0.5)
      gfx.drawstr(self.lbl)
      if self.type == "all action" and main_menu.show_track_count then
        local ns = tostring(reaper.CountTracks(0))
        gfx.setfont(2)
        local nw = gfx.measurestr(ns)
        gfx.set(0.81, 0.83, 0.84, 0.55)
        gfx.x, gfx.y = x + w - nw - 6, y + floor((h - gfx.texth) * 0.5 + 0.5)
        gfx.drawstr(ns)
        gfx.setfont(1)
      end
    else
      self.lbl_r, self.lbl_g, self.lbl_b = 0.81, 0.83, 0.84
      draw_folder_action_icon(self)
    end
    return x,y,w,h
  end

  local edge_thickness = properties.buttons.edge_thickness
  local radius = properties.buttons.edge_radius/100*0.5*h
  local r, g, b, a = self.r, self.g, self.b, self.a
  gfx.set(r,g,b,a)
  if self == GUI.elements.extra_buttons[1] then
    if self:mouseIN() then
      self.a = 0.6
      self.lbl_a = 0.6
    else
      self.a = 0.4
      self.lbl_a = 0.4
    end
    roundrect(x,y,w,h,radius,0)
    self:draw_lbl()
    return
  end

  roundrect(x,y,w,h,radius,1)
  if not self.toggle_state then
    local r = GUI.bg_col_r
    local g = GUI.bg_col_g
    local b = GUI.bg_col_b
    gfx.set(r,g,b)
    radius = radius - edge_thickness
    if radius < 0 then
      radius = 0
    end
    roundrect(x+edge_thickness,y+edge_thickness,w-2*edge_thickness,h-2*edge_thickness,radius,1)
  end
  if self:mouseIN() and not (GUI.drag_order and GUI.drag_order.active) then
    gfx.set(1, 1, 1, 0.09)
    fill_roundrect_rows(x, y, w, h, properties.buttons.edge_radius/100*0.5*h, true, true)
  end
  self:draw_lbl()
  local fl = GUI.flash
  if fl and fl.btn == self then
    local t = reaper.time_precise() - fl.t0
    if t < (fl.hidden and 0.9 or 0.3) then
      if floor(t / 0.15) % 2 == 0 then
        gfx.set(1, 1, 1, 0.35)
        fill_roundrect_rows(x, y, w, h, properties.buttons.edge_radius/100*0.5*h, true, true)
      end
    end
  end
  if self.required then
    local et = properties.buttons.edge_thickness
    local rr = properties.buttons.edge_radius/100*0.5*h
    gfx.set(0.3, 0.85, 0.4, 1)
    for i = 0, et - 1 do roundrect(x + i, y + i, w - 2*i, h - 2*i, max(0, rr - i), 0) end
  end
  if self.excluded then
    local et = properties.buttons.edge_thickness
    local rr = properties.buttons.edge_radius/100*0.5*h
    gfx.set(0.92, 0.22, 0.22, 1)
    for i = 0, et - 1 do roundrect(x + i, y + i, w - 2*i, h - 2*i, max(0, rr - i), 0) end
    local tw = math.min(gfx.measurestr(self.lbl), w - 8)
    local lx = floor(x + (w - tw) * 0.5)
    local cy = floor(y + h * 0.5)
    gfx.line(lx, cy, lx + tw, cy)
    gfx.line(lx, cy + 1, lx + tw, cy + 1)
  end
  if main_menu.all_paused and self ~= GUI.elements.extra_buttons[1] then
    gfx.set(GUI.bg_col_r, GUI.bg_col_g, GUI.bg_col_b, ALL_DIM)
    gfx.rect(x, y, w, h, 1)
  end
  return x,y,w,h
end

------------------------------------------------------------
local move_manual_tag

function select_tag_range(from_btn, to_btn)
  local list = GUI.visual_order or {}
  local i1, i2
  for i = 1, #list do
    if list[i] == from_btn then i1 = i end
    if list[i] == to_btn then i2 = i end
  end
  if not i1 or not i2 then return false end
  if i1 > i2 then i1, i2 = i2, i1 end
  for i = 1, #list do
    local b = list[i]
    local on = i >= i1 and i <= i2
    if b.toggle_state ~= on then
      b.toggle_state = on
      b:set_color_to_track_color()
    end
  end
  return true
end

-- The on / off part of a left click (add: Ctrl, keeps the other tags on)
function Button:toggle_from_click(add, was_paused)
  if was_paused and self.toggle_state and not add then self.toggle_state = false end
  self.toggle_state = not self.toggle_state
  if not add then
    self:set_other_buttons_off()
    clear_all_exclusions()
  end
  if self.toggle_state then self.excluded, self.required = false, false end
  self:set_color_to_track_color()
  GUI.range_anchor = self
  GUI.scroll_after_click = self.toggle_state and not add
end

------------------------------------------------------------
-- Tag slots: the actions of the Action List (actions/*.lua, lib/slot_action.lua) leave a
-- request in the ExtState, the bar reads it here. One tag per slot.
TT_SLOT_COUNT = 16
TT_SLOT_MAX_AGE = 2000 -- ms: an older request (bar closed or busy) is ignored

function tag_in_slot(slot)
  for _, list in pairs(GUI.elements.buttons) do
    for _, b in ipairs(list) do
      if b.slot == slot and not b.removed then return b end
    end
  end
end

-- A slot read from the project or a file: valid and still free, or nil
function tag_free_slot(v)
  v = math.tointeger(tonumber(v))
  if v and v >= 1 and v <= TT_SLOT_COUNT and not tag_in_slot(v) then return v end
end

function tag_slot_run(mode, slot)
  -- "Toggle ALL" and "Toggle MASTER": same as a click on the button, shown or not
  local button = mode == "all" and GUI.elements.all_button or mode == "master" and GUI.elements.master_button
  if button then button.onLmbRelease() return end
  local b = tag_in_slot(slot)
  if not b or b.hidden or b.visible == false then return end
  if mode == "scroll" then
    tag_reveal_and_scroll(b)
    return
  end
  local was_paused = main_menu.all_paused
  end_all_pause()
  if main_menu.show_only_tagged_tracks then
    b:toggle_from_click(false, was_paused)
  elseif b.tracks[1] then
    scroll_to_track(b.tracks[1])
  end
  update_visibility()
  if GUI.scroll_after_click then tag_scroll_to_first_track(b) end
  GUI.scroll_after_click = false
  store_btns()
end

function process_slot_requests()
  local req = reaper.GetExtState("lolo_TrackTags", "slot_request")
  if req == "" then return end
  reaper.DeleteExtState("lolo_TrackTags", "slot_request", false)
  local now = reaper.time_precise() * 1000
  for mode, slot, t in req:gmatch("(%a+) (%d+) (%d+);") do
    if now - tonumber(t) < TT_SLOT_MAX_AGE then tag_slot_run(mode, tonumber(slot)) end
  end
end

------------------------------------------------------------
function Button:handle_mouse_events(btn_index)
  if GUI.edit_box_has_focus then
    return
  end
  if self.type == "folder action" or self.type == "master action" or self.type == "all action" then
    if self:mouseLmbRelease() then self.onLmbRelease()
    elseif self:mouseRmbRelease() then
      show_main_menu()
    end
    return
  end

  if gfx.mouse_cap & 1 == 1 then
    if not GUI.shift_latch_down then
      GUI.shift_latch_down = true
      GUI.shift_latch = false
    end
    if gfx.mouse_cap & 8 == 8 or mouse.cap & 8 == 8
       or reaper.JS_Mouse_GetState(8) & 8 == 8 then
      GUI.shift_latch = true
    end
    if not GUI.alt_latch_down then
      GUI.alt_latch_down = true
      GUI.alt_latch = false
    end
    if gfx.mouse_cap & 16 == 16 or mouse.cap & 16 == 16 or reaper.JS_Mouse_GetState(16) & 16 == 16 then
      GUI.alt_latch = true
    end
  else
    GUI.shift_latch_down = false
    GUI.alt_latch_down = false
  end

  if not self.hidden then
    GUI.drag_order = GUI.drag_order or {active=false, btn=nil}
    local ctrl_alt_down = gfx.mouse_cap&4 == 4 and gfx.mouse_cap&16 == 16
    local lmb_down = gfx.mouse_cap&1 == 1

    if GUI.drag_order.blocked == self and not lmb_down then
      GUI.drag_order.blocked = nil
      return
    end
    if ctrl_alt_down and lmb_down and self:mouseIN() and not GUI.drag_order.active
       and main_menu.button_ordering ~= 3 then
      GUI.drag_order.blocked = self
      GUI.sort_tip_t0 = reaper.time_precise()
      return
    end
    if GUI.drag_order.blocked == self then return end

    if ctrl_alt_down and lmb_down and self:mouseIN() and not GUI.drag_order.active then
      GUI.drag_order.active = true
      GUI.drag_order.btn = self
      return
    end

    if GUI.drag_order.active and GUI.drag_order.btn == self and not lmb_down then
      local target = nil
      local candidates = {}
      for _, b in ipairs(GUI.elements.buttons.folder_type or {}) do
        candidates[#candidates+1] = b
      end
      for _, b in ipairs(GUI.elements.buttons.selection_type or {}) do
        if not b.hidden then candidates[#candidates+1] = b end
      end

      for _, b in ipairs(candidates) do
        if b ~= self
          and gfx.mouse_x >= b.x and gfx.mouse_x <= b.x+b.w
          and gfx.mouse_y >= b.y and gfx.mouse_y <= b.y+b.h then
          target = b
          break
        end
      end

      if target then
        tt_undo_push(self.type == "separator" and "move separator" or "move tag")
        move_manual_tag(self.id, target.id)
        update_button_positions()
        store_state()
        store_btns()
      end

      GUI.drag_order.active = false
      GUI.drag_order.btn = nil
      return
    end
  end

  if self.type == "separator" then
    if self:mouseRmbRelease() then
      gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
      local ret = gfx.showmenu("Rename separator...||Remove separator")
      if ret == 1 then
        local ok, title = reaper.GetUserInputs("Separator title", 1, "Title (empty = none):,extrawidth=120",
                                               self.lbl or "")
        if ok then
          tt_undo_push("rename separator")
          self.lbl = title:gsub("^%s+", ""):gsub("%s+$", "")
          self:update_lbl_size()
          self:update_w_by_lbl_w()
          update_button_positions()
          store_btns()
        end
        return
      end
      local s_btns = GUI.elements.buttons.selection_type
      if ret == 2 then
        tt_undo_push("remove separator")
        for i = #s_btns, 1, -1 do
          if s_btns[i] == self then table.remove(s_btns, i) end
        end
        update_button_positions()
        store_btns()
      end
    end
    return
  end
  if self.type == "" then
    if self:mouseLmbRelease() then
      self.onLmbRelease()
      return
    end
  end
  local tr = self.tracks[1]

  if self:mouseLmbRelease() then
    local was_paused = main_menu.all_paused
    end_all_pause()
    if main_menu.show_only_tagged_tracks then
      local anchor = GUI.range_anchor
      local shift_click = GUI.shift_latch or gfx.mouse_cap & 8 == 8
      local ctrl_click = mouse.ctrl or gfx.mouse_cap & 4 == 4
      GUI.shift_latch = false
      GUI.alt_latch = false
      if ctrl_click and shift_click then
        tag_set_required(self, not self.required)
      elseif shift_click and anchor and anchor ~= self and select_tag_range(anchor, self) then
      else
        self:toggle_from_click(mouse.ctrl, was_paused)
      end
    else
      scroll_to_track(tr)
    end
    self.onLmbRelease()
    if GUI.scroll_after_click then tag_scroll_to_first_track(self) end
    GUI.scroll_after_click = false
    store_btns()
  elseif self:mouseRmbRelease() then
    local rshift = GUI.shift_latch or gfx.mouse_cap & 8 == 8
    local rctrl = mouse.ctrl or gfx.mouse_cap & 4 == 4
    if rshift and rctrl and main_menu.show_only_tagged_tracks then
      GUI.shift_latch = false
      end_all_pause()
      tag_set_excluded(self, not self.excluded)
      self.onLmbRelease()
      store_btns()
    elseif rctrl or not main_menu.show_only_tagged_tracks then
      GUI.shift_latch = false
      self.onRmbRelease(btn_index)
      store_btns()
    else
      tag_reveal_and_scroll(self)
      store_btns()
    end
  end
end

------------------------------------------------------------
------------------------------------------------------------
local Buttons = {}
------------------------------------------------------------
function Buttons:create_new(btn_type)
  local folder_type_btns = GUI.elements.buttons.folder_type
  local selection_type_btns = GUI.elements.buttons.selection_type
  local extra_btns = GUI.elements.extra_buttons
  local d = default_values.buttons
  local btn = Button:new(
                          0,
                          0,
                          d.w,
                          d.h,
                          0.5,
                          0.5,
                          0.5,
                          1.0,
                          "Tag " .. #GUI.elements.buttons.selection_type + 1,
                          "Verdana",
                          14,
                          1,
                          1,
                          1,
                          1,
                          0,
                          false
                        )

  btn.tracks = {}
  btn.track_guids = {}
  btn.type = btn_type or ""
  btn.lbl_w, btn.lbl_h = gfx.measurestr(btn.lbl)
  btn.track_color = {r=0,g=0,b=0}

  btn.onLmbRelease =  function()
                        update_visibility()
                      end

  btn.onRmbRelease =
                  function(buttonindex)
                    if btn.type ~= "folder parent" and btn.type ~= "selection" and btn.type ~= "rule" then
                      return
                    end
                    gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
                    local items = {}
                    local function item(num, label, flag) items[#items + 1] = { num = num, label = label, flag = flag or "" } end
                    local function sep() if #items > 0 then items[#items].sep = true end end
                    item(1, "Rename tag")
                    item(2, "Remove tag")
                    item(3, "Update from the selected tracks", btn.type ~= "selection" and "#" or "")
                    if btn.type == "rule" then
                      item(7, "Edit rule...")
                      item(8, "Copy as selection tag")
                    end
                    sep()
                    item(5, "Insert separator before")
                    item(6, "Insert separator after")
                    sep()
                    if btn.type ~= "rule" then
                      item(7, "Set colour...")
                      item(8, "Use track colour", btn.custom_color and "" or "#")
                      sep()
                    end
                    local parts = {}
                    for _, it in ipairs(items) do parts[#parts + 1] = it.flag .. it.label .. (it.sep and "|" or "") end
                    local ret = gfx.showmenu(table.concat(parts, "|"))
                    ret = (items[ret] and items[ret].num) or 0
                    if ret == 1 then
                      local newname = tt_ask_tag_name("Rename", "Set new tag name:", btn.lbl, btn)
                      if newname then
                        tt_undo_push("rename tag")
                        btn.lbl = newname
                        btn:update_lbl_size()
                        btn:update_w_by_lbl_w()
                        if btn.type == "rule" then rules_save_global() end
                      end
                      sort_buttons()
                      update_button_positions()
                    elseif ret == 2 and btn.toggle_state and #lit_tags() > 1 then
                      remove_lit_tags()
                    elseif ret == 2 then
                      tt_undo_push("remove tag " .. (btn.lbl or ""))
                      btn.removed = true
                      rule_editor_forget(btn)
                      btn.tracks = {}
                      btn.track_guids = {}
                      remove_obsolete_buttons()
                      update_button_positions()
                      update_visibility()
                      if btn.type == "rule" then rules_save_global() end
                    elseif ret == 3 then
                      btn.type = "selection"
                      btn.tracks = {}
                      btn.track_guids = {}
                      local sel_tr_count = reaper.CountSelectedTracks(0)
                      for i=1, sel_tr_count do
                        local tr = reaper.GetSelectedTrack(0, i-1)
                        btn.tracks[#btn.tracks+1] = tr
                        btn.track_guids[#btn.track_guids+1] = reaper.GetTrackGUID(tr)
                      end
                    elseif (ret == 5 or ret == 6) and main_menu.button_ordering ~= 3 then
                      reaper.ShowMessageBox("Separators can only be added or shown in manual sorting.\n\nFirst choose: Sort buttons > manually (Ctrl+Alt+drag).", "Lolol Track Tags", 0)
                    elseif ret == 5 or ret == 6 then
                      enter_manual_order()
                      tt_undo_push("insert separator")
                      local sep = Buttons:create_new("separator")
                      sep.lbl = ""
                      sep.toggle_state = false
                      sep:update_lbl_size()
                      sep:update_w_by_lbl_w()
                      local order = GUI.manual_order
                      local pos = #order + 1
                      for i = 1, #order do
                        if order[i] == btn.id then pos = (ret == 5) and i or i + 1; break end
                      end
                      table.insert(order, pos, sep.id)

                      update_button_positions()
                      store_state()
                      store_btns()
                    elseif ret == 7 and btn.type == "rule" then
                      rule_editor_open(btn)
                    elseif ret == 7 and btn.type ~= "rule" then
                      local okc, native = reaper.GR_SelectColor(reaper.GetMainHwnd())
                      if okc and okc ~= 0 then
                        local cr, cg, cb = reaper.ColorFromNative(native)
                        btn.custom_color = (cr << 16) | (cg << 8) | cb
                        btn:set_color_to_track_color()
                        store_btns()
                      end
                    elseif ret == 8 and btn.type ~= "rule" then
                      btn.custom_color = nil
                      btn:set_color_to_track_color()
                      store_btns()
                    elseif ret == 8 and btn.type == "rule" then
                      if #btn.tracks == 0 then
                        reaper.ShowMessageBox("This rule does not match any track in this project.", "Lolol Track Tags", 0)
                      else
                        local nb = Buttons:create_new("selection")
                        nb.lbl = tt_unique_name(btn.lbl, nb)
                        for i, tr in ipairs(btn.tracks) do
                          nb.tracks[i] = tr
                          nb.track_guids[i] = reaper.GetTrackGUID(tr)
                        end
                        nb.toggle_state = false
                        update_all_buttons_w()
                        sort_buttons()
                        update_button_positions()
                        update_buttons_color()
                        store_btns()
                      end
                    end
                  end

  btn.id = reaper.genGuid()
  if btn.type == "folder parent" then
    folder_type_btns[#folder_type_btns+1] = btn
  elseif  btn.type == "selection" then
    selection_type_btns[#selection_type_btns+1] = btn
  elseif  btn.type == "separator" then
    selection_type_btns[#selection_type_btns+1] = btn
  elseif  btn.type == "rule" then
    selection_type_btns[#selection_type_btns+1] = btn
  elseif  btn.type == "" then
    extra_btns[#extra_btns+1] = btn
  end
  return btn
end

------------------------------------------------------------

local function tag_and_sep_lists()
  local tags, seps = {}, {}
  for _, b in ipairs(GUI.elements.buttons.folder_type or {}) do tags[#tags+1] = b end
  for _, b in ipairs(GUI.elements.buttons.selection_type or {}) do
    if b.type == "separator" then seps[#seps+1] = b else tags[#tags+1] = b end
  end
  return tags, seps
end

function sync_manual_order()
  local order = GUI.manual_order or {}
  local tags, seps = tag_and_sep_lists()
  local exists = {}
  for _, b in ipairs(tags) do exists[b.id] = true end
  for _, b in ipairs(seps) do exists[b.id] = true end
  local new, seen = {}, {}
  for _, id in ipairs(order) do
    if exists[id] and not seen[id] then new[#new+1] = id; seen[id] = true end
  end
  for _, b in ipairs(tags) do
    if not seen[b.id] then new[#new+1] = b.id; seen[b.id] = true end
  end
  for _, b in ipairs(seps) do
    if not seen[b.id] then
      local pos = nil
      if b.anchor_id then
        for i = 1, #new do
          if new[i] == b.anchor_id then pos = b.before and i or i + 1; break end
        end
      end
      if pos then table.insert(new, pos, b.id) else new[#new+1] = b.id end
      seen[b.id] = true
    end
  end
  GUI.manual_order = new
end

-- Switch to manual sorting, starting from the order currently displayed
function enter_manual_order()
  if main_menu.button_ordering == 3 then
    sync_manual_order()
    return
  end
  local _, seps = tag_and_sep_lists()
  local is_sep = {}
  for _, b in ipairs(seps) do is_sep[b.id] = true end
  local prev_of, last_tag, sep_seq = {}, false, {}
  for _, id in ipairs(GUI.manual_order or {}) do
    if is_sep[id] then prev_of[id] = last_tag; sep_seq[#sep_seq+1] = id else last_tag = id end
  end
  local new, placed = {}, {}
  local function add_seps_after(tag_id)
    for _, sid in ipairs(sep_seq) do
      if prev_of[sid] == tag_id and not placed[sid] then new[#new+1] = sid; placed[sid] = true end
    end
  end
  add_seps_after(false)
  for _, b in ipairs(GUI.visual_order or {}) do
    new[#new+1] = b.id
    add_seps_after(b.id)
  end
  for _, sid in ipairs(sep_seq) do
    if not placed[sid] then new[#new+1] = sid end
  end
  GUI.manual_order = new
  main_menu.button_ordering = 3
  sync_manual_order()
end

move_manual_tag = function(drag_id, target_id)
  enter_manual_order()
  local order = GUI.manual_order
  local from_i, to_i
  for i=1,#order do
    if order[i] == drag_id then from_i = i end
    if order[i] == target_id then to_i = i end
  end
  if not from_i or not to_i or from_i == to_i then return end
  local id = table.remove(order, from_i)
  if from_i < to_i then to_i = to_i - 1 end
  table.insert(order, to_i, id)
  sync_rule_pos_from_manual_order()
end

function sync_rule_pos_from_manual_order()
  local by_id, list = {}, rule_buttons_in_order()
  if #list == 0 then return end
  for _, b in ipairs(list) do by_id[b.id] = b end
  local k, done = 0, {}
  for _, id in ipairs(GUI.manual_order or {}) do
    local b = by_id[id]
    if b and not done[b] then k = k + 1; b.rule_pos = k; done[b] = true end
  end
  for _, b in ipairs(list) do
    if not done[b] then k = k + 1; b.rule_pos = k end
  end
  rules_save_global()
  if RuleEditor then RuleEditor.edit_gen = (RuleEditor.edit_gen or 0) + 1 end
end

function update_button_positions()
  local p = properties.buttons
  p.pad_x = p.pad_y
  local btns = GUI.elements.buttons
  local search_box = GUI.elements.edit_boxes[1]
  local f_btns, s_btns = btns.folder_type, btns.selection_type
  local extra_btn = GUI.elements.extra_buttons[1]
  local row_w = math.max(12, gfx.w - 2 * p.start_x)
  local x, y = p.start_x, p.start_y
  main_frame.w, main_frame.h = gfx.w, gfx.h

  local top_y = p.start_y
  local row1 = {}
  local mb = GUI.elements.master_button
  if mb and main_menu.show_master_button then row1[#row1 + 1] = mb end
  local allb = GUI.elements.all_button
  if allb and main_menu.show_all_button then row1[#row1 + 1] = allb end
  if #row1 > 0 then
    local need = 0
    for _, b in ipairs(row1) do
      b:update_lbl_size()
      b:update_w_by_lbl_w()
      local n = gfx.measurestr(b.lbl) + floor(gfx.texth * 0.45) + 6 + 12
      if n > need then need = n end
    end
    local per_row = #row1
    if #row1 > 1 and floor((row_w - p.pad_x * (#row1 - 1)) / #row1) < need then per_row = 1 end
    local bw = math.max(12, floor((row_w - p.pad_x * (per_row - 1)) / per_row))
    local x0, rh, col = p.start_x, 0, 0
    for _, b in ipairs(row1) do
      if col == per_row then
        top_y, x0, rh, col = top_y + rh + p.pad_y, p.start_x, 0, 0
      end
      b.w, b.x, b.y = bw, x0, top_y
      x0 = x0 + bw + p.pad_x
      col = col + 1
      if b.h > rh then rh = b.h end
    end
    top_y = top_y + rh + p.pad_y
  end
  if main_menu.show_folder_buttons then
    local fab = GUI.elements.folder_action_buttons or {}
    if #fab > 0 then
      for _, ab in ipairs(fab) do
        ab:update_lbl_size()
        ab:update_w_by_lbl_w()
      end
      local bw = math.max(12, floor((row_w - p.pad_x * (#fab - 1)) / #fab))
      local x0 = p.start_x
      for _, ab in ipairs(fab) do
        ab.w, ab.x, ab.y = bw, x0, top_y
        x0 = x0 + bw + p.pad_x
      end
      top_y = top_y + fab[1].h + p.pad_y
    end
  end
  y = top_y

  if main_menu.show_search_box then
    search_box.x = p.start_x
    search_box.y = top_y
    search_box.w = math.max(40, row_w)
    local th = 0
    for _, t in ipairs(s_btns or {}) do
      if t.type ~= "separator" and t.h and t.h > th then th = t.h end
    end
    if th == 0 then th = floor(gfx.texth * (p.h or 1.2) + 0.5) end
    search_box.h = math.max(18, th)
    y = top_y + search_box.h + p.pad_y
  end
  GUI.tags_top = y

  GUI.manual_order = GUI.manual_order or {}
  GUI.drag_order = GUI.drag_order or {active=false, btn=nil}
  local visual_btns = {}
  local manual = main_menu.button_ordering == 3

  for i = 1, #s_btns do
    local t = s_btns[i]
    if t.type == "separator" then t.hidden = (not manual) or t.visible == false
    else t.hidden = t.visible == false end
  end
  for i = 1, #f_btns do f_btns[i].hidden = f_btns[i].visible == false end

  if manual then
    sync_manual_order()
    local by_id = {}
    for i = 1, #f_btns do by_id[f_btns[i].id] = f_btns[i] end
    for i = 1, #s_btns do by_id[s_btns[i].id] = s_btns[i] end
    for _, id in ipairs(GUI.manual_order) do
      local b = by_id[id]
      if b and not b.hidden then visual_btns[#visual_btns + 1] = b end
    end
  else
    for i = 1, #f_btns do
      if not f_btns[i].hidden then visual_btns[#visual_btns + 1] = f_btns[i] end
    end
    for i = 1, #s_btns do
      if s_btns[i].type ~= "separator" and not s_btns[i].hidden then visual_btns[#visual_btns + 1] = s_btns[i] end
    end
  end

  GUI.visual_order = {}
  for i = 1, #visual_btns do
    if visual_btns[i].type ~= "separator" then GUI.visual_order[#GUI.visual_order + 1] = visual_btns[i] end
  end

  for i = 1, #visual_btns do
    local b = visual_btns[i]
    b.w = row_w
    if b.type == "separator" and (b.lbl or "") == "" then
      b.h = math.max(6, floor((p.min_h * p.h) * 0.35 + 0.5))
    elseif b.type == "separator" then
      b:update_lbl_size()
      b.h = (b.lbl_h or 12) + 6
    end
    b.x, b.y = x, y
    y = y + b.h + p.pad_y
  end

  if extra_btn then
    extra_btn.w, extra_btn.x, extra_btn.y = row_w, x, y
  end

  apply_tag_scroll()
  return x, y
end

-- Scroll of the tag list (mouse wheel)
function apply_tag_scroll()
  local top = GUI.tags_top or 0
  local list = {}
  for _, b in ipairs(GUI.visual_order or {}) do list[#list + 1] = b end
  local plus = GUI.elements.extra_buttons[1]
  if plus then list[#list + 1] = plus end
  local seen = {}
  for _, b in ipairs(list) do seen[b] = true end
  for _, b in ipairs(GUI.elements.buttons.selection_type or {}) do
    if b.type == "separator" and not b.hidden and not seen[b] then list[#list + 1] = b; seen[b] = true end
  end
  local bottom = top
  for _, b in ipairs(list) do
    if not b.hidden and b.y and b.h and b.y + b.h > bottom then bottom = b.y + b.h end
  end
  local view = gfx.h - top - properties.buttons.start_y
  GUI.tag_scroll_max = math.max(0, floor(bottom - top - view + 0.5))
  GUI.tag_scroll = math.max(0, math.min(GUI.tag_scroll or 0, GUI.tag_scroll_max))
  local off = GUI.tag_scroll
  for _, b in ipairs(list) do
    if b.y then
      b.y = b.y - off
      b.scroll_hidden = off > 0 and b.y < top - 1 or b.y > gfx.h
    end
  end
end

function tag_scroll_by(dy)
  if (GUI.tag_scroll_max or 0) <= 0 then return end
  GUI.tag_scroll = (GUI.tag_scroll or 0) + dy
  update_button_positions()
end

------------------------------------------------------------
function on_gui_resize(w, h)
  GUI.dock, GUI.x, GUI.y, GUI.w, GUI.h = gfx.dock(-1,0,0,0,0)
  update_button_positions(w, h)
end

------------------------------------------------------------
function draw_btn_create_new()
  local btn_create_new = GUI.elements.extra_buttons[1]
  if btn_create_new and main_menu.show_plus_button ~= false then
    first_selected_track = reaper.GetSelectedTrack(0, 0)
    if first_selected_track then
      if first_selected_track ~= last_selected_track then
        local tr_name = "+ " .. Tracks:get_name(first_selected_track)
        if tr_name ~= btn_create_new.lbl then
          btn_create_new.lbl =  tr_name
          btn_create_new:update_lbl_size()
          btn_create_new:update_w_by_lbl_w()
        end
        last_selected_track = first_selected_track
      end
      btn_create_new:draw(1)
    end
  end
end

------------------------------------------------------------

-- Purely visual drag feedback
local function draw_manual_drag_overlay()
  local d = GUI.drag_order
  if not d or not d.active or not d.btn then
    return
  end

  local btn = d.btn
  local mx, my = gfx.mouse_x, gfx.mouse_y

  gfx.set(GUI.bg_col_r, GUI.bg_col_g, GUI.bg_col_b, 0.55)
  gfx.rect(btn.x, btn.y, btn.w, btn.h, 1)

  local target = nil
  local candidates = {}

  for _, b in ipairs(GUI.elements.buttons.folder_type or {}) do
    candidates[#candidates+1] = b
  end
  for _, b in ipairs(GUI.elements.buttons.selection_type or {}) do
    if not b.hidden then
      candidates[#candidates+1] = b
    end
  end

  for _, b in ipairs(candidates) do
    if b ~= btn
      and mx >= b.x and mx <= b.x + b.w
      and my >= b.y and my <= b.y + b.h then
      target = b
      break
    end
  end

  if target then
    gfx.set(1, 1, 1, 0.85)
    local line_y = target.y
    gfx.line(target.x, line_y, target.x + target.w, line_y)
    gfx.line(target.x, line_y + 1, target.x + target.w, line_y + 1)
  end

  local ghost_w = btn.w
  local ghost_h = btn.h
  local gx = mx - ghost_w * 0.5
  local gy = my - ghost_h * 0.5

  local radius = properties.buttons.edge_radius/100*0.5*ghost_h
  local edge = properties.buttons.edge_thickness

  gfx.set(btn.r or 0.7, btn.g or 0.7, btn.b or 0.7, 0.88)
  roundrect(gx, gy, ghost_w, ghost_h, radius, 1)

  gfx.set(GUI.bg_col_r, GUI.bg_col_g, GUI.bg_col_b, 0.78)
  local inner_radius = radius - edge
  if inner_radius < 0 then inner_radius = 0 end
  roundrect(
    gx + edge,
    gy + edge,
    ghost_w - 2*edge,
    ghost_h - 2*edge,
    inner_radius,
    1
  )

  gfx.set(btn.lbl_r or 1, btn.lbl_g or 1, btn.lbl_b or 1, 0.95)
  gfx.x, gfx.y = gx, gy
  gfx.drawstr(btn.lbl or "", 1|4, gx + ghost_w, gy + ghost_h)
end

function draw_and_update_buttons()
  local tip = ""
  local inside = gfx.mouse_x >= 0 and gfx.mouse_y >= 0 and gfx.mouse_x < gfx.w and gfx.mouse_y < gfx.h
  local mb = GUI.elements.master_button
  if mb and main_menu.show_master_button then
    local on = reaper.GetMasterTrackVisibility() & 1 == 1
    if on ~= mb.toggle_state then mb.toggle_state = on end
    mb:set_to_default_color()
    mb.a, mb.lbl_a = 1, 1
    mb:draw()
    if inside and mb:pointIN(gfx.mouse_x, gfx.mouse_y) then tip = mb.tip end
  end
  local allb = GUI.elements.all_button
  if allb and main_menu.show_all_button then
    allb.toggle_state = main_menu.all_paused
    allb:draw()
    if inside and allb:pointIN(gfx.mouse_x, gfx.mouse_y) then tip = allb.tip end
  end
  if main_menu.show_folder_buttons then
    for _, ab in ipairs(GUI.elements.folder_action_buttons or {}) do
      ab.a, ab.lbl_a = 1, 1
      ab:draw()
      if inside and ab:pointIN(gfx.mouse_x, gfx.mouse_y) then tip = ab.tip or "" end
    end
  end
  if main_menu.show_search_box then
    local sb = GUI.elements.edit_boxes and GUI.elements.edit_boxes[1]
    if inside and sb and sb.x and gfx.mouse_x >= sb.x and gfx.mouse_x < sb.x + (sb.w or 0)
       and gfx.mouse_y >= sb.y and gfx.mouse_y < sb.y + (sb.h or 0) then
      tip = "Search: part of a track name\n#i  tracks with an instrument\n#r  tracks with receives\n"
         .. "#s  tracks with sends\n#fx  tracks with FX (#fx reverb: FX name)\n"
         .. "#i piano: instrument AND name\nMore: tags window > Syntax tab"
    end
  end
  if GUI.flash then
    local t = reaper.time_precise() - GUI.flash.t0
    if GUI.flash.hidden and t < 2.5 then
      tip = "Tracks hidden - left-click to show them"
    elseif t >= 2.5 then
      GUI.flash = nil
    end
  end
  if GUI.sort_tip_t0 then
    if inside and reaper.time_precise() - GUI.sort_tip_t0 < 6 then
      tip = "Moving tags needs manual sorting\n(Settings > Behaviour > Sort buttons > manually)"
    else
      GUI.sort_tip_t0 = nil
    end
  end
  if tip ~= (GUI.last_tip or "") then
    if tip ~= "" then
      local mx, my = reaper.GetMousePosition()
      reaper.TrackCtl_SetToolTip(tip, mx + 14, my + 14, true)
    else
      reaper.TrackCtl_SetToolTip("", 0, 0, false)
    end
    GUI.last_tip = tip
  end
  local button_count = 0
  for _,v in pairs(GUI.elements.buttons) do
    for i=1, #v do
      local t = v[i]
      t:draw(i)
      button_count = button_count+1
    end
  end

  if (GUI.tag_scroll_max or 0) > 0 then
    local top = GUI.tags_top or 0
    local h = gfx.h - top
    local total = h + GUI.tag_scroll_max
    local bh = math.max(12, floor(h * h / total))
    local by = top + floor((h - bh) * (GUI.tag_scroll or 0) / GUI.tag_scroll_max)
    gfx.set(1, 1, 1, 0.25)
    gfx.rect(gfx.w - 3, by, 2, bh, 1)
  end

  local tag_count = 0
  for _, v in pairs(GUI.elements.buttons) do
    for i = 1, #v do
      if v[i].type ~= "separator" and not v[i].hidden then tag_count = tag_count + 1 end
    end
  end
  if tag_count == 0 then draw_empty_hint() end
end

-- Text shown while the window has no tag
function draw_empty_hint()
  local _, fn = reaper.EnumProjects(-1, "")
  local proj = (fn or ""):match("([^/\\]+)$") or ""
  if proj == "" then proj = "(unsaved project)" end
  local lines = { { "Lolol Track Tags", 1, 1, 1, 0.9 }, { proj, 1, 1, 1, 0.7 }, { "", 1, 1, 1, 0 },
                  { "right-click: menu", 1, 1, 1, 0.45 } }
  local lh = gfx.texth + 2
  local y = GUI.tags_top or properties.buttons.start_y
  local plus = GUI.elements.extra_buttons[1]
  if reaper.GetSelectedTrack(0, 0) and plus then y = plus.y + plus.h + lh end
  local free = gfx.h - y
  if free < #lines * lh then lines = { lines[#lines] } end
  if free > #lines * lh then y = y + floor((free - #lines * lh) * 0.5) end
  for _, l in ipairs(lines) do
    local w = gfx.measurestr(l[1])
    gfx.set(l[2], l[3], l[4], l[5])
    gfx.x, gfx.y = max(4, floor((gfx.w - w) * 0.5)), y
    gfx.drawstr(l[1])
    y = y + lh
  end
end

------------------------------------------------------------

------------------------------------------------------------
function create_new_from_selection_shortcut_btn()
  local btn = Buttons:create_new()
  local tr = reaper.GetSelectedTrack(0, 0)
  btn.lbl = "+ " .. Tracks:get_name(tr)
  btn:update_lbl_size()
  btn:update_w_by_lbl_w()
  btn.a = 0.4
  btn.lbl_a = 0.4
  btn.onLmbRelease =  function()
                        create_button_from_selection()
                      end
  return btn
end

------------------------------------------------------------
local TT_ICON_FILES = { [0] = "tt_uncollapse.png", [2] = "tt_collapse.png", [3] = "tt_minimize.png",
                        [4] = "tt_settings.png" }
local TT_ICON_SLOTS = { [0] = 1000, [2] = 1001, [3] = 1002, [4] = 1003 }
local tt_icons_loaded = {}
local function tt_icon_slot(state)
  local f = TT_ICON_FILES[state]
  if not f then return nil end
  if tt_icons_loaded[state] == nil then
    local path = script.dir .. "/resources/" .. f
    local ok = reaper.file_exists(path) and gfx.loadimg(TT_ICON_SLOTS[state], path) >= 0
    tt_icons_loaded[state] = ok and true or false
  end
  return tt_icons_loaded[state] and TT_ICON_SLOTS[state] or nil
end

function draw_folder_action_icon(b)
  local slot = tt_icon_slot(b.fold_state)
  if slot then
    local iw, ih = gfx.getimgdim(slot)
    local sz = floor(math.min(b.h - 4, b.w - 6))
    if sz >= 6 and iw > 0 then
      local dx = floor(b.x + (b.w - sz) * 0.5)
      local dy = floor(b.y + (b.h - sz) * 0.5)
      gfx.set(1, 1, 1, 1)
      gfx.blit(slot, 1, 0, 0, 0, iw, ih, dx, dy, sz, sz)
      return
    end
  end
  local sz = floor(math.min(b.h * 0.42, b.w - 6))
  if sz < 4 then return end
  local cx = floor(b.x + b.w * 0.5)
  local cy = floor(b.y + b.h * 0.5)
  gfx.set(b.lbl_r, b.lbl_g, b.lbl_b, 0.95)
  local half = floor(sz * 0.5)
  if b.fold_state == 4 then
    local r = floor(math.min(b.h * 0.36, (b.w - 6) * 0.5))
    if r < 4 then return end
    for i = 0, 7 do
      local a = i * math.pi / 4
      local tx, ty = cx + math.cos(a) * r * 0.95, cy + math.sin(a) * r * 0.95
      local t = max(2, floor(r * 0.28))
      gfx.rect(floor(tx - t * 0.5), floor(ty - t * 0.5), t, t, 1)
    end
    gfx.circle(cx, cy, r * 0.8, 1, 1)
    gfx.set(b.r or 0.3, b.g or 0.3, b.b or 0.3, 1)
    gfx.circle(cx, cy, max(1, r * 0.32), 1, 1)
  elseif b.fold_state == 3 then
    local sz3 = floor(math.min(b.h * 0.62, b.w - 6))
    if sz3 < 6 then return end
    local h2 = floor(sz3 / 2)
    local hw = max(3, floor(sz3 * 0.38))
    local stem = max(1, floor(h2 * 0.4))
    local head = h2 - stem
    local th = max(2, floor(sz3 * 0.16 + 0.5))
    local sx = cx - floor(th / 2)
    gfx.rect(sx, cy - h2, th, stem, 1)
    gfx.triangle(cx - hw, cy - head - 1, cx + hw, cy - head - 1, cx, cy - 1)
    gfx.rect(sx, cy + h2 - stem + 1, th, stem, 1)
    gfx.triangle(cx - hw, cy + head + 1, cx + hw, cy + head + 1, cx, cy + 1)
  elseif b.fold_state == 0 then
    gfx.triangle(cx - half - 1, cy - floor(half * 0.6), cx + half + 1, cy - floor(half * 0.6), cx, cy + floor(half * 0.8))
  else
    gfx.triangle(cx - floor(half * 0.6), cy - half - 1, cx - floor(half * 0.6), cy + half + 1, cx + floor(half * 0.8), cy)
  end
end

------------------------------------------------------------
-- Fold / unfold folders
function folders_set_compact(state)
  local list, seen = {}, {}
  local function add(tr)
    if tr and not seen[tr] then seen[tr] = true; list[#list + 1] = tr end
  end
  local function is_folder(tr) return reaper.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH") == 1 end
  for i = 0, reaper.CountTracks(0) - 1 do
    local tr = reaper.GetTrack(0, i)
    if is_folder(tr) and reaper.IsTrackVisible(tr, false) then add(tr) end
  end
  if state == 0 then
    for i = 0, reaper.CountTracks(0) - 1 do
      local tr = reaper.GetTrack(0, i)
      if reaper.GetMediaTrackInfo_Value(tr, "B_SHOWINTCP") == 1 then
        local par = reaper.GetParentTrack(tr)
        while par do add(par); par = reaper.GetParentTrack(par) end
      end
    end
  end
  local roots = {}
  for i = 1, #list do roots[i] = list[i] end
  for _, root in ipairs(roots) do
    local idx = reaper.GetMediaTrackInfo_Value(root, "IP_TRACKNUMBER")
    local depth = 1
    local n = reaper.CountTracks(0)
    while depth > 0 and idx < n do
      local tr = reaper.GetTrack(0, idx)
      local d = reaper.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH")
      if d == 1 and reaper.GetMediaTrackInfo_Value(tr, "B_SHOWINTCP") == 1 then add(tr) end
      depth = depth + d
      idx = idx + 1
    end
  end
  if #list == 0 then return end
  reaper.Undo_BeginBlock()
  local anchor, anchor_y = tcp_top_anchor()
  reaper.PreventUIRefresh(1)
  for _, tr in ipairs(list) do reaper.SetMediaTrackInfo_Value(tr, "I_FOLDERCOMPACT", state) end
  reaper.PreventUIRefresh(-1)
  reaper.TrackList_AdjustWindows(false)
  tcp_restore_anchor(anchor, anchor_y)
  reaper.UpdateArrange()
  reaper.Undo_EndBlock(state == 0 and "Lolol Track Tags: uncollapse folders" or "Lolol Track Tags: collapse folders", -1)
end

-- MASTER button: shows / hides the master track (TCP and mixer)
function create_master_button()
  local d = default_values.buttons
  local b = Button:new(0, 0, d.w, d.h, 0.5, 0.5, 0.5, 1, "MASTER", "Verdana", 14, 1, 1, 1, 1, 0, false)
  b.type = "master action"
  b.tracks, b.track_guids = {}, {}
  b.tip = "Show / hide the master track (TCP and mixer)"
  b.id = reaper.genGuid()
  b.onLmbRelease = function()
    local vis = reaper.GetMasterTrackVisibility()
    if vis & 1 == 1 then
      reaper.SetMasterTrackVisibility((vis & ~1) | 2)
    else
      reaper.SetMasterTrackVisibility((vis | 1) & ~2)
    end
    reaper.TrackList_AdjustWindows(false)
    reaper.UpdateArrange()
  end
  GUI.elements.master_button = b
end

-- The lit tags (toggle on), in display order
function lit_tags()
  local list = {}
  for _, b in ipairs(GUI.visual_order or {}) do
    if b.toggle_state and b.type ~= "separator" and not b.removed then list[#list + 1] = b end
  end
  return list
end

-- Remove all the lit tags, after a confirmation that says how many and which
function remove_lit_tags()
  local lit = lit_tags()
  if #lit == 0 then return end
  local names = {}
  for i, b in ipairs(lit) do
    if i > 15 then names[#names + 1] = "..."; break end
    names[#names + 1] = "  " .. b.lbl
  end
  local msg = ("Warning: %d tag%s will be removed:\n\n%s\n\nContinue?"):format(
                #lit, #lit > 1 and "s" or "", table.concat(names, "\n"))
  if reaper.ShowMessageBox(msg, "Lolol Track Tags", 1) ~= 1 then return end
  tt_undo_push(("remove %d tags"):format(#lit))
  local any_rule = false
  for _, b in ipairs(lit) do
    if b.type == "rule" then any_rule = true end
    b.removed = true
    b.toggle_state = false
    rule_editor_forget(b)
    b.tracks, b.track_guids = {}, {}
  end
  remove_obsolete_buttons()
  update_button_positions()
  update_visibility()
  if any_rule then rules_save_global() end
  store_btns()
end

-- ALL button: shows every track for a moment
function create_all_button()
  local d = default_values.buttons
  local b = Button:new(0, 0, d.w, d.h, 0.5, 0.5, 0.5, 1, "ALL", "Verdana", 14, 1, 1, 1, 1, 0, false)
  b.type = "all action"
  b.tracks, b.track_guids = {}, {}
  b.tip = "Show every track (the tags are kept and come back with a second click)"
  b.id = reaper.genGuid()
  b.onLmbRelease = function()
    main_menu.all_paused = not main_menu.all_paused
    update_visibility()
    store_state()
  end
  GUI.elements.all_button = b
end

ALL_DIM = 0.35

-- Any tag action ends the ALL pause
function end_all_pause()
  if main_menu.all_paused then main_menu.all_paused = false end
end

function create_folder_action_buttons()
  GUI.elements.folder_action_buttons = {}
  local d = default_values.buttons
  for _, def in ipairs({ { "Uncollapse", 0, "Uncollapse the visible folders (nested ones too)\nand the folders that contain the visible tracks" },
                         { "Collapse", 2, "Collapse the visible folders (nested ones too)" },
                         { "Minimize", 3, "Set every track to its minimum height" },
                         { "Settings", 4, "Open / close the tags window (last tab used)" } }) do

    local b = Button:new(0, 0, d.w, d.h, 0.5, 0.5, 0.5, 1, def[1], "Verdana", 14, 1, 1, 1, 1, 0, false)
    b.type = "folder action"
    b.tracks, b.track_guids = {}, {}
    b:set_to_default_color()
    local state = def[2]
    b.fold_state = state
    b.tip = def[3]
    if state == 4 then
      b.onLmbRelease = function() rule_editor_toggle_last_tab() end
    elseif state == 3 then
      b.onLmbRelease = function() tracks_minimize_heights() end
    else
      b.onLmbRelease = function() folders_set_compact(state) end
    end
    b.id = reaper.genGuid()
    GUI.elements.folder_action_buttons[#GUI.elements.folder_action_buttons + 1] = b
  end
end

function tracks_minimize_heights()
  local anchor, anchor_y = tcp_top_anchor()
  reaper.Undo_BeginBlock()
  reaper.PreventUIRefresh(1)
  for i = 0, reaper.CountTracks(0) - 1 do
    local tr = reaper.GetTrack(0, i)
    if reaper.GetMediaTrackInfo_Value(tr, "B_HEIGHTLOCK") ~= 1 then
      reaper.SetMediaTrackInfo_Value(tr, "I_HEIGHTOVERRIDE", 1)
    end
  end
  reaper.PreventUIRefresh(-1)
  reaper.TrackList_AdjustWindows(false)
  tcp_restore_anchor(anchor, anchor_y)
  reaper.UpdateArrange()
  reaper.Undo_EndBlock("Lolol Track Tags: minimize track heights", -1)
end

------------------------------------------------------------
-- No two tags with the same name (any kind, case and outer spaces ignored)
function tt_name_taken(name, except)
  local n = (name or ""):gsub("^%s+", ""):gsub("%s+$", ""):lower()
  for _, list in pairs(GUI.elements.buttons) do
    for _, b in ipairs(list) do
      if b ~= except and b.type ~= "separator" and not b.removed
         and (b.lbl or ""):gsub("^%s+", ""):gsub("%s+$", ""):lower() == n then
        return true
      end
    end
  end
  return false
end

-- A free name for tags made automatically: "BRASS", "BRASS 2", "BRASS 3"
function tt_unique_name(name, except)
  if not tt_name_taken(name, except) then return name end
  local i = 2
  while tt_name_taken(name .. " " .. i, except) do i = i + 1 end
  return name .. " " .. i
end

-- Asks for a tag name until it is free (or cancelled): returns the name or nil
function tt_ask_tag_name(title, label, default, except)
  local name = default
  while true do
    local ok, v = reaper.GetUserInputs(title, 1, label .. ",extrawidth=120", name)
    if not ok then return nil end
    v = v:gsub("^%s+", ""):gsub("%s+$", "")
    if v == "" then v = "Tag" end
    if not tt_name_taken(v, except) then return v end
    reaper.ShowMessageBox("A tag named \"" .. v .. "\" already exists.\nPlease choose another name.", "Lolol Track Tags", 0)
    name = v
  end
end

local function tt_confirm_tracks_already_tagged(tracks)
  local lines, more = {}, 0
  for _, tr in ipairs(tracks) do
    local names = {}
    for _, list in pairs(GUI.elements.buttons) do
      for _, b in ipairs(list) do
        if b.type ~= "separator" and not b.removed then
          for _, t in ipairs(b.tracks or {}) do
            if t == tr then names[#names + 1] = b.lbl; break end
          end
        end
      end
    end
    if #names > 0 then
      if #lines < 15 then
        local _, tn = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
        if tn == "" then tn = "Track " .. floor(reaper.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER")) end
        lines[#lines + 1] = tn .. "  ->  " .. table.concat(names, ", ")
      else
        more = more + 1
      end
    end
  end
  if #lines == 0 then return true end
  local msg = "These tracks are already in other tags:\n\n" .. table.concat(lines, "\n")
  if more > 0 then msg = msg .. "\n... and " .. more .. " more" end
  msg = msg .. "\n\nCreate the tag anyway?"
  return reaper.ShowMessageBox(msg, "Lolol Track Tags", 1) == 1
end

------------------------------------------------------------
function create_button_from_selection()
  local sel_tr_count = reaper.CountSelectedTracks(0)
  if sel_tr_count == 0 then
    return
  end
  local sel = {}
  for i = 0, sel_tr_count - 1 do sel[#sel + 1] = reaper.GetSelectedTrack(0, i) end
  if not tt_confirm_tracks_already_tagged(sel) then return end

  local def_name = "Tag"
  local tr = reaper.GetSelectedTrack(0, 0)
  if tr then
    local retval, tr_name = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
    if retval and tr_name ~= "" then
      def_name = tr_name
    end
  end
  def_name = tt_unique_name(def_name)

  local name = tt_ask_tag_name("New tag from selection", "Tag name:", def_name)
  if not name then
    return
  end
  tt_undo_push("create tag")
  local btns = GUI.elements.buttons
  local btn = Buttons:create_new("selection")
  btn.lbl = name
  for i=1, sel_tr_count do
    local tr = reaper.GetSelectedTrack(0, i-1)
    btn.tracks[#btn.tracks+1] = tr
    btn.track_guids[#btn.track_guids+1] = reaper.GetTrackGUID(tr)
  end
  update_all_buttons_w()
  sort_buttons()
  update_button_positions()
  update_buttons_color()
  store_btns()
  return btn
end

------------------------------------------------------------
function update_child_tracks(parent_tr, tag_button, tag_button_index)
  if not reaper.ValidatePtr(parent_tr, "MediaTrack*") then
    return
  end
  local parent_tr_index = reaper.CSurf_TrackToID(parent_tr, false) - 1
  local depth = 1
  local tr_count = reaper.CountTracks(0)
  for i=2, #tag_button.tracks do
    tag_button.tracks[i] = nil
    tag_button.track_guids[i] = nil
  end

  for j=parent_tr_index+1, tr_count-1 do
    local child_tr = reaper.GetTrack(0, j)
    depth = depth + reaper.GetMediaTrackInfo_Value(child_tr, "I_FOLDERDEPTH")
    tag_button.tracks[#tag_button.tracks + 1] = child_tr
    tag_button.track_guids[#tag_button.track_guids+1] = reaper.GetTrackGUID(child_tr)
    if depth <= 0 then
      break
    end
  end
end

------------------------------------------------------------
function update_folder_type_tag_buttons()
  local btns = GUI.elements.buttons.folder_type
  local len_btns = #btns
  for i = 1, len_btns do
    local btn = btns[i]
    btn:validate_track_guids()
    if #btn.tracks > 0 then
      local tr = btn.tracks[1]
      if reaper.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH") == 1 then
        btn:set_color_to_track_color()
        update_child_tracks(tr, btn, i)
      else
        btn.tracks = {}
        btn.track_guids = {}
      end
    end
  end
  store_btns()
end

------------------------------------------------------------
function update_custom_type_tag_buttons()
  local btns = GUI.elements.buttons.selection_type
  local len_btns = #btns
  for i = 1, len_btns do
    local btn = btns[i]
    btn:validate_track_guids()
  end
  store_btns()
end

------------------------------------------------------------
-- Name shown for a track
function tt_track_name(tr)
  local ok, name = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
  if ok and name ~= "" then return name end
  return "Track " .. floor(reaper.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER"))
end

-- Folder tracks that have no folder tag yet, in track order: { tr, name, depth, selected }
function tt_missing_folders()
  local tagged, list = {}, {}
  for _, b in ipairs(GUI.elements.buttons.folder_type or {}) do
    if b.type == "folder parent" and b.tracks[1] then tagged[b.tracks[1]] = true end
  end
  for i = 0, reaper.CountTracks(0) - 1 do
    local tr = reaper.GetTrack(0, i)
    if reaper.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH") == 1 and not tagged[tr] then
      list[#list + 1] = { tr = tr, name = tt_track_name(tr), depth = floor(reaper.GetTrackDepth(tr)),
                          selected = reaper.IsTrackSelected(tr) }
    end
  end
  return list
end

-- Creates the tag of one folder track. Returns the tag.
function create_folder_tag(tr)
  tt_undo_push("create folder tag")
  return create_buttons_from_folder_parents(tr)[1]
end

-- Creates the tag of every folder track that has none, after a confirmation. Returns true if done.
function create_all_folder_tags(n)
  if reaper.ShowMessageBox(("Warning: %d tag%s will be created (one per folder track without a tag).\n\nContinue?")
       :format(n, n > 1 and "s" or ""), "Lolol Track Tags", 1) ~= 1 then return false end
  tt_undo_push(("create %d folder tag%s"):format(n, n > 1 and "s" or ""))
  create_buttons_from_folder_parents()
  return true
end

-- only: this folder track, or nil for all of them. Returns the new tags.
function create_buttons_from_folder_parents(only)
  local made = {}
  local btns = GUI.elements.buttons.folder_type
  local tr_count = reaper.CountTracks(0)
  for i=1, tr_count do
    local tr = reaper.GetTrack(0, i-1)
    local depth_change = reaper.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH")
    if depth_change == 1 and (not only or only == tr) then
      local btn
      local btn_index
      local is_parent_tagged = false
      for i=1, #btns do
        btn = btns[i]
        if btn.tracks[1] == tr and btn.type == "folder parent" then
          is_parent_tagged = true
          btn_index = i
          break
        end
      end

      if not is_parent_tagged then
        btn = Buttons:create_new("folder parent")
        made[#made + 1] = btn
        btn.tracks[#btn.tracks+1] = tr
        btn.track_guids[#btn.track_guids+1] = reaper.GetTrackGUID(tr)
        btn_index = #btn.tracks
        local retval, tr_name = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
        if retval then
          if tr_name == "" then
            tr_name = "Track " .. tostring(floor(reaper.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER")))
          end
          btn.lbl = tt_unique_name(tr_name, btn)
        end
        update_child_tracks(tr, btn, btn_index)
      end
    end
  end
  sort_buttons()
  update_all_buttons_w()
  update_button_positions()
  update_buttons_color()
  store_btns()
  return made
end

------------------------------------------------------------

------------------------------------------------------------
function starts_with(str, start)
   return str:sub(1, #start) == start
end

------------------------------------------------------------

------------------------------------------------------------
local Edit_box = {}
extended(Edit_box, Element)
------------------------------------------------------------
function Edit_box:handle_mouse_events(eb_index)
  if self:mouseLmbRelease() and self:mouse_on_clear() then
    self.text, self.caret = "", 0
    update_visibility()
    return
  end
  if self:mouseLmbRelease() then
    if self.toggle_state and not self.is_focused then
      self.is_focused = true
      return
    end
    self.toggle_state = not self.toggle_state
    if not self.toggle_state then
      self.is_focused = false
      GUI.edit_box_has_focus = false
      update_visibility()
    else
      GUI.edit_box_has_focus = true
      if self.text and self.text ~= "" then
        self:find_tracks()
      end
    end
    self.onLmbRelease()
  elseif self:mouseRmbRelease() then
    self.onRmbRelease(eb_index)
  end
end

------------------------------------------------------------
function Edit_box:set_h_by_font_size()
  self.h = floor(self.fnt_sz*properties.buttons.h+0.5)
end

------------------------------------------------------------
function Edit_box:draw(index)
  if not main_menu.show_search_box then
    return
  end
  local x,y,w,h = self.x, self.y, self.w, self.h
  local focused = self.toggle_state and self.is_focused
  local rr = math.min(6, floor(h * 0.3))
  gfx.set(0.10, 0.11, 0.12, 1)
  roundrect(x, y, w, h, rr, 1)
  if focused then gfx.set(0.25, 0.75, 0.85, 0.9) else gfx.set(1, 1, 1, self:mouseIN() and 0.22 or 0.12) end
  roundrect(x, y, w, h, rr, 0)
  local ty = y + floor((h - gfx.texth) * 0.5)
  local has_text = self.text and self.text ~= ""
  if has_text then
    gfx.set(0.88, 0.90, 0.92, 1)
    gfx.x, gfx.y = x + 8, ty
    gfx.drawstr(self.text)
    local cs = max(3, floor(h * 0.16))
    local cx, cy = x + w - 10, floor(y + h * 0.5)
    gfx.set(0.75, 0.77, 0.80, self:mouse_on_clear() and 1 or 0.6)
    gfx.line(cx - cs, cy - cs, cx + cs, cy + cs)
    gfx.line(cx - cs, cy + cs, cx + cs, cy - cs)
  elseif not focused then
    gfx.set(0.55, 0.58, 0.62, 0.7)
    gfx.x, gfx.y = x + 8, ty
    gfx.drawstr("search...")
  end
  if focused then
    if self.cursor_state < 8 then
      local str_w = gfx.measurestr(string.sub(self.text, 0, self.caret))
      gfx.set(1,1,1,1)
      gfx.line(x + 8 + str_w, y + 4, x + 8 + str_w, y + h - 4)
    end
    self.cursor_state = (self.cursor_state+1)%16
  end
end

function Edit_box:mouse_on_clear()
  return self.text and self.text ~= "" and gfx.mouse_x >= self.x + self.w - 20 and gfx.mouse_x <= self.x + self.w
    and gfx.mouse_y >= self.y and gfx.mouse_y <= self.y + self.h
end

------------------------------------------------------------
function Edit_box:onchar(c)

  if c == 13 then
    self.toggle_state = false
    self.is_focused = false
    GUI.edit_box_has_focus = false
    update_visibility()
    return
  elseif c == 27 then
    self.text = ""
    self.caret = 0
  elseif c == 37 then
    return
  elseif c == 0x6C656674 then
    if self.caret > 0 then self.caret=self.caret-1 end
  elseif c == 0x72676874 then
    if self.caret < string.len(self.text) then self.caret=self.caret+1 end
  elseif c == 8 then
    if self.caret > 0 then
      self.text=string.sub(self.text,1,self.caret-1)..string.sub(self.text,self.caret+1)
      self.caret=self.caret-1
    end
  elseif c >= 32 and c <= 125 and string.len(self.text) < self.maxlen then
    self.text = string.format("%s%c%s",
      string.sub(self.text,1,self.caret), c, string.sub(self.text,self.caret+1))
    self.caret=self.caret+1
  end
  if self.text ~= "" then
    self:find_tracks()
  else
    update_visibility()
  end
end

------------------------------------------------------------

------------------------------------------------------------
function Edit_box:find_tracks()
  local search_string = self.text
  local text_len = string_len(self.text)
  local search_receives = starts_with(self.text, "#r")
  local search_sends = starts_with(self.text, "#s")
  local search_instruments = starts_with(self.text, "#i")
  local search_fxs = starts_with(self.text, "#fx")
  local apply_pre_filter = search_receives or search_sends or search_instruments or search_fxs
  local first_visible_tr = false

  reaper.PreventUIRefresh(1)
  for i = 1, reaper.CountTracks(0) do
    local track = reaper.GetTrack(0,i-1)
    if track then
      local show_track = false
      if search_receives then
        if reaper.GetTrackNumSends(track, -1) > 0 then
          search_string = string_sub(self.text, 3)
          show_track = true
        end
      elseif search_sends then
        if reaper.GetTrackNumSends(track, 0) > 0 then
          search_string = string.sub(self.text, 3)
          show_track = true
        end
      elseif search_instruments then
        if track_has_instrument(track) then
          search_string = string.sub(self.text, 3)
          show_track = true
        end
      elseif search_fxs then
        local fx_count = reaper.TrackFX_GetCount(track)
        if fx_count > 0 then
          search_string = string.sub(self.text, 4)
          search_string = search_string:gsub("^%s*", "")
          if text_len > 3 then
            for fx_index=1, fx_count do
              local retval, fx_name = reaper.TrackFX_GetFXName(track, fx_index-1, "")
              if retval then
                fx_name = fx_name:gsub("(.-):", ""):gsub("%b()", "")
                if fx_name:lower():find(search_string:lower(), 1, true) then
                  show_track = true
                  break
                end
              end
            end
          else
            show_track = true
          end
        end
      end

      search_string = search_string:gsub("^%s*", "")
      if not search_fxs then
        if apply_pre_filter then
          if show_track and string.len(search_string) > 0 then
            local _, tr_name = reaper.GetSetMediaTrackInfo_String(track, "P_NAME", "", false)
            show_track = tr_name:lower():find(search_string:lower(), 1, true) ~= nil
          end
        elseif string.len(search_string) > 0 then
          local _, tr_name = reaper.GetSetMediaTrackInfo_String(track, "P_NAME", "", false)
          show_track = tr_name:lower():find(search_string:lower(), 1, true) ~= nil
        end
      end

      if show_track then
        if not first_visible_tr then
          first_visible_tr = track
        end
        Tracks:show_or_hide(track, true, true)
      else
        Tracks:show_or_hide(track, false, false)
      end
    end
  end
  reaper.PreventUIRefresh(-1)
  reaper.TrackList_AdjustWindows(false)
  reaper.UpdateArrange()
  if first_visible_tr then
    scroll_to_track(first_visible_tr)
  end
end

------------------------------------------------------------
------------------------------------------------------------
local Edit_boxes = {}
------------------------------------------------------------
function Edit_boxes:create_new()
  local e_boxes = GUI.elements.edit_boxes
  local e = Edit_box:new(

                        )
  e.text = ""
  e.is_focused = false
  e.caret = 0
  e.sel = 0
  e.cursor_state = 0
  e.maxlen = 20
  e.type = "edit box"
  e.lbl_w, e.lbl_h = gfx.measurestr(e.lbl)

  e.onLmbRelease =  function()
                      if not e.is_focused then
                        e.is_focused = true
                      end
                    end

  e.onRmbRelease =  function(buttonindex)
                      show_main_menu()
                    end

  e.id = reaper.genGuid()
  e_boxes[#e_boxes+1] = e
  return e
end

------------------------------------------------------------
function draw_edit_boxes()
  if not main_menu.show_search_box then
    return
  end
  local sb = GUI.elements.edit_boxes[1]
  sb:draw(1)
end

------------------------------------------------------------
function Edit_boxes:remove_focus()
  local e = GUI.elements.edit_boxes
  for i=1, #e do
    local eb = e[i]
    eb.is_focused = false
  end
end

------------------------------------------------------------
function Edit_boxes:set_toggle_state(state)
  local e = GUI.elements.edit_boxes
  for i=1, #e do
    local eb = e[i]
    eb.toggle_state = state or false
  end
end

------------------------------------------------------------
function on_track_list_change()
  update_folder_type_tag_buttons()
  update_custom_type_tag_buttons()
  local removed_btns_count = remove_obsolete_buttons()
  if removed_btns_count > 0 then
    update_button_positions()
    update_visibility()
  end
end

------------------------------------------------------------
function set_window_style(style, attach_resize_grip)

  if gfx.dock(-1)&1 == 0 then
    script.win_id = reaper.JS_Window_FindTop(script.title, 1)
    if script.is_linux then
      if style == "" then
        style = "WS_CAPTION|WS_THICKFRAME|WS_SYSMENU"
      elseif style == "WS_BORDER" then
        style = "WS_BORDER|WS_THICKFRAME"
      end
    end
    if attach_resize_grip then
      reaper.JS_Window_AttachResizeGrip(script.win_id)
    end
    reaper.JS_Window_SetStyle(script.win_id, style)
  end
end

------------------------------------------------------------
local TT_GLOBAL_SECTION, TT_GLOBAL_KEY = "lolo_TrackTags", "script state"
TT_PROJ_SECTION = "lolo Track Tags"

function tt_stable_ser(v, depth)
  depth = depth or 0
  local tv = type(v)
  if tv == "table" then
    if depth > 20 then return "{...}" end
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b)
      local ta, tb = type(a), type(b)
      if ta ~= tb then return ta < tb end
      return a < b
    end)
    local out = {}
    for _, k in ipairs(keys) do out[#out + 1] = tostring(k) .. "=" .. tt_stable_ser(v[k], depth + 1) end
    return "{" .. table.concat(out, ",") .. "}"
  elseif tv == "string" then
    return string.format("%q", v)
  end
  return tostring(v)
end

-- True when the pickled text `old` holds the same data as `new_data`
function tt_same_data(old, new_data)
  if old == nil or old == "" then return false end
  local ok, t = pcall(unpickle, old)
  return ok and tt_stable_ser(t) == tt_stable_ser(new_data)
end
function tt_store_global_state(pickled)
  reaper.SetExtState(TT_GLOBAL_SECTION, TT_GLOBAL_KEY,
    (pickled:gsub(".", function(c) return string.format("%02x", c:byte()) end)), true)
end
local function tt_read_global_state()
  local h = reaper.GetExtState(TT_GLOBAL_SECTION, TT_GLOBAL_KEY)
  if h == "" or #h % 2 == 1 or h:find("[^%x]") then return nil end
  return (h:gsub("%x%x", function(x) return string.char(tonumber(x, 16)) end))
end

function init()
  GUI.elements.buttons = {folder_type = {}, selection_type = {}}
  initial_track_visibility_states = Tracks:get_visibility_states()
  local dock, x, y, w, h = 0, 0, 0, 0, 0

  local ok, state = reaper.GetProjExtState(0, TT_PROJ_SECTION, "script state")
  local proj_paused
  if ok == 1 and state ~= "" then
    local okp, ps = pcall(unpickle, state)
    if okp and type(ps) == "table" and ps.main_menu then proj_paused = ps.main_menu.all_paused end
  end
  local gstate = tt_read_global_state()
  if gstate then
    local okg, gs = pcall(unpickle, gstate)
    if okg and type(gs) == "table" and gs.GUI then ok, state = 1, gstate end
  end

  if ok == 1 and state ~= "" then
    state = unpickle(state)
    dock = state.GUI.dock
    x = state.GUI.x
    y = state.GUI.y
    w = state.GUI.w
    h = state.GUI.h

    if state.main_menu ~= nil then

      main_menu.show_only_tagged_tracks = state.main_menu.show_only_tagged_tracks or true
      main_menu.button_ordering = state.main_menu.button_ordering or 1
      main_menu.show_closest_parent = state.main_menu.show_closest_parent or false
      main_menu.auto_create_folder_tags = false
      main_menu.show_titlebar = state.main_menu.show_titlebar or false
      main_menu.show_all_button = state.main_menu.show_all_button ~= false
      main_menu.all_paused = proj_paused or false
      main_menu.show_search_box = state.main_menu.show_search_box or false
      main_menu.show_folder_buttons = state.main_menu.show_folder_buttons or false
      main_menu.show_master_button = state.main_menu.show_master_button or false
      main_menu.show_track_count = state.main_menu.show_track_count or false
      main_menu.show_type_icons = state.main_menu.show_type_icons ~= false
      main_menu.tag_text_left = state.main_menu.tag_text_left ~= false
      main_menu.show_plus_button = state.main_menu.show_plus_button ~= false
      main_menu.bar_bg_custom = state.main_menu.bar_bg_custom == true
      main_menu.bar_bg_theme = state.main_menu.bar_bg_theme == true
      main_menu.bar_bg_color = tonumber(state.main_menu.bar_bg_color) or 0x202020
      main_menu.keep_pinned_visible = state.main_menu.keep_pinned_visible ~= false
      main_menu.hidden_alpha = tonumber(state.main_menu.hidden_alpha) or 0.55
    end

    if state.properties ~= nil then
      local d = default_values.buttons
      for d_key, d_val in pairs(d) do
        properties.buttons[d_key] = state.properties.buttons[d_key] or d_val
      end
    else
      properties.buttons = shallow_copy(default_values.buttons)
    end
  else
    properties.buttons = shallow_copy(default_values.buttons)
    main_menu.show_titlebar = true
    local left, top, right, bottom = reaper.my_getViewport(0, 0, 0, 0, 0, 0, 0, 0, 0)
    w = 0.1*(right-left)
    h = w
    x = 0.5*(right-left) - 0.5*w
    y = 0.5*(bottom-top) - 0.5*h
  end

  tt_apply_bar_bg()

  gfx.init(script.title, w, h, dock, x, y)
  script.win_id = reaper.JS_Window_FindTop(script.title, 1)
  GUI.dock = dock
  GUI.x = x
  GUI.y = y
  GUI.w = w
  GUI.h = h
  GUI.bg_col_r, GUI.bg_col_g, GUI.bg_col_b = color_int_to_rgb(GUI.bg_col_int)
  gfx.setfont(1, tt_font(properties.buttons.font), properties.buttons.font_size)
  update_small_font()
  gui_w, gui_h = gfx.w, gfx.h
  last_gui_w, last_gui_h = gui_w, gui_h

  last_proj_change_count = reaper.GetProjectStateChangeCount(0)
  script.project_id, script.project_filename = EnumProjects(-1, "")

  main_frame = Frames:create_new()
  main_frame.type = "main frame"
  search_box = Edit_boxes:create_new()
  search_box.fnt_sz = properties.buttons.font_size
  search_box:set_h_by_font_size()
  create_new_from_selection_shortcut_btn()
  create_folder_action_buttons()
  create_master_button()
  create_all_button()

  local button_count, no_tags = restore_button_states()
  if no_tags then tt_apply_default_config() end
  if main_menu.show_titlebar then
    set_window_style("", true)
  else
    set_window_style("WS_BORDER", true)
    _, GUI.win_x, GUI.win_y, GUI.win_w, GUI.win_h = gfx.dock(-1,0,0,0,0)
  end
  update_button_positions()
end

------------------------------------------------------------
function on_lmb_down()
  local act_elem = GUI.active_element
  if mouse.last_cap&1 == 0 then
    local curr_time = os.clock()
    mouse.lmb_down_time = curr_time
    mouse.ox, mouse.oy = mouse.x, mouse.y
    mouse.ox_screen, mouse.oy_screen = mouse.x_screen, mouse.y_screen
    _, GUI.win_x, GUI.win_y, GUI.win_w, GUI.win_h = gfx.dock(-1,0,0,0,0)
    if curr_time - mouse.lmb_up_time < 0.25 then
      on_lmb_double_click()
    end
  elseif act_elem and act_elem.type == "main frame" and mouse.moved and (mouse.x_screen ~= mouse.ox_screen or mouse.y_screen ~= mouse.oy_screen) then
    if not GUI.drag and(abs(mouse.x_screen - mouse.ox_screen) > GUI.drag_start_offset or
                        abs(mouse.y_screen - mouse.oy_screen) > GUI.drag_start_offset) then
      GUI.drag = true
      mouse.ox_screen = mouse.x_screen
      mouse.oy_screen = mouse.y_screen
    end
    if GUI.drag then
      if gfx.dock(-1)&1 == 1 then
      gfx.dock(0)
        GUI.win_x, GUI.win_y = floor(mouse.x_screen-0.5*GUI.win_w + 0.5), floor(mouse.y_screen-0.5*GUI.win_h + 0.5)
        if not main_menu.show_titlebar then
          set_window_style("WS_BORDER", true)
        else
          set_window_style("", true)
        end
      elseif gfx.dock(-1)&1 == 0 then
        local new_x = GUI.win_x-mouse.ox_screen+mouse.x_screen
        local new_y = GUI.win_y-mouse.oy_screen+mouse.y_screen
        reaper.JS_Window_Move(script.win_id, new_x, new_y)
      end
    end
  end
end

------------------------------------------------------------
function on_lmb_up()
  mouse.lmb_up_time = os.clock()
  local dock, x, y, w, h =  gfx.dock(-1,0,0,0,0)
  if GUI.drag and gfx.dock(-1)&1 == 0 then
    reaper.PreventUIRefresh(1)

    local wx1, wy1, wx2, wy2
    local got_rect = false
    if reaper.JS_Window_GetRect and script.win_id then
      got_rect, wx1, wy1, wx2, wy2 = reaper.JS_Window_GetRect(script.win_id)
    end
    if not got_rect then
      wx1, wy1, wx2, wy2 = x, y, x+w, y+h
    end

    local left, top, right, bottom =
      get_monitor_workarea_for_rect(wx1, wy1, wx2-wx1, wy2-wy1)
    local ml, mt, mr, mb = get_main_monitor_workarea()
    local on_main_monitor = same_monitor_rect(left, top, right, bottom, ml, mt, mr, mb)

    if on_main_monitor then
      local edge = 2
      if wx1 <= left + edge and wy1 > top + edge then
        gfx.dock(1*256+1)
        reaper.Main_OnCommand(41599, 0)
      elseif wy1 <= top + edge then
        gfx.dock(2*256+1)
        reaper.Main_OnCommand(41600, 0)
      elseif wx2 >= right - edge and wx1 <= right and wy1 > top + edge then
        gfx.dock(3*256+1)
        reaper.Main_OnCommand(41601, 0)
      end
    end
    reaper.PreventUIRefresh(-1)
    local dock_state, x, y, w, h = gfx.dock(-1,0,0,0,0)
    if dock_state > -1 then
      GUI.dock = dock_state
    end
    store_state()
  end
  if GUI.drag then
    GUI.drag = false
  end
  if GUI.focus_arrange_view then
    local ae = GUI.active_element
    if not search_box.is_focused and not GUI.edit_box_has_focus and not (ae and ae.type == "edit box") then
      setCursorContext()
    end
  end
end

------------------------------------------------------------
function on_lmb_double_click()
  if GUI.active_element and GUI.active_element.type == "main frame" then
    main_menu.show_only_tagged_tracks = not main_menu.show_only_tagged_tracks
    update_visibility()
  end
end

------------------------------------------------------------

------------------------------------------------------------
function on_rmb_down()
  if mouse.last_cap&2 == 0 then
    mouse.rmb_down_time = os.clock()
    mouse.ox, mouse.oy = mouse.x, mouse.y
    mouse.ox_screen, mouse.ox_screen = mouse.x, mouse.y
  end
end

------------------------------------------------------------
function on_rmb_up()
  mouse.rmb_up_time = os.clock()
  if GUI.drag then
    GUI.drag = false
  end
  if GUI.active_element and GUI.active_element.type == "main frame" then
    show_main_menu()
  end
  if GUI.focus_arrange_view and not RuleEditor.just_opened then
    local ae = GUI.active_element
    if not search_box.is_focused and not GUI.edit_box_has_focus and not (ae and ae.type == "edit box") then
      if script.is_linux then
        GUI.pending_focus_arrange = true
      else
        setCursorContext()
      end
    end
  end
end

------------------------------------------------------------
-- One place to change the font size (Ctrl+wheel and the Settings slider)
function tt_set_font_size(n)
  local p = properties.buttons
  p.font_size = math.max(13, math.min(40, floor(n + 0.5)))
  gfx.setfont(1, tt_font(p.font), p.font_size)
  update_small_font()
  update_all_buttons_w()
  local sb = GUI.elements.edit_boxes[1]
  if sb then sb.fnt_sz = p.font_size; sb:set_h_by_font_size() end
  update_button_positions()
  store_state()
end

function on_mouse_wheel_up() tt_set_font_size(properties.buttons.font_size + 1) end
function on_mouse_wheel_down() tt_set_font_size(properties.buttons.font_size - 1) end

------------------------------------------------------------
function get_mod_keys()
  mouse.ctrl = mouse.cap&4==4
  mouse.shift = mouse.cap&8==8
  mouse.alt = mouse.cap&16==16
end

------------------------------------------------------------
function get_mouse_btn_states()
  get_mod_keys()
  return mouse.cap&1==1, mouse.cap&2==2, mouse.cap&64==64
end

------------------------------------------------------------
function get_mouse_cursor_context()
  local mb = GUI.elements.master_button
  if mb and main_menu.show_master_button and mb:mouseIN() then
    return mb, 1
  end
  local allb = GUI.elements.all_button
  if allb and main_menu.show_all_button and allb:mouseIN() then return allb, 1 end
  if main_menu.show_folder_buttons then
    for i, ab in ipairs(GUI.elements.folder_action_buttons or {}) do
      if ab:mouseIN() then return ab, i end
    end
  end
  if main_menu.show_search_box then
    local sb = GUI.elements.edit_boxes
    for i=1, #sb do
      local eb = sb[i]
      if eb:mouseIN() then
        return eb, i
      end
    end
  end
  do

    local ft = GUI.elements.buttons.folder_type
    local st = GUI.elements.buttons.selection_type
    local btn_add_new = GUI.elements.extra_buttons[1]

    for i=1, #ft do
      local btn = ft[i]
      if not btn.hidden and btn:mouseIN() then
        return btn, i
      end
    end

    for i=1, #st do
      local btn = st[i]
      if not btn.hidden and btn:mouseIN() then
        return btn, i
      end
    end
    if main_menu.show_plus_button ~= false and btn_add_new:mouseIN() and reaper.GetSelectedTrack(0, 0) then
      return btn_add_new, 1
    end
  end

  if main_frame:mouseIN() then
    return main_frame, 1
  end
  return nil
end

------------------------------------------------------------
function get_mouse_state()
  mouse.x_screen, mouse.y_screen = reaper.GetMousePosition()
  local js = reaper.JS_Mouse_GetState(0xFF)
  local g = gfx.mouse_cap
  local over_win = gfx.mouse_x >= 0 and gfx.mouse_x < gfx.w and gfx.mouse_y >= 0 and gfx.mouse_y < gfx.h
  mouse.click_outside = js & 3 ~= 0 and g & 3 == 0 and not over_win
  if mouse.click_outside then
    Edit_boxes:remove_focus()
    Edit_boxes:set_toggle_state(false)
  end
  mouse.cap = (g & 0x43) | ((js | g) & 0x3C)
  mouse.x, mouse.y = gfx.mouse_x, gfx.mouse_y

  mouse.wheel = gfx.mouse_wheel
  mouse.moved = mouse.x_screen ~= mouse.last_x_screen or mouse.y_screen ~= mouse.last_y_screen
  mouse.lmb_down, mouse.rmb_down = get_mouse_btn_states()
  mouse.down = mouse.lmb_down or mouse.rmb_down
  if mouse.last_cap & 0x43 == 0 and mouse.down then
    GUI.active_element, GUI.active_element_index = get_mouse_cursor_context()
  end
  if mouse.lmb_down then
    on_lmb_down()
  elseif mouse.last_cap&1 == 1 then
    on_lmb_up()
  elseif mouse.rmb_down then
    on_rmb_down()
  elseif mouse.last_cap&2 == 2 then
    on_rmb_up()
  elseif mouse.wheel ~= 0 then
    if mouse.ctrl or gfx.mouse_cap & 4 == 4 then
      if mouse.wheel > 0 then on_mouse_wheel_up() else on_mouse_wheel_down() end
    else
      local step = (gfx.texth + properties.buttons.pad_y) * 3
      tag_scroll_by(mouse.wheel > 0 and -step or step)
    end
  end
end

------------------------------------------------------------
-- Resize grip for the floating window on Linux
local function resize_grip_enabled()
  return script.is_linux and gfx.dock(-1)&1 == 0 and reaper.JS_Window_Resize ~= nil
end

local function mouse_in_resize_grip()
  local s = resize_grip.size
  return gfx.mouse_x >= gfx.w - s and gfx.mouse_x <= gfx.w
     and gfx.mouse_y >= gfx.h - s and gfx.mouse_y <= gfx.h
end

-- Returns true while the grip owns the mouse (other mouse handling is skipped)
local function handle_resize_grip()
  local g = resize_grip
  if not resize_grip_enabled() then
    g.active = false
    g.wait_release = false
    return false
  end

  if g.active then
    if reaper.JS_Mouse_GetState(1) & 1 == 1 then
      local mx, my = reaper.GetMousePosition()
      local nw = math.max(g.min_w, g.start_w + (mx - g.start_mx))
      local nh = math.max(g.min_h, g.start_h + (my - g.start_my))
      if nw ~= g.last_w or nh ~= g.last_h then
        reaper.JS_Window_Resize(script.win_id, nw, nh)
        g.last_w, g.last_h = nw, nh
      end
    else
      g.active = false
      g.wait_release = true
      store_state()
    end
    return true
  end

  if g.wait_release then
    if gfx.mouse_cap & 3 ~= 0 then return true end
    g.wait_release = false
  end

  if gfx.mouse_cap & 1 == 1 and mouse.last_cap & 1 == 0 and mouse_in_resize_grip() then
    script.win_id = reaper.JS_Window_FindTop(script.title, 1) or script.win_id
    local ok, l, t, r, b = reaper.JS_Window_GetRect(script.win_id)
    if not ok then return false end
    g.start_w, g.start_h = r - l, b - t
    g.last_w, g.last_h = g.start_w, g.start_h
    g.start_mx, g.start_my = reaper.GetMousePosition()
    g.active = true
    return true
  end
  return false
end

local function draw_resize_grip()
  if not resize_grip_enabled() then return end
  local s = resize_grip.size
  local a = (resize_grip.active or mouse_in_resize_grip()) and 0.9 or 0.45
  gfx.set(1, 1, 1, a)
  local x2, y2 = gfx.w - 2, gfx.h - 2
  for i = 1, 3 do
    local o = i * 4
    gfx.line(x2 - o, y2, x2, y2 - o)
  end
end

------------------------------------------------------------
------------------------------------------------------------

local Matcher = require "matcher"

RuleTags = {}
RuleTags.MODE_KEYS     = { "substring", "glob", "regex" }
RuleTags.MODE_LABELS   = { "Contains", "Glob", "Regex" }
RuleTags.FILTERS       = { "", "folder", "children", "instrument", "midi_in", "midi_items", "audio_items",
                           "bus", "unnamed" }
RuleTags.FILTER_LABELS = { "none", "is a folder track", "is inside a folder", "has an instrument",
                           "has a MIDI input", "has MIDI items", "has audio items",
                           "has receives", "has no name" }

local function rt_index_of(list, v)
  for i = 1, #list do
    if list[i] == v then return i end
  end
  return 1
end

function RuleTags.new_rule()
  return { pattern = "", mode = "substring", ci = true, filter = "", children = false, parent = false,
           invert = false, color = nil }
end

-- Plain copy with only known fields and values (used for saved data too)
function RuleTags.sanitize(r)
  r = type(r) == "table" and r or {}
  local out = RuleTags.new_rule()
  if type(r.pattern) == "string" then out.pattern = r.pattern end
  if r.mode == "substring" or r.mode == "glob" or r.mode == "regex" then out.mode = r.mode end
  if r.ci ~= nil then out.ci = r.ci and true or false end
  for _, k in ipairs(RuleTags.FILTERS) do
    if r.filter == k then out.filter = k end
  end
  out.children = r.children and true or false
  out.parent = r.parent and true or false
  out.invert = r.invert and true or false
  if math.type(r.color) == "integer" or type(r.color) == "number" then
    out.color = math.floor(r.color) & 0xFFFFFF
  end
  return out
end

-- Returns a matcher, or true (empty pattern = every name), or nil, err, pos
function RuleTags.compile(r)
  if r.pattern == "" then return true end
  return Matcher.compile(r.mode, r.pattern, r.ci)
end

local function fx_is_instrument(tr, fx)
  local ok, typ = reaper.TrackFX_GetNamedConfigParm(tr, fx, "fx_type")
  if ok and typ:match("i$") then return true end
  local ok2, orig = reaper.TrackFX_GetNamedConfigParm(tr, fx, "original_name")
  if ok2 and orig:match("^%w+i:") then return true end
  local _, name = reaper.TrackFX_GetFXName(tr, fx, "")
  if name:match("^%w+i:") then return true end
  return false, not (ok and typ ~= "")
end

function track_has_instrument(tr)
  if reaper.TrackFX_GetInstrument(tr) > -1 then return true end
  local unknown = false
  local function scan(fx, depth)
    local yes, unk = fx_is_instrument(tr, fx)
    if yes then return true end
    if reaper.TrackFX_GetOffline(tr, fx) then unknown = true end
    local okt, typ = reaper.TrackFX_GetNamedConfigParm(tr, fx, "fx_type")
    local okc, cnt = reaper.TrackFX_GetNamedConfigParm(tr, fx, "container_count")
    cnt = okc and tonumber(cnt) or 0
    if okt and typ == "Container" and cnt == 0 then unknown = true end
    if cnt > 0 and depth < 8 then
      for i = 0, cnt - 1 do
        local oki, addr = reaper.TrackFX_GetNamedConfigParm(tr, fx, "container_item." .. i)
        addr = oki and tonumber(addr)
        if addr and scan(addr, depth + 1) then return true end
      end
    elseif unk then
      unknown = true
    end
    return false
  end
  for fx = 0, reaper.TrackFX_GetCount(tr) - 1 do
    if scan(fx, 0) then return true end
  end
  if unknown then
    local ok, chunk = reaper.GetTrackStateChunk(tr, "", false)
    if ok and chunk:find('<%w+ "%w+i:') then return true end
  end
  return false
end

local function rt_track_passes_filter(tr, name, f)
  if f == "" then return true end
  if f == "unnamed" then return name == "" end
  if f == "folder" then return reaper.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH") == 1 end
  if f == "children" then return reaper.GetParentTrack(tr) ~= nil end
  if f == "instrument" then return track_has_instrument(tr) end
  if f == "midi_in" then
    local rec = reaper.GetMediaTrackInfo_Value(tr, "I_RECINPUT")
    return rec >= 0 and (math.floor(rec) & 4096) ~= 0
  end
  if f == "bus" then return reaper.GetTrackNumSends(tr, -1) > 0 end
  if f == "midi_items" or f == "audio_items" then
    local want_midi = f == "midi_items"
    for j = 0, reaper.CountTrackMediaItems(tr) - 1 do
      local take = reaper.GetActiveTake(reaper.GetTrackMediaItem(tr, j))
      if take then
        if reaper.TakeIsMIDI(take) then
          if want_midi then
            local _, notes, ccs, sysex = reaper.MIDI_CountEvts(take)
            if (notes or 0) + (ccs or 0) + (sysex or 0) > 0 then return true end
          end
        elseif not want_midi then
          local src = reaper.GetMediaItemTake_Source(take)
          if src then
            local typ = reaper.GetMediaSourceType(src, "")
            local len = reaper.GetMediaSourceLength(src)
            if typ ~= "" and typ ~= "EMPTY" and (len or 0) > 0 then return true end
          end
        end
      end
    end
    return false
  end
  return false
end

-- Tracks of the current project that the rule matches, in track order
function RuleTags.match(r)
  local tracks, guids = {}, {}
  local m, err, errpos = RuleTags.compile(r)
  if not m then return tracks, guids, false, err, errpos end
  local timed_out = false
  local depth = 0
  local children_of = nil
  for i = 0, reaper.CountTracks(0) - 1 do
    local tr = reaper.GetTrack(0, i)
    if children_of and depth <= children_of then children_of = nil end
    local hit
    if children_of ~= nil then
      hit = not r.invert
    else
      local _, name = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
      local ok, why = true, nil
      if m ~= true then ok, why = m:test(name) end
      if why == "budget" then timed_out = true; ok = true end
      if r.invert then
        if ok and r.children and reaper.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH") == 1 then
          children_of = depth
        end
        hit = (not ok) and rt_track_passes_filter(tr, name, r.filter)
        if why == "budget" then hit = false end
      else
        if why == "budget" then ok = false end
        hit = ok and rt_track_passes_filter(tr, name, r.filter)
        if hit and r.children and reaper.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH") == 1 then
          children_of = depth
        end
      end
    end
    if hit then
      tracks[#tracks + 1] = tr
      guids[#guids + 1] = reaper.GetTrackGUID(tr)
    end
    depth = depth + reaper.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH")
  end
  return tracks, guids, timed_out
end

-- Recompute the tracks of one rule tag
function RuleTags.key(r)
  return table.concat({ r.mode or "", r.pattern or "", tostring(r.ci), r.filter or "",
                        tostring(r.children), tostring(r.invert) }, "\0")
end

function RuleTags.refresh(btn)
  local tracks, guids, timed_out, err, errpos = RuleTags.match(btn.rule)
  local old = table.concat(btn.track_guids or {}, ",")
  btn.tracks, btn.track_guids = tracks, guids
  btn.match_timed_out, btn.match_err, btn.match_errpos = timed_out, err, errpos
  btn.rt_key, btn.stale = RuleTags.key(btn.rule), false
  return table.concat(guids, ",") ~= old
end

function RuleTags.refresh_if_needed(btn)
  if btn.rt_key ~= RuleTags.key(btn.rule) or btn.stale then return RuleTags.refresh(btn) end
  return false
end

------------------------------------------------------------
------------------------------------------------------------
RuleStore = {}
RuleStore.dir = script.dir .. "/presets"

local function rs_read(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local s = f:read("a")
  f:close()
  return s
end

-- Writes a file safely (temporary file, then rename)
local function rs_write(path, text)
  local tmp = path .. ".tmp"
  local f = io.open(tmp, "w")
  if not f then
    reaper.ShowConsoleMsg("Lolol Track Tags: cannot write " .. tmp .. "\n")
    return false
  end
  f:write(text)
  f:close()
  if not os.rename(tmp, path) then
    os.remove(path)
    if not os.rename(tmp, path) then
      reaper.ShowConsoleMsg("Lolol Track Tags: cannot save " .. path .. "\n")
      return false
    end
  end
  return true
end

function rule_buttons_in_order()
  local list = {}
  for _, b in ipairs(GUI.elements.buttons.selection_type or {}) do
    if b.type == "rule" and not b.removed then list[#list + 1] = b end
  end
  table.sort(list, function(a, b)
    local pa, pb = a.rule_pos or 0, b.rule_pos or 0
    if pa ~= pb then return pa < pb end
    return tostring(a.id) < tostring(b.id)
  end)
  return list
end

-- The rules are part of the project: saving them = saving the buttons
function rules_save_global()
  store_btns()
  return true
end

function rules_flush()
  if RuleEditor and RuleEditor.dirty_at then
    RuleEditor.dirty_at = nil
    store_btns()
  end
end

-- Create rule tag buttons from a list of rules
function rules_create_buttons(list, states)
  states = states or {}
  for i, e in ipairs(list) do
    local btn = Buttons:create_new("rule")
    btn.id = e.id
    btn.lbl = e.lbl
    btn.rule = RuleTags.sanitize(e.rule)
    btn.visible = e.visible ~= false
    btn.rule_pos = i
    btn.toggle_state = (btn.visible and states[e.id] == true) or false
    btn.excluded = btn.visible and states[e.id] == "ex" or false
    btn.required = btn.visible and states[e.id] == "req" or false
    RuleTags.refresh(btn)
    btn.lbl_w, btn.lbl_h = gfx.measurestr(btn.lbl)
    btn:update_w_by_lbl_w()
  end
  return #list
end

------------------------------------------------------------
------------------------------------------------------------
local CONFIG_EXT = ".ttconf"
local CONFIG_FILTER = "Track Tags configuration (*.ttconf)\0*.ttconf\0All files (*.*)\0*.*\0\0"
local CONFIG_MENU_KEYS = { "button_ordering", "show_closest_parent",
                           "show_titlebar", "show_search_box", "show_folder_buttons",
                           "show_master_button", "show_track_count", "keep_pinned_visible", "show_all_button",
                           "show_type_icons", "show_plus_button", "bar_bg_custom", "bar_bg_theme", "bar_bg_color",
                           "tag_text_left", "hidden_alpha" }

local function config_project_basename()
  local _, fn = reaper.EnumProjects(-1, "")
  local base = (fn or ""):match("([^/\\]+)$") or ""
  base = base:gsub("%.[Rr][Pp][Pp]$", "")
  return base ~= "" and base or "Track Tags"
end

local function config_track_ref(tr)
  local _, name = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
  return { guid = reaper.GetTrackGUID(tr), name = name }
end

-- The data part of config_save, also used for undo snapshots (for_undo: + on/off states)
function config_build_data(for_undo)
  local data = { kind = "Track Tags configuration", version = 1,
                 main_menu = {}, properties = {}, buttons = {}, manual_order = {} }
  for _, k in ipairs(CONFIG_MENU_KEYS) do data.main_menu[k] = main_menu[k] end
  for k, v in pairs(properties.buttons) do data.properties[k] = v end
  for _, id in ipairs(GUI.manual_order or {}) do data.manual_order[#data.manual_order + 1] = id end
  local function add(btn)
    if btn.removed then return end
    local e = { type = btn.type, id = btn.id, lbl = btn.lbl, custom_color = btn.custom_color,
                anchor_id = btn.anchor_id, before = btn.before, slot = btn.slot }
    if for_undo then e.toggle_state, e.required, e.excluded = btn.toggle_state, btn.required, btn.excluded end
    if btn.type ~= "rule" then e.visible = btn.visible ~= false end
    if btn.type == "rule" then
      e.rule = RuleTags.sanitize(btn.rule)
      e.visible = btn.visible ~= false
      e.rule_pos = btn.rule_pos
    elseif btn.type == "folder parent" then
      if reaper.ValidatePtr(btn.tracks[1], "MediaTrack*") then e.tracks = { config_track_ref(btn.tracks[1]) } end
    elseif btn.type == "selection" then
      e.tracks = {}
      for _, tr in ipairs(btn.tracks) do
        if reaper.ValidatePtr(tr, "MediaTrack*") then e.tracks[#e.tracks + 1] = config_track_ref(tr) end
      end
    end
    data.buttons[#data.buttons + 1] = e
  end
  for _, b in ipairs(GUI.elements.buttons.folder_type or {}) do add(b) end
  for _, b in ipairs(GUI.elements.buttons.selection_type or {}) do add(b) end
  return data
end

function config_save()
  local data = config_build_data(false)
  reaper.RecursiveCreateDirectory(RuleStore.dir, 0)
  local ok, path = reaper.JS_Dialog_BrowseForSaveFile("Save Track Tags configuration", RuleStore.dir,
                                                       config_project_basename() .. CONFIG_EXT, CONFIG_FILTER)
  if ok ~= 1 or not path or path == "" then return end
  if not path:lower():match("%.ttconf$") then path = path .. CONFIG_EXT end
  if reaper.file_exists(path) and reaper.ShowMessageBox("This file already exists:\n" .. path
       .. "\n\nReplace it?", "Lolol Track Tags", 1) ~= 1 then
    return
  end
  if rs_write(path, pickle(data)) then
    TT_LAST_CONFIG = path:match("[^/\\]+$")
    reaper.ShowMessageBox("Configuration saved (" .. #data.buttons .. " items):\n" .. path, "Lolol Track Tags", 0)
  end
end

function config_load()
  reaper.RecursiveCreateDirectory(RuleStore.dir, 0)
  local ok, path = reaper.JS_Dialog_BrowseForOpenFiles("Load Track Tags configuration", RuleStore.dir, "",
                                                        CONFIG_FILTER, false)
  if ok ~= 1 or not path or path == "" then return end
  local okp, data = pcall(unpickle, rs_read(path) or "")
  if not okp or type(data) ~= "table" or data.kind ~= "Track Tags configuration" or type(data.buttons) ~= "table" then
    reaper.ShowMessageBox("This file is not a readable Track Tags configuration:\n" .. path, "Lolol Track Tags", 0)
    return
  end
  if reaper.ShowMessageBox("Replace the whole Track Tags configuration of this project with:\n" .. path .. " ?",
       "Lolol Track Tags", 1) ~= 1 then
    return
  end
  tt_undo_push("load configuration")
  TT_LAST_CONFIG = path:match("[^/\\]+$")
  local created, missing = config_apply_data(data, false)
  local msg_txt = "Configuration loaded: " .. created .. " tags."
  if #missing > 0 then
    msg_txt = msg_txt .. "\n\n" .. #missing .. " tag(s) not created (no matching track in this project):\n"
              .. table.concat(missing, ", ")
  end
  reaper.ShowMessageBox(msg_txt, "Lolol Track Tags", 0)
end

TT_DEFAULT_KEY = "default_config"
function tt_default_config_path()
  local p = reaper.GetExtState(TT_GLOBAL_SECTION, TT_DEFAULT_KEY)
  return p ~= "" and p or nil
end

local function tt_read_config_file(path)
  local okp, data = pcall(unpickle, rs_read(path) or "")
  if okp and type(data) == "table" and data.kind == "Track Tags configuration" and type(data.buttons) == "table" then
    return data
  end
  return nil
end

function tt_apply_default_config()
  local path = tt_default_config_path()
  if not path or not reaper.file_exists(path) then return false end
  local data = tt_read_config_file(path)
  if not data then return false end
  TT_NO_DIRTY = true
  local ok, err = pcall(config_apply_data, data, false, true)
  TT_NO_DIRTY = false
  if not ok then reaper.ShowConsoleMsg("Lolol Track Tags: default configuration not applied\n" .. tostring(err) .. "\n") end
  return ok
end

function tt_choose_default_config()
  reaper.RecursiveCreateDirectory(RuleStore.dir, 0)
  local ok, path = reaper.JS_Dialog_BrowseForOpenFiles("Default Track Tags configuration", RuleStore.dir, "",
                                                        CONFIG_FILTER, false)
  if ok ~= 1 or not path or path == "" then return end
  if not tt_read_config_file(path) then
    reaper.ShowMessageBox("This file is not a readable Track Tags configuration:\n" .. path, "Lolol Track Tags", 0)
    return
  end
  reaper.SetExtState(TT_GLOBAL_SECTION, TT_DEFAULT_KEY, path, true)
  local n = #GUI.elements.buttons.folder_type + #GUI.elements.buttons.selection_type
  if n == 0 and reaper.ShowMessageBox("This project has no tags.\n\nGive it the default configuration now?",
                                      "Lolol Track Tags", 4) == 6 then
    tt_undo_push("default configuration")
    tt_apply_default_config()
  end
end

function config_apply_data(data, for_undo, tags_only)
  local by_name = {}
  for i = 0, reaper.CountTracks(0) - 1 do
    local tr = reaper.GetTrack(0, i)
    local _, name = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
    if name ~= "" then
      by_name[name] = by_name[name] or {}
      table.insert(by_name[name], tr)
    end
  end
  local function find_tracks(ref, folder_only)
    if type(ref) ~= "table" then return {} end
    local tr = type(ref.guid) == "string" and reaper.BR_GetMediaTrackByGUID(0, ref.guid) or nil
    if reaper.ValidatePtr(tr, "MediaTrack*") then return { tr } end
    local out = {}
    for _, t in ipairs(by_name[ref.name or ""] or {}) do
      if not folder_only or reaper.GetMediaTrackInfo_Value(t, "I_FOLDERDEPTH") == 1 then out[#out + 1] = t end
    end
    return out
  end

  rules_flush()
  GUI.elements.buttons = { folder_type = {}, selection_type = {} }
  local created, missing = 0, {}
  for _, e in ipairs(data.buttons) do
    if type(e) == "table" then
      local lbl = (type(e.lbl) == "string" and e.lbl ~= "") and e.lbl or "Tag"
      local color = type(e.custom_color) == "number" and (math.floor(e.custom_color) & 0xFFFFFF) or nil
      if e.type == "separator" then
        local btn = Buttons:create_new("separator")
        btn.id = e.id or btn.id
        btn.anchor_id, btn.before = e.anchor_id, e.before
        btn.lbl = type(e.lbl) == "string" and e.lbl or ""
        btn.visible = e.visible ~= false
        btn.toggle_state = false
        btn:update_lbl_size()
        btn:update_w_by_lbl_w()
      elseif e.type == "rule" then
        local rid = e.id or reaper.genGuid()
        rules_create_buttons({ { id = rid, lbl = lbl, rule = RuleTags.sanitize(e.rule),
                                 visible = e.visible ~= false } },
                             (for_undo and e.toggle_state) and { [rid] = true } or {})
        local btn = GUI.elements.buttons.selection_type[#GUI.elements.buttons.selection_type]
        btn.rule_pos = e.rule_pos
        btn.slot = tag_free_slot(e.slot)
        if for_undo then btn.required, btn.excluded = e.required, e.excluded end
        created = created + 1
      elseif e.type == "folder parent" or e.type == "selection" then
        local tracks, seen = {}, {}
        for _, ref in ipairs(type(e.tracks) == "table" and e.tracks or {}) do
          for _, tr in ipairs(find_tracks(ref, e.type == "folder parent")) do
            if not seen[tr] then seen[tr] = true; tracks[#tracks + 1] = tr end
          end
          if e.type == "folder parent" and #tracks > 0 then break end
        end
        if #tracks == 0 then
          missing[#missing + 1] = lbl
        else
          local btn = Buttons:create_new(e.type)
          btn.id = e.id or btn.id
          btn.lbl = lbl
          btn.custom_color = color
          btn.slot = tag_free_slot(e.slot)
          btn.toggle_state = (for_undo and e.toggle_state) or false
          if for_undo then btn.required, btn.excluded = e.required, e.excluded end
          btn.visible = e.visible ~= false
          for _, tr in ipairs(tracks) do
            btn.tracks[#btn.tracks + 1] = tr
            btn.track_guids[#btn.track_guids + 1] = reaper.GetTrackGUID(tr)
          end
          if e.type == "folder parent" then update_child_tracks(tracks[1], btn, 1) end
          btn:update_lbl_size()
          btn:update_w_by_lbl_w()
          created = created + 1
        end
      end
    end
  end
  GUI.manual_order = {}
  for _, id in ipairs(type(data.manual_order) == "table" and data.manual_order or {}) do
    if type(id) == "string" then GUI.manual_order[#GUI.manual_order + 1] = id end
  end

  if not for_undo and not tags_only then
  for _, k in ipairs(CONFIG_MENU_KEYS) do
    if type(data.main_menu) == "table" and data.main_menu[k] ~= nil then main_menu[k] = data.main_menu[k] end
  end
  if type(data.properties) == "table" then
    for k in pairs(default_values.buttons) do
      if data.properties[k] ~= nil then properties.buttons[k] = data.properties[k] end
    end
  end
  gfx.setfont(1, tt_font(properties.buttons.font), properties.buttons.font_size)
  update_small_font()
  search_box.fnt_sz = properties.buttons.font_size
  search_box:set_h_by_font_size()
  if main_menu.show_titlebar then set_window_style("", true) else set_window_style("WS_BORDER", true) end
  if RuleEditor then RuleEditor.sel_id, RuleEditor.edit_gen = nil, (RuleEditor.edit_gen or 0) + 1 end
  end
  if (for_undo or tags_only) and RuleEditor then RuleEditor.edit_gen = (RuleEditor.edit_gen or 0) + 1 end

  remove_obsolete_buttons()
  update_all_buttons_w()
  sort_buttons()
  update_button_positions()
  update_buttons_color()
  update_visibility()
  store_state()
  store_btns()
  return created, missing
end

------------------------------------------------------------
TT_UNDO_MAX = 30
TT_UNDO = { proj = nil, undo = {}, redo = {} }
local function tt_undo_check_project()
  local proj = reaper.EnumProjects(-1, "")
  if TT_UNDO.proj ~= proj then TT_UNDO.proj, TT_UNDO.undo, TT_UNDO.redo = proj, {}, {} end
end

function tt_undo_push(label)
  tt_undo_check_project()
  local u = TT_UNDO.undo
  u[#u + 1] = { label = label, data = config_build_data(true) }
  if #u > TT_UNDO_MAX then table.remove(u, 1) end
  TT_UNDO.redo = {}
end

local function tt_undo_step(from, to)
  tt_undo_check_project()
  local st = table.remove(from)
  if not st then return end
  to[#to + 1] = { label = st.label, data = config_build_data(true) }
  rules_flush()
  config_apply_data(st.data, true)
end
function tt_undo() tt_undo_step(TT_UNDO.undo, TT_UNDO.redo) end
function tt_redo() tt_undo_step(TT_UNDO.redo, TT_UNDO.undo) end
function tt_undo_label() tt_undo_check_project(); local t = TT_UNDO.undo[#TT_UNDO.undo]; return t and t.label end
function tt_redo_label() tt_undo_check_project(); local t = TT_UNDO.redo[#TT_UNDO.redo]; return t and t.label end

-- What the rules look at, for every track (name, folder, FX, items, MIDI input, receives)
local function rules_project_signature()
  local t = {}
  for i = 0, reaper.CountTracks(0) - 1 do
    local tr = reaper.GetTrack(0, i)
    local _, nm = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
    t[#t + 1] = tostring(tr) .. "\1" .. nm .. "\1" .. reaper.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH")
      .. "\1" .. reaper.TrackFX_GetCount(tr) .. "\1" .. reaper.CountTrackMediaItems(tr)
      .. "\1" .. reaper.GetMediaTrackInfo_Value(tr, "I_RECINPUT") .. "\1" .. reaper.GetTrackNumSends(tr, -1)
  end
  return table.concat(t, "\0")
end
RULES_FULL_EVERY = 5

-- Recompute every rule tag
function rule_tags_on_project_change()
  local sig, now = rules_project_signature(), reaper.time_precise()
  if sig == GUI.rules_sig and now - (GUI.rules_full or 0) < RULES_FULL_EVERY then return false end
  GUI.rules_sig, GUI.rules_full = sig, now
  local changed, active_changed = false, false
  for _, b in ipairs(GUI.elements.buttons.selection_type or {}) do
    if b.type == "rule" and b.rule and not b.removed then
      if b.visible == false then
        b.stale = true
      elseif RuleTags.refresh(b) then
        changed = true
        if b.toggle_state then active_changed = true end
      end
    end
  end
  if not changed then return true end
  sort_buttons()
  update_button_positions()
  update_buttons_color()
  if active_changed then update_visibility() end
  return true
end

------------------------------------------------------------
------------------------------------------------------------

RuleEditor = { open = false, tester = { mode = "substring", pattern = "", subject = "" } }

local ImGui = nil
local theme = nil
local RT_FONT_SIZE = 14
local RT_EXT = "lolo_TrackTags"
local RT_TITLE = "Lolol Track Tags"

local RT_ROW_PAD_Y = 0.18
local function rt_push_rows(ctx, FS)
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_FramePadding,
                     math.floor(FS * theme.PAD_X + 0.5), math.floor(FS * RT_ROW_PAD_Y + 0.5))
end
local function rt_pop_rows(ctx) ImGui.PopStyleVar(ctx) end

------------------------------------------------------------ Lolol look and launch with REAPER
local TTL = { ACCENT = 0xE0934A }   -- accent colour, from the theme

-- Thin edge around a colour swatch (last item), dark on a light colour, light on a dark one,
-- so the swatch stays visible whatever the colour of the window behind it
function TTL.swatch_outline(ctx, rgb)
  local x0, y0 = ImGui.GetItemRectMin(ctx)
  local x1, y1 = ImGui.GetItemRectMax(ctx)
  if not x0 then return end
  rgb = tonumber(rgb) or 0
  local lum = (0.299 * ((rgb >> 16) & 255) + 0.587 * ((rgb >> 8) & 255) + 0.114 * (rgb & 255)) / 255
  local col = lum > 0.5 and 0x202020FF or 0xB4B4B4FF
  local round = ImGui.GetStyleVar(ctx, ImGui.StyleVar_FrameRounding)
  ImGui.DrawList_AddRect(ImGui.GetWindowDrawList(ctx), x0, y0, x1, y1, col, round, 0, 1)
end

TTL.TITLE_PAD = "    "   -- part of the name under which ImGui keeps the window: do not change it

-- System window frame of the Tags and Help windows (Linux only, on at the first use)
TTL.linux = not (script.os:find("^Win") or script.os:find("^OSX") or script.os:find("^mac"))
TTL.frame = TTL.linux and reaper.GetExtState(RT_EXT, "system_frame") ~= "0"
function TTL.apply_frame(ctx)
  if TTL.frame_ctx == ctx and TTL.frame_now == TTL.frame then return end
  TTL.frame_ctx, TTL.frame_now = ctx, TTL.frame
  pcall(function() ImGui.SetConfigVar(ctx, ImGui.ConfigVar_ViewportsNoDecoration, TTL.frame and 0 or 1) end)
end
-- The system draws the title bar: a second one is not needed
function TTL.frame_flag(docked) return TTL.frame and not docked and ImGui.WindowFlags_NoTitleBar or 0 end

-- "Launch with REAPER": a small marked block in Scripts/__startup.lua that runs this script
-- when REAPER starts. Nothing else in __startup.lua is touched.
TTL.START_BEGIN = "-- Lolol_Track Tags BEGIN"     -- same markers as the other Lolol scripts
TTL.START_END   = "-- Lolol_Track Tags END"
-- markers of 0.9.32 and older, still recognised (and replaced, see TTL.startup_migrate)
TTL.OLD_BEGIN = "-- >>> Lolol Track Tags (added by the script, do not edit)"
TTL.OLD_END   = "-- <<< Lolol Track Tags"
function TTL.startup_file()
  local sep = package.config:sub(1, 1)
  return reaper.GetResourcePath() .. sep .. "Scripts" .. sep .. "__startup.lua"
end
function TTL.startup_read()
  local fh = io.open(TTL.startup_file(), "r"); if not fh then return "" end
  local txt = fh:read("a"); fh:close(); return txt or ""
end
function TTL.startup_enabled()
  local txt = TTL.startup_read()
  return txt:find(TTL.START_BEGIN, 1, true) ~= nil or txt:find(TTL.OLD_BEGIN, 1, true) ~= nil
end
-- Block written with the old markers: only its two marker lines are replaced
function TTL.startup_migrate()
  local txt = TTL.startup_read()
  local a, a2 = txt:find(TTL.OLD_BEGIN, 1, true); if not a then return end
  local b, b2 = txt:find(TTL.OLD_END, a2 + 1, true); if not b then return end
  txt = txt:sub(1, a - 1) .. TTL.START_BEGIN .. txt:sub(a2 + 1, b - 1) .. TTL.START_END .. txt:sub(b2 + 1)
  local fh = io.open(TTL.startup_file(), "w"); if not fh then return end
  fh:write(txt); fh:close()
end
function TTL.startup_set(on)
  local txt = TTL.startup_read()
  for _, m in ipairs({ { TTL.START_BEGIN, TTL.START_END }, { TTL.OLD_BEGIN, TTL.OLD_END } }) do
    local a = txt:find(m[1], 1, true)
    if a then
      local _, b = txt:find(m[2], a, true)
      if b then
        if txt:sub(b + 1, b + 1) == "\n" then b = b + 1 end
        txt = txt:sub(1, a - 1) .. txt:sub(b + 1)
      end
    end
  end
  if on then
    local _, _, _, cmd = reaper.get_action_context()
    local name = reaper.ReverseNamedCommandLookup(cmd)
    if not name or name == "" then return false end
    if txt ~= "" and txt:sub(-1) ~= "\n" then txt = txt .. "\n" end
    txt = txt .. TTL.START_BEGIN .. "\n"
      .. ('reaper.Main_OnCommand(reaper.NamedCommandLookup("_%s"), 0)\n'):format(name)
      .. TTL.START_END .. "\n"
  end
  local fh = io.open(TTL.startup_file(), "w"); if not fh then return false end
  fh:write(txt); fh:close()
  return true
end

-- once, when the script starts (TTL exists from here on)
TTL.startup_migrate()


-- Minimum window size, like Lolol_Startup Actions
local function rt_need(w, h)
  local E = RuleEditor
  if w then E.need_w = math.max(E.need_w or 0, w) end
  if h then E.need_h = math.max(E.need_h or 0, h) end
end
-- After the last item of a row (extra: room taken on the right, e.g. a scrollbar)
local function rt_need_row(ctx, extra)
  local x2 = ImGui.GetItemRectMax(ctx)
  local padx = ImGui.GetStyleVar(ctx, ImGui.StyleVar_WindowPadding)
  rt_need(x2 - (RuleEditor.win_x or 0) + padx + (extra or 0), nil)
end
-- The content of a tab needs min_h pixels from the cursor down
local function rt_need_height(ctx, min_h)
  local _, y = ImGui.GetCursorScreenPos(ctx)
  local _, pady = ImGui.GetStyleVar(ctx, ImGui.StyleVar_WindowPadding)
  rt_need(nil, y - (RuleEditor.win_y or 0) + min_h + pady)
end
local RT_SAVE_DELAY = 0.5
local RT_COL_DIM, RT_COL_OK, RT_COL_ERR, RT_COL_WARN = 0x9A9A9A, 0x5FB36A, 0xC2413B, 0xD9A441
local function rt_rgba(rgb, a) return ((rgb & 0xFFFFFF) << 8) | (a or 0xFF) end

-- Colour theme and text size of the windows, kept in REAPER's ExtState
TTL.theme_id = reaper.GetExtState(RT_EXT, "theme")
if TTL.theme_id == "" then TTL.theme_id = "slate" end
TTL.font_size = math.max(10, math.min(28, floor(tonumber(reaper.GetExtState(RT_EXT, "text_size")) or RT_FONT_SIZE)))
TTL.last_dock = floor(tonumber(reaper.GetExtState(RT_EXT, "last_dock")) or -1)
if TTL.last_dock > -1 or TTL.last_dock < -16 then TTL.last_dock = -1 end

function TTL.apply_theme()
  if TTL.theme_now == TTL.theme_id then return end
  TTL.theme_now = TTL.theme_id
  local look = TTL.look
  look.set(TTL.themes.get(TTL.theme_id))
  TTL.ACCENT = look.accent
  RT_COL_DIM, RT_COL_OK, RT_COL_ERR, RT_COL_WARN = look.dim, look.ok, look.err, look.warn
end

-- Title bar of Settings and Help, as high as in the other Lolol scripts: around their Begin only
function TTL.push_thin_title(ctx) ImGui.PushStyleVar(ctx, ImGui.StyleVar_FramePadding, 4, 3) end

-- Keyboard focus of the window being drawn
function TTL.has_focus(ctx) return ImGui.IsWindowFocused(ctx, ImGui.FocusedFlags_ChildWindows) end
-- Escape, when it was not for a text being typed or an open menu (TTL.was_busy: one frame ago)
function TTL.escape(ctx) return not TTL.was_busy and ImGui.IsKeyPressed(ctx, ImGui.Key_Escape, false) end
-- Button at the right end of the current line
function TTL.right_button(ctx, label, w)
  ImGui.SetCursorPosX(ctx, ImGui.GetCursorPosX(ctx) + math.max(0, ImGui.GetContentRegionAvail(ctx) - w))
  return theme.button(label, w)
end

function TTL.toggle_dock() TTL.ask_dock = RuleEditor.docked and 0 or TTL.last_dock end

local function rt_load_imgui()
  if ImGui == nil then
    ImGui = false
    if reaper.ImGui_GetBuiltinPath then
      package.path = reaper.ImGui_GetBuiltinPath() .. "/?.lua;" .. package.path
      local ok, api = pcall(function() return require "imgui" "0.10" end)
      if ok and api then
        ImGui = api
        theme = require "theme"
        TTL.themes, TTL.look = require "themes", require "look"
        TTL.look.init(ImGui)
      end
    end
  end
  return ImGui
end

------------------------------------------------------------ rule list helpers
-- Rule tags in row order (rule_pos)
local function rt_rules()
  return rule_buttons_in_order()
end

-- Manual sorting: the order of the rule tags (rule_pos) follows the bar order
local function rt_sync_rule_pos()
  sync_manual_order()
  local by_id = {}
  for _, b in ipairs(rt_rules()) do by_id[b.id] = b end
  local k = 0
  for _, id in ipairs(GUI.manual_order or {}) do
    local b = by_id[id]
    if b then k = k + 1; b.rule_pos = k end
  end
end

------------------------------------------------------------ rows of the tag tables
function tt_tag_rgb(b)
  local custom = (b.type == "rule" and b.rule and b.rule.color) or b.custom_color
  if custom then return math.floor(custom) & 0xFFFFFF end
  if not main_menu.use_track_color then return nil end
  for _, tr in ipairs(b.tracks or {}) do
    if reaper.ValidatePtr(tr, "MediaTrack*") then
      local c = reaper.GetTrackColor(tr)
      if c ~= 0 then
        local r, g, bl = reaper.ColorFromNative(c)
        return (r << 16) | (g << 8) | bl
      end
    end
    if b.type ~= "rule" then break end
  end
  return nil
end

TT_DEFAULT_RGB = 0x707C89
local function rt_row_text_push(ctx, row)
  if row.text_col and not row.pushed then ImGui.PushStyleColor(ctx, ImGui.Col_Text, row.text_col); row.pushed = true end
end
local function rt_row_text_pop(ctx, row)
  if row.pushed then ImGui.PopStyleColor(ctx); row.pushed = false end
end

local function rt_row_begin(ctx, b)
  local row = {}
  local _, y = ImGui.GetCursorScreenPos(ctx)
  row.top = y
  local br, bg, bb = floor(GUI.bg_col_r * 255 + 0.5), floor(GUI.bg_col_g * 255 + 0.5), floor(GUI.bg_col_b * 255 + 0.5)
  if b.type == "separator" then
    ImGui.TableSetBgColor(ctx, ImGui.TableBgTarget_RowBg0, (br << 24) | (bg << 16) | (bb << 8) | 0xFF)
    row.text_col = (0.299 * br + 0.587 * bg + 0.114 * bb) / 255 > 0.6 and 0x101010FF or 0xFFFFFFFF
    rt_row_text_push(ctx, row)
    return row
  end
  local hidden = b.visible == false
  local ha = math.max(0.2, math.min(1, tonumber(main_menu.hidden_alpha) or 0.55))
  if hidden then
    row.text_col = (ImGui.GetStyleColor(ctx, ImGui.Col_Text) & ~0xFF) | floor(ha * 255 + 0.5)
    rt_row_text_push(ctx, row)
  end
  -- the name is drawn on the colour of the bar, whatever the theme of the window
  row.name_col = ((0.299 * br + 0.587 * bg + 0.114 * bb) / 255 > 0.6 and 0x10101000 or 0xF0F0F000)
                 | (hidden and floor(ha * 255 + 0.5) or 0xFF)
  local rgb = tt_tag_rgb(b) or TT_DEFAULT_RGB
  if rgb then
    local r, g, bl = (rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255
    if hidden then
      r, g, bl = floor(br + (r - br) * ha + 0.5), floor(bg + (g - bg) * ha + 0.5), floor(bb + (bl - bb) * ha + 0.5)
    end
    row.rgba = (r << 24) | (g << 16) | (bl << 8) | 0xFF
    local lum = (0.299 * r + 0.587 * g + 0.114 * bl) / 255
    row.icon_col = lum > 0.67 and 0x1A1A1AFF or 0xF5F5F5FF
  end
  return row
end

-- Plain text on a row (dim: secondary text)
local function rt_row_text(ctx, row, txt, dim)
  if dim then
    ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), txt)
  else
    ImGui.Text(ctx, txt)
  end
end

-- End of a row (after its last column): a white frame around a selected row
local function rt_row_end(ctx, row, selected, clip_top)
  rt_row_text_pop(ctx, row)
  if not selected then return end
  local _, cpy = ImGui.GetStyleVar(ctx, ImGui.StyleVar_CellPadding)
  local y1 = row.top - cpy
  local y2 = row.top + ImGui.GetFrameHeight(ctx) + cpy
  local wx, wy = ImGui.GetWindowPos(ctx)
  local ww, wh = ImGui.GetWindowSize(ctx)
  if ImGui.GetScrollMaxY(ctx) > 0 then ww = ww - ImGui.GetStyleVar(ctx, ImGui.StyleVar_ScrollbarSize) end
  local dl = ImGui.GetWindowDrawList(ctx)
  ImGui.DrawList_PushClipRect(dl, wx, math.max(clip_top or wy, wy), wx + ww, wy + wh, false)
  ImGui.DrawList_AddRect(dl, wx + 1, y1 + 1, wx + ww - 1, y2 - 1, 0xFFFFFFFF, 0, 0, 2)
  ImGui.DrawList_PopClipRect(dl)
end

-- right-click on the row (anywhere on it, fields included)
local function rt_row_right_clicked(ctx, row)
  if not ImGui.IsMouseClicked(ctx, ImGui.MouseButton_Right) then return false end
  if not ImGui.IsWindowHovered(ctx) then return false end
  local _, cpy = ImGui.GetStyleVar(ctx, ImGui.StyleVar_CellPadding)
  local _, my = ImGui.GetMousePos(ctx)
  return my >= row.top - cpy and my < row.top + ImGui.GetFrameHeight(ctx) + cpy
end

-- Selection of the rows
local function rt_click_select(ctx, list, b)
  local E = RuleEditor
  E.multi = E.multi or {}
  if ImGui.IsKeyDown(ctx, ImGui.Mod_Ctrl) then
    if E.multi[b.id] then E.multi[b.id] = nil else E.multi[b.id] = true end
    E.sel_anchor = b.id
  elseif ImGui.IsKeyDown(ctx, ImGui.Mod_Shift) and E.sel_anchor then
    local i1, i2
    for i, x in ipairs(list) do
      if x.id == E.sel_anchor then i1 = i end
      if x == b then i2 = i end
    end
    E.multi = {}
    if i1 and i2 then
      if i1 > i2 then i1, i2 = i2, i1 end
      for i = i1, i2 do E.multi[list[i].id] = true end
    else
      E.multi[b.id], E.sel_anchor = true, b.id
    end
  else
    E.multi, E.sel_anchor = { [b.id] = true }, b.id
  end
  E.sel_id = b.id
end

-- A field of a row is used: that row becomes the selection, unless it is already in it
local function rt_select_row(b)
  local E = RuleEditor
  if not (E.multi and E.multi[b.id]) then E.multi, E.sel_anchor = { [b.id] = true }, b.id end
  E.sel_id = b.id
end

-- The rows a change applies to: every selected row of the list if b is selected, else b alone
local function rt_kind_ok(x, kind)
  return not kind or x.type == kind or (kind == "tag" and x.type ~= "separator")
end
local function rt_targets(list, b, kind)
  local E = RuleEditor
  local out = {}
  if not (E.multi and E.multi[b.id]) then
    if rt_kind_ok(b, kind) then out[1] = b end
    return out
  end
  for _, x in ipairs(list) do
    if E.multi[x.id] and rt_kind_ok(x, kind) then out[#out + 1] = x end
  end
  return out
end

-- Every tag of the bar and its separators, in the bar order
function tt_all_rows()
  local f_btns = GUI.elements.buttons.folder_type or {}
  local s_btns = GUI.elements.buttons.selection_type or {}
  local list = {}
  if main_menu.button_ordering == 3 then
    sync_manual_order()
    local by_id = {}
    for _, b in ipairs(f_btns) do by_id[b.id] = b end
    for _, b in ipairs(s_btns) do by_id[b.id] = b end
    for _, id in ipairs(GUI.manual_order or {}) do
      local b = by_id[id]
      if b and not b.removed then list[#list + 1] = b end
    end
    return list
  end
  local seen = {}
  for _, b in ipairs(GUI.visual_order or {}) do
    if not b.removed and not seen[b] then list[#list + 1] = b; seen[b] = true end
  end
  for _, src in ipairs({ f_btns, s_btns }) do
    for _, b in ipairs(src) do
      if b.type ~= "separator" and not b.removed and not seen[b] then list[#list + 1] = b; seen[b] = true end
    end
  end
  return list
end

RT_LIST_KINDS = { { "rule", "Rule tags", "r" }, { "selection", "Selection tags", "s" }, { "folder parent", "Folder tags", "f" } }
local function rt_filter_get()
  local E = RuleEditor
  if not E.flt then
    local v = reaper.GetExtState(RT_EXT, "list_filter")
    E.flt = { rule = v:sub(1, 1) ~= "0", selection = v:sub(2, 2) ~= "0", ["folder parent"] = v:sub(3, 3) ~= "0" }
  end
  return E.flt
end
local function rt_filter_save()
  local f = rt_filter_get()
  reaper.SetExtState(RT_EXT, "list_filter", (f.rule and "1" or "0") .. (f.selection and "1" or "0")
                     .. (f["folder parent"] and "1" or "0"), true)
end
local function rt_filter_show(kind)
  local f = rt_filter_get()
  if f[kind] == false then f[kind] = true; rt_filter_save() end
end

-- Names of a tag's tracks (at most maxn)
local function tt_track_names(b, maxn)
  local names = {}
  for i, tr in ipairs(b.tracks or {}) do
    if i > maxn then names[#names + 1] = "..."; break end
    if reaper.ValidatePtr(tr, "MediaTrack*") then
      local _, nm = reaper.GetTrackName(tr)
      names[#names + 1] = nm
    end
  end
  return table.concat(names, ", ")
end

function tt_move_ids(moved, target)
  if main_menu.button_ordering ~= 3 or #moved == 0 then return false end
  sync_manual_order()
  local order = GUI.manual_order
  local is_moved = {}
  for _, b in ipairs(moved) do is_moved[b.id] = true end
  if is_moved[target.id] then return false end
  local ti, fi
  for i, id in ipairs(order) do
    if id == target.id then ti = i end
    if id == moved[1].id then fi = i end
  end
  if not ti or not fi then return false end
  local rest = {}
  for _, id in ipairs(order) do
    if not is_moved[id] then rest[#rest + 1] = id end
  end
  local pos
  for i, id in ipairs(rest) do
    if id == target.id then pos = (ti > fi) and i + 1 or i; break end
  end
  if not pos then return false end
  local new = {}
  for i = 1, pos - 1 do new[#new + 1] = rest[i] end
  for _, b in ipairs(moved) do new[#new + 1] = b.id end
  for i = pos, #rest do new[#new + 1] = rest[i] end
  GUI.manual_order = new
  return true
end

-- Kind icon (the shapes of the bar), drawn in a table cell
local function rt_draw_type_icon(dl, kind, x, cy, sz, col)
  local shapes = TAG_TYPE_ICONS[kind]
  if not shapes then return end
  local u = sz / 10
  for _, sh in ipairs(shapes) do
    if sh[1] == "rect" then
      ImGui.DrawList_AddRectFilled(dl, x + sh[2] * u, cy + sh[3] * u, x + sh[4] * u, cy + sh[5] * u, col)
    elseif sh[1] == "tri" then
      ImGui.DrawList_AddTriangleFilled(dl, x + sh[2] * u, cy + sh[3] * u, x + sh[4] * u, cy + sh[5] * u,
                                       x + sh[6] * u, cy + sh[7] * u, col)
    else
      ImGui.DrawList_AddQuadFilled(dl, x + sh[2] * u, cy + sh[3] * u, x + sh[4] * u, cy + sh[5] * u,
                                   x + sh[6] * u, cy + sh[7] * u, x + sh[8] * u, cy + sh[9] * u, col)
    end
  end
end

-- First column: grip (drag = move) and place in the bar
local function rt_grip_zone(ctx, id, w, b, can_move, why)
  ImGui.PushStyleColor(ctx, ImGui.Col_Header, 0x00000000)
  ImGui.PushStyleColor(ctx, ImGui.Col_HeaderHovered, 0x00000000)
  ImGui.PushStyleColor(ctx, ImGui.Col_HeaderActive, 0x00000000)
  local clicked = ImGui.Selectable(ctx, id, false, ImGui.SelectableFlags_None, w, ImGui.GetFrameHeight(ctx))
  ImGui.PopStyleColor(ctx, 3)
  local hovered = ImGui.IsItemHovered(ctx)
  if ImGui.IsItemHovered(ctx, ImGui.HoveredFlags_ForTooltip)
     and not ImGui.IsMouseDragging(ctx, ImGui.MouseButton_Left) then
    ImGui.SetTooltip(ctx, can_move and "Drag: move  \u{00B7}  Click: select (Ctrl / Shift: several)  \u{00B7}  Right-click: menu"
                                    or (why or ""))
  end
  local drop
  if can_move then
    if ImGui.BeginDragDropSource(ctx) then
      ImGui.SetDragDropPayload(ctx, "TT_ROWS", b.id)
      ImGui.Text(ctx, b.type == "separator" and ("separator " .. (b.lbl or "")) or (b.lbl or ""))
      ImGui.EndDragDropSource(ctx)
    end
    if ImGui.BeginDragDropTarget(ctx) then
      local rv, payload = ImGui.AcceptDragDropPayload(ctx, "TT_ROWS")
      if rv and payload and payload ~= b.id then drop = payload end
      ImGui.EndDragDropTarget(ctx)
    end
  end
  if TTL.quiet then hovered = false end
  if hovered then RuleEditor.grip_hot = b.id end
  return clicked, drop, hovered
end

local RT_GRIP_MARGIN = 6
local function rt_grip_zone2(ctx, cx, cy, box_x, b, can_move, why)
  local w = box_x and (box_x - cx - RT_GRIP_MARGIN) or 0
  if box_x and w < 4 then return end
  ImGui.SetCursorScreenPos(ctx, cx, cy)
  return rt_grip_zone(ctx, "##grip2", w, b, can_move, why)
end

local function rt_row_handle(ctx, row, b, num, can_move, why, numw)
  local fh = ImGui.GetFrameHeight(ctx)
  local x, y = ImGui.GetCursorScreenPos(ctx)
  local clicked, drop, hovered = rt_grip_zone(ctx, "##grip", 0, b, can_move, why)
  hovered = hovered or RuleEditor.grip_hot_prev == b.id
  local dl = ImGui.GetWindowDrawList(ctx)
  local fg = ImGui.GetStyleColor(ctx, ImGui.Col_Text)
  local gcol = (fg & ~0xFF) | (can_move and (hovered and 0xFF or 0xB0) or 0x50)
  local d = math.max(2, floor(fh * 0.11 + 0.5))
  local gx, gy = floor(x + 2), floor(y + fh * 0.5 - d * 2.5 + 0.5)
  for i = 0, 2 do
    for j = 0, 1 do
      ImGui.DrawList_AddRectFilled(dl, gx + j * d * 2, gy + i * d * 2, gx + j * d * 2 + d, gy + i * d * 2 + d, gcol)
    end
  end
  local th = ImGui.GetTextLineHeight(ctx)
  local nx = gx + d * 3 + 5
  if num then
    local s = tostring(num)
    local sw = ImGui.CalcTextSize(ctx, s)
    ImGui.DrawList_AddText(dl, nx + (numw or sw) - sw, y + (fh - th) * 0.5, fg, s)
  end
  return clicked, drop
end

------------------------------------------------------------ undo
-- ONE undo history for the window and the bar (tt_undo_push / tt_undo / tt_redo)
local function rt_push_undo(coalesce_key, label)
  local E = RuleEditor
  if coalesce_key and E.coalesce == coalesce_key then return end
  E.coalesce = coalesce_key
  tt_undo_push(label or "edit tags")
end

-- Apply the changes to Track Tags (buttons, layout, track visibility) and schedule a save
local function rt_after_change(visibility_changed)
  local need_vis = visibility_changed or false
  remove_obsolete_buttons()
  for _, b in ipairs(rt_rules()) do
    if b.visible == false and b.toggle_state then
      b.toggle_state = false
      need_vis = true
    end
    if b.toggle_state then need_vis = true end
    if b.rt_key ~= RuleTags.key(b.rule) or (b.stale and b.visible ~= false) then RuleTags.refresh(b) end
    b:update_lbl_size()
    b:update_w_by_lbl_w()
  end
  if main_menu.button_ordering == 3 then rt_sync_rule_pos() end
  update_all_buttons_w()
  sort_buttons()
  update_button_positions()
  update_buttons_color()
  if need_vis then update_visibility() end
  RuleEditor.dirty_at = reaper.time_precise()
  RuleEditor.edit_gen = (RuleEditor.edit_gen or 0) + 1
end

------------------------------------------------------------ row operations
local function rt_new_rule_button(lbl, rule, pos)
  local b = Buttons:create_new("rule")
  b.lbl = tt_unique_name(lbl, b)
  b.rule = RuleTags.sanitize(rule)
  b.visible = true
  b.toggle_state = false
  b.rule_pos = pos
  return b
end

local function tt_place_after(new_id, after_id)
  if main_menu.button_ordering ~= 3 or not after_id then return end
  sync_manual_order()
  local order = GUI.manual_order
  for i = #order, 1, -1 do
    if order[i] == new_id then table.remove(order, i) end
  end
  for i, id in ipairs(order) do
    if id == after_id then table.insert(order, i + 1, new_id); return end
  end
  order[#order + 1] = new_id
end

-- Where new items go: under the last selected row shown in the list
local function rt_insert_point()
  local E = RuleEditor
  local last
  for _, b in ipairs(E.last_rows or {}) do
    if E.multi and E.multi[b.id] then last = b.id end
  end
  return last
end

local function rt_select_new(made, first)
  local E = RuleEditor
  E.multi = made
  if first then E.sel_id, E.sel_anchor, E.scroll_to = first, first, first end
end

local function rt_add_rule()
  local after = rt_insert_point()
  rt_push_undo(nil, "create rule tag")
  rt_filter_show("rule")
  local rules = rt_rules()
  local b = rt_new_rule_button("Tag " .. tostring(#rules + 1), RuleTags.new_rule(), #rules + 1)
  tt_place_after(b.id, after)
  rt_select_new({ [b.id] = true }, b.id)
  rt_after_change(false)
end

local function rt_add_separator()
  if main_menu.button_ordering ~= 3 then return end
  local after = rt_insert_point()
  rt_push_undo(nil, "insert separator")
  local sep = Buttons:create_new("separator")
  sep.lbl = ""
  sep.toggle_state = false
  sep:update_lbl_size()
  sep:update_w_by_lbl_w()
  tt_place_after(sep.id, after)
  rt_select_new({ [sep.id] = true }, sep.id)
  update_button_positions()
  store_btns()
end

local function rt_add_from_selection()
  local after = rt_insert_point()
  local b = create_button_from_selection()
  if not b then return end
  rt_filter_show("selection")
  tt_place_after(b.id, after)
  rt_select_new({ [b.id] = true }, b.id)
  update_button_positions()
  store_btns()
end

-- Button "+ Folder tag": the folders without a tag, the selected ones first
local function rt_folder_menu(ctx, FS)
  ImGui.SetNextWindowSizeConstraints(ctx, FS * 14, 0, FS * 40, FS * 32)
  if not ImGui.BeginPopup(ctx, "foldermenu") then return end
  if ImGui.IsKeyPressed(ctx, ImGui.Key_Escape, false) then ImGui.CloseCurrentPopup(ctx) end
  local folders = tt_missing_folders()
  local pick
  if #folders == 0 then
    ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), "Every folder track already has its tag")
  else
    local any = false
    for i, f in ipairs(folders) do
      if f.selected then
        any = true
        if ImGui.Selectable(ctx, "Selected folder: " .. f.name .. "##sel" .. i) then pick = f.tr end
      end
    end
    if any then ImGui.Separator(ctx) end
    ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), "Choose a folder")
    for i, f in ipairs(folders) do
      if ImGui.Selectable(ctx, ("    "):rep(f.depth) .. f.name .. "##f" .. i) then pick = f.tr end
    end
    ImGui.Separator(ctx)
    if ImGui.Selectable(ctx, ("All folders (%d)..."):format(#folders)) then pick = #folders end
  end
  ImGui.EndPopup(ctx)
  if not pick then return end
  if type(pick) == "number" then
    if create_all_folder_tags(pick) then rt_filter_show("folder parent") end
    return
  end
  local after = rt_insert_point()
  local b = create_folder_tag(pick)
  if not b then return end
  rt_filter_show("folder parent")
  tt_place_after(b.id, after)
  rt_select_new({ [b.id] = true }, b.id)
  update_button_positions()
  store_btns()
end

-- Remove rows (tags and separators)
local function rt_remove(list)
  if #list == 0 then return end
  if #list > 1 and reaper.ShowMessageBox(("Warning: %d items will be removed.\n\nContinue?"):format(#list),
                                         "Lolol Track Tags", 1) ~= 1 then
    return
  end
  local one = list[1]
  tt_undo_push(#list > 1 and ("remove %d items"):format(#list)
               or (one.type == "separator" and "remove separator" or ("remove tag " .. (one.lbl or ""))))
  local s_btns = GUI.elements.buttons.selection_type
  for _, t in ipairs(list) do
    if t.type == "separator" then
      for i = #s_btns, 1, -1 do
        if s_btns[i] == t then table.remove(s_btns, i) end
      end
    else
      t.removed, t.toggle_state = true, false
      t.tracks, t.track_guids = {}, {}
    end
    rule_editor_forget(t)
  end
  rt_after_change(true)
  store_btns()
end

-- Operations chosen in the table (after it is drawn)
local function rt_apply_pending(p)
  if not p then return end
  local E = RuleEditor
  if p.op == "move" then
    local rows = E.last_rows or {}
    local dragged
    for _, b in ipairs(rows) do
      if b.id == p.id then dragged = b end
    end
    if not dragged then return end
    local moved = rt_targets(rows, dragged)
    for _, b in ipairs(moved) do
      if b == p.target then return end
    end
    tt_undo_push(#moved > 1 and "move rows" or "move tag")
    if tt_move_ids(moved, p.target) then
      rt_after_change(false)
      store_btns()
    end
  elseif p.op == "dup" then
    rt_push_undo(nil, "duplicate tags")
    local made, first = {}, nil
    for _, src in ipairs(p.list) do
      local b
      local base = (src.lbl or "Tag"):gsub("%s+%d+$", "")
      if base == "" then base = src.lbl or "Tag" end
      if src.type == "rule" then
        b = rt_new_rule_button(base, src.rule, 0)
      elseif src.type == "selection" then
        b = Buttons:create_new("selection")
        b.lbl = tt_unique_name(base, b)
        for _, tr in ipairs(src.tracks or {}) do
          if reaper.ValidatePtr(tr, "MediaTrack*") then
            b.tracks[#b.tracks + 1] = tr
            b.track_guids[#b.track_guids + 1] = reaper.GetTrackGUID(tr)
          end
        end
        b.custom_color = src.custom_color
        b.toggle_state = false
      end
      if b then
        b.visible = src.visible ~= false
        b:update_lbl_size()
        b:update_w_by_lbl_w()
        tt_place_after(b.id, src.id)
        made[b.id] = true
        first = first or b.id
      end
    end
    rt_select_new(made, first)
    rt_after_change(false)
  elseif p.op == "copysel" then
    rt_push_undo(nil, "copy as selection tags")
    rt_filter_show("selection")
    local made, first = {}, nil
    for _, r in ipairs(p.list) do
      local tracks = r.tracks or {}
      if #tracks > 0 then
        local nb = Buttons:create_new("selection")
        nb.lbl = tt_unique_name(r.lbl, nb)
        for i, tr in ipairs(tracks) do
          nb.tracks[i] = tr
          nb.track_guids[i] = reaper.GetTrackGUID(tr)
        end
        nb.toggle_state = false
        nb:update_lbl_size()
        nb:update_w_by_lbl_w()
        tt_place_after(nb.id, r.id)
        made[nb.id] = true
        first = first or nb.id
      end
    end
    rt_select_new(made, first)
    rt_after_change(false)
  elseif p.op == "del" then
    rt_remove(p.list)
  end
end

local function rt_save_now()
  local E = RuleEditor
  if not E.dirty_at then return end
  E.dirty_at = nil
  store_btns()
  if rules_save_global() then
    E.toast, E.toast_at = "Saved", reaper.time_precise()
  else
    E.toast, E.toast_at = "Not saved -- see the REAPER console", reaper.time_precise()
  end
end

------------------------------------------------------------ open / close
local function rt_ensure_ctx()
  local E = RuleEditor
  if E.ctx and ImGui.ValidatePtr(E.ctx, "ImGui_Context*") then return end
  E.ctx = ImGui.CreateContext("Track Tags rules")
  E.type_imgs, E.type_img_ctx = nil, nil
  E.font = ImGui.CreateFont("sans-serif")
  ImGui.Attach(E.ctx, E.font)
  theme.init(ImGui, E.ctx)
  E.geom_applied, E.geom_frames = false, 0
end

function rule_editor_close()
  local E = RuleEditor
  rt_save_now()
  E.open = false
  E.help_open, E.settings = false, nil
  E.ctx, E.font = nil, nil
end

-- Called when a tag is removed from the Track Tags window
function rule_editor_forget(btn)
  if RuleEditor.sel_id == btn.id then RuleEditor.sel_id = nil end
  if RuleEditor.multi then RuleEditor.multi[btn.id] = nil end
end

-- btn = nil: just open (adds a first rule when there is none)
function rule_editor_open(btn)
  if not rt_load_imgui() then
    reaper.ShowMessageBox("The tags window needs the ReaImGui extension, version 0.10 or newer.\n\n"
      .. "Extensions > ReaPack > Browse packages: search for \"ReaImGui\", install or update it, then restart REAPER.",
      "Lolol Track Tags", 0)
    return
  end
  local E = RuleEditor
  rt_ensure_ctx()
  E.open = true
  E.geom_applied, E.geom_frames = false, 0
  E.just_opened = true
  GUI.pending_focus_arrange = false
  E.proj = reaper.EnumProjects(-1, "")
  if btn then
    E.sel_id, E.scroll_to = btn.id, btn.id
    E.multi, E.sel_anchor = { [btn.id] = true }, btn.id
    rt_filter_show(btn.type)
    E.tab_request = "tags"
  end
end

-- Open the tags window on a given tab ("rules" or "settings")
function rule_editor_open_tab(tab)
  rule_editor_open(nil)
  if RuleEditor.open then RuleEditor.tab_request = tab end
end

-- Gear button: open the tags window on the last tab used, or close it
function rule_editor_toggle_last_tab()
  local E = RuleEditor
  if E.open then E.close_requested = true; return end
  local last = reaper.GetExtState(RT_EXT, "last_tab")
  if last ~= "tags" and last ~= "syntax" and last ~= "overview" then
    last = "tags"
  end
  rule_editor_open_tab(last)
end

local function rt_remember_tab(key)
  if RuleEditor.last_tab ~= key then
    RuleEditor.last_tab = key
    reaper.SetExtState(RT_EXT, "last_tab", key, true)
  end
end

-- Main menu > New tag > Rule tag...: opens the window on a new rule
function rule_editor_new_rule()
  rule_editor_open_tab("tags")
  if not RuleEditor.open then return end
  rt_add_rule()
end

------------------------------------------------------------ table cells
local RT_MODE_HELP = "contains  -- plain text, nothing is interpreted\n" ..
                     "glob      -- * ? [abc], matches the WHOLE name\n" ..
                     "regex     -- full regular expression"

-- list = the rows of the table
local function rt_set_rule_field(list, b, key, v)
  local ts = rt_targets(list, b, "rule")
  local any = false
  for _, t in ipairs(ts) do
    if t.rule[key] ~= v then any = true end
  end
  if not any then return end
  rt_push_undo()
  for _, t in ipairs(ts) do t.rule[key] = v end
  rt_after_change(false)
end

local function rt_mode_combo(ctx, b, list)
  local r = b.rule
  local cur = RuleTags.MODE_LABELS[rt_index_of(RuleTags.MODE_KEYS, r.mode)]
  ImGui.SetNextItemWidth(ctx, -1)
  if ImGui.BeginCombo(ctx, "##mode", cur) then
    for i, m in ipairs(RuleTags.MODE_KEYS) do
      if ImGui.Selectable(ctx, RuleTags.MODE_LABELS[i], m == r.mode) then
        rt_set_rule_field(list, b, "mode", m)
      end
    end
    ImGui.EndCombo(ctx)
  end
  if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, RT_MODE_HELP) end
end

local function rt_filter_combo(ctx, b, list)
  local r = b.rule
  local fi = rt_index_of(RuleTags.FILTERS, r.filter)
  local preview = r.filter ~= "" and RuleTags.FILTER_LABELS[fi] or "--"
  ImGui.SetNextItemWidth(ctx, -1)
  if ImGui.BeginCombo(ctx, "##only", preview) then
    if ImGui.Selectable(ctx, "-- no filter --", r.filter == "") then
      rt_set_rule_field(list, b, "filter", "")
    end
    for i = 2, #RuleTags.FILTERS do
      local k = RuleTags.FILTERS[i]
      if ImGui.Selectable(ctx, RuleTags.FILTER_LABELS[i], r.filter == k) then
        rt_set_rule_field(list, b, "filter", k)
      end
    end
    ImGui.EndCombo(ctx)
  end
  if ImGui.IsItemHovered(ctx) then
    ImGui.SetTooltip(ctx, "An extra condition, on top of the pattern.\n" ..
                          "Leave the pattern empty to match on this alone.")
  end
end

local function rt_children_combo(ctx, b, list)
  local r = b.rule
  ImGui.SetNextItemWidth(ctx, -1)
  if ImGui.BeginCombo(ctx, "##children", r.children and "include" or "--") then
    if ImGui.Selectable(ctx, "--", not r.children) then
      rt_set_rule_field(list, b, "children", false)
    end
    ImGui.SetItemTooltip(ctx, "Only the tracks that the rule matches")
    if ImGui.Selectable(ctx, "include", r.children) then
      rt_set_rule_field(list, b, "children", true)
    end
    ImGui.SetItemTooltip(ctx, "A matched folder track brings all the tracks inside it")
    ImGui.EndCombo(ctx)
  end
  if ImGui.IsItemHovered(ctx) then
    ImGui.SetTooltip(ctx, "Children: when the rule matches a folder track,\n" ..
                          "include the tracks inside that folder too.")
  end
end

RT_SLOT_TIP = "Slot: the number of this tag for the keyboard shortcuts.\n" ..
              "In the Action List, search \"tag slot\" and give a shortcut to:\n" ..
              "Toggle tag slot (= left click), Scroll to tag slot (= right click, scroll only).\n" ..
              "The bar must be open, and the tag visible in it."

local function rt_slot_combo(ctx, b)
  ImGui.SetNextItemWidth(ctx, -1)
  if ImGui.BeginCombo(ctx, "##slot", b.slot and tostring(b.slot) or "--", ImGui.ComboFlags_HeightLarge) then
    local new
    if ImGui.Selectable(ctx, "--", not b.slot) then new = 0 end
    for i = 1, TT_SLOT_COUNT do
      local o = tag_in_slot(i)
      if ImGui.Selectable(ctx, o and (i .. "   (" .. (o.lbl or "") .. ")##" .. i) or tostring(i), b.slot == i) then
        new = i
      end
      if o and o ~= b then ImGui.SetItemTooltip(ctx, "Used by this tag: choosing it here takes it from there") end
    end
    ImGui.EndCombo(ctx)
    if new and new ~= (b.slot or 0) then
      rt_push_undo(nil, "tag slot")
      local o = new > 0 and tag_in_slot(new)
      if o then o.slot = nil end
      b.slot = new > 0 and new or nil
      RuleEditor.dirty_at = reaper.time_precise()
    end
  end
  if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, RT_SLOT_TIP) end
end

------------------------------------------------------------ rule table
------------------------------------------------------------ header row with a "show / hide all" box
local function rt_headers_row_vis(ctx, ncolumns, centred, vis_col, state, tips)
  local clicked
  ImGui.PushStyleColor(ctx, ImGui.Col_Text, TTL.look.C.accent)   -- as in Lolol_Action List
  ImGui.TableNextRow(ctx, ImGui.TableRowFlags_Headers)
  for c = 0, ncolumns - 1 do
    if ImGui.TableSetColumnIndex(ctx, c) then
      local name = ImGui.TableGetColumnName(ctx, c) or ""
      if c == vis_col then
        local ghost = theme.GHOST_CHECK_ALPHA
        if state == "mixed" then theme.GHOST_CHECK_ALPHA = 0 end
        local rv = theme.checkbox("##visall", state == true)
        theme.GHOST_CHECK_ALPHA = ghost
        if rv then clicked = (state ~= true) end
        if state == "mixed" then
          local x1, y1 = ImGui.GetItemRectMin(ctx)
          local _, y2 = ImGui.GetItemRectMax(ctx)
          local bs = y2 - y1
          local dl = ImGui.GetWindowDrawList(ctx)
          local th = math.max(2, math.floor(bs * 0.14 + 0.5))
          local cy = math.floor(y1 + bs * 0.5 - th * 0.5)
          ImGui.DrawList_AddRectFilled(dl, x1 + bs * 0.25, cy, x1 + bs * 0.75, cy + th,
                                       ImGui.GetStyleColor(ctx, ImGui.Col_CheckMark))
        end
        if ImGui.IsItemHovered(ctx) then
          ImGui.SetTooltip(ctx, state == true and "Hide every tag of this tab" or "Show every tag of this tab")
        end
        ImGui.SameLine(ctx)
        ImGui.TableHeader(ctx, name)
      else
        if centred[c] and name ~= "" then theme.center_text(name) end
        ImGui.TableHeader(ctx, name)
      end
      if tips and tips[c] and ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, tips[c]) end
    end
  end
  ImGui.PopStyleColor(ctx)
  return clicked
end

local function rt_vis_state(list)
  local on, off = 0, 0
  for _, b in ipairs(list) do
    if b.type ~= "separator" then
      if b.visible ~= false then on = on + 1 else off = off + 1 end
    end
  end
  if off == 0 then return true elseif on == 0 then return false else return "mixed" end
end

function rt_name_button_begin(ctx, row, b, isz)
  local x, y = ImGui.GetCursorScreenPos(ctx)
  local w = ImGui.GetContentRegionAvail(ctx)
  local h = ImGui.GetFrameHeight(ctx)
  local col = row.rgba or ((TT_DEFAULT_RGB << 8) | 0xFF)
  local p = properties.buttons
  local et = math.max(1, math.min(3, floor(tonumber(p.edge_thickness) or 2)))
  local rad = math.min(h * 0.5, (tonumber(p.edge_radius) or 30) / 100 * 0.5 * h)
  local bg = (floor(GUI.bg_col_r * 255 + 0.5) << 24) | (floor(GUI.bg_col_g * 255 + 0.5) << 16)
             | (floor(GUI.bg_col_b * 255 + 0.5) << 8) | 0xFF
  local dl = ImGui.GetWindowDrawList(ctx)
  local bw = floor(h * 0.64 + 0.5) + 6
  ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + h, bg, rad)
  ImGui.DrawList_AddRectFilled(dl, x, y, x + bw, y + h, col, rad, ImGui.DrawFlags_RoundCornersLeft)
  ImGui.DrawList_AddRect(dl, x + et * 0.5, y + et * 0.5, x + w - et * 0.5, y + h - et * 0.5, col, rad, 0, et)
  rt_draw_type_icon(dl, b.type, x + floor((bw - isz) * 0.5), y + h * 0.5, isz, row.icon_col or 0xF5F5F5FF)
  ImGui.SetCursorScreenPos(ctx, x + bw + 3, y)
  ImGui.SetNextItemWidth(ctx, math.max(10, w - bw - 3 - et - 2))
  ImGui.PushStyleColor(ctx, ImGui.Col_FrameBg, 0x00000000)
  ImGui.PushStyleColor(ctx, ImGui.Col_FrameBgHovered, 0xFFFFFF14)
  ImGui.PushStyleColor(ctx, ImGui.Col_FrameBgActive, 0x00000040)
end
function rt_name_button_end(ctx)
  ImGui.PopStyleColor(ctx, 3)
end

-- A dim dash in a column that does not concern this kind of tag
local function rt_dash(ctx)
  theme.center_text("-")
  ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM, 0x90), "-")
end

-- Row menu (right-click or ...): what each action does depends on the kinds selected
local function rt_row_menu(ctx, rows, b, results)
  local ts = rt_targets(rows, b)
  local tags, rules, dups = {}, {}, {}
  for _, t in ipairs(ts) do
    if t.type ~= "separator" then tags[#tags + 1] = t end
    if t.type == "rule" then rules[#rules + 1] = t end
    if t.type == "rule" or t.type == "selection" then dups[#dups + 1] = t end
  end
  local sels = rt_targets(rows, b, "selection")
  local all = {}
  for _, t in ipairs(tags) do
    local trs = (t.type == "rule" and results[t] and results[t].tracks) or t.tracks or {}
    for _, tr in ipairs(trs) do all[#all + 1] = tr end
  end
  local p
  if ImGui.MenuItem(ctx, #tags > 1 and ("Select their tracks (%d tags)"):format(#tags) or "Select its tracks",
                    nil, false, #all > 0) then
    tag_select_tracks({ tracks = all })
  end
  ImGui.Separator(ctx)
  if ImGui.MenuItem(ctx, #dups > 1 and ("Duplicate %d tags"):format(#dups) or "Duplicate", nil, false, #dups > 0) then
    p = { op = "dup", list = dups }
  end
  if ImGui.MenuItem(ctx, #rules > 1 and ("Copy %d rule tags as selection tags"):format(#rules)
                    or "Copy as selection tag", nil, false, #rules > 0) then
    p = { op = "copysel", list = rules }
  end
  if ImGui.MenuItem(ctx, "Update from the selected tracks", nil, false,
                    #ts == 1 and #sels == 1 and reaper.CountSelectedTracks(0) > 0) then
    tag_update_from_selection(sels[1])
  end
  ImGui.Separator(ctx)
  if ImGui.MenuItem(ctx, #ts > 1 and ("Remove %d items"):format(#ts) or "Remove") then
    p = { op = "del", list = ts }
  end
  return p
end

-- The table of every tag (and separator) of the bar
local function rt_draw_tags_table(ctx, FS, height, rows, nums, results, can_move, why)
  local E = RuleEditor
  local pending = nil
  local flags = theme.table_border_flags()
              | ImGui.TableFlags_RowBg | ImGui.TableFlags_ScrollY
              | ImGui.TableFlags_SizingStretchProp
              | ImGui.TableFlags_Resizable
  if not ImGui.BeginTable(ctx, "tags_all", 14, flags, 0, height) then return end
  rt_push_rows(ctx, FS)
  TTL.push_list(ctx)

  local NR = ImGui.TableColumnFlags_NoResize
  local FIX, STRETCH = ImGui.TableColumnFlags_WidthFixed | NR, ImGui.TableColumnFlags_WidthStretch | NR
  local NAME_W0 = FS * 12
  local ICON = theme.icon_size()
  local cpx = ImGui.GetStyleVar(ctx, ImGui.StyleVar_CellPadding)
  local MENU_W = ICON + 2 * cpx + 4
  local fh, th = ImGui.GetFrameHeight(ctx), ImGui.GetTextLineHeight(ctx)
  local maxn = 9
  for _, n in pairs(nums) do if n > maxn then maxn = n end end
  local numw = ImGui.CalcTextSize(ctx, tostring(maxn))
  local d = math.max(2, floor(fh * 0.11 + 0.5))
  local col0 = 2 + d * 3 + 5 + numw + 6
  local isz = max(6, floor(th * 0.8 + 0.5))
  local COL_W = ICON * 2 + theme.SWATCH_GAP + 2
  ImGui.TableSetupColumn(ctx, "#",                FIX, col0)
  ImGui.TableSetupColumn(ctx, "Visible",          FIX, FS * 5.2)
  ImGui.TableSetupColumn(ctx, "Name",             ImGui.TableColumnFlags_WidthFixed, NAME_W0)
  ImGui.TableSetupColumn(ctx, "Match",            FIX, FS * 6 + 6)
  ImGui.TableSetupColumn(ctx, "Not",              FIX, FS * 2.4)
  ImGui.TableSetupColumn(ctx, "Pattern / Tracks", STRETCH, 1.0)
  ImGui.TableSetupColumn(ctx, "Aa",               FIX, FS * 2.2)
  ImGui.TableSetupColumn(ctx, "Filter",           FIX, FS * 10.5 + 4)
  ImGui.TableSetupColumn(ctx, "Colour",           FIX, math.max(FS * 4, COL_W))
  ImGui.TableSetupColumn(ctx, "Children",         FIX, FS * 5)
  ImGui.TableSetupColumn(ctx, "Fl",               FIX, FS * 2.2)
  ImGui.TableSetupColumn(ctx, "Hits",             FIX, FS * 3.5)
  ImGui.TableSetupColumn(ctx, "Slot",             FIX, FS * 4)
  ImGui.TableSetupColumn(ctx, "##menu",           FIX, MENU_W)
  ImGui.TableSetupScrollFreeze(ctx, 0, 1)
  do
    local padx = ImGui.GetStyleVar(ctx, ImGui.StyleVar_WindowPadding)
    local fixed = col0 + FS * (5.2 + 6 + 2.4 + 2.2 + 10.5 + 5 + 2.2 + 3.5 + 4) + math.max(FS * 4, COL_W) + 6 + MENU_W
    fixed = fixed + (E.name_col_w or NAME_W0)
    rt_need(fixed + FS * 6 + 14 * 2 * cpx + 2 * padx
            + ImGui.GetStyleVar(ctx, ImGui.StyleVar_ScrollbarSize), nil)
  end
  local allv = rt_headers_row_vis(ctx, 14, { [4] = true, [6] = true, [10] = true, [11] = true }, 1, rt_vis_state(rows),
                                  { [5] = "Pattern: rule tags\nTracks: selection and folder tags",
                                    [12] = RT_SLOT_TIP })
  if allv ~= nil then
    local tags = {}
    for _, b in ipairs(rows) do
      if b.type ~= "separator" then tags[#tags + 1] = b end
    end
    if #tags > 0 then
      rt_push_undo(nil, allv and "show all tags" or "hide all tags")
      for _, b in ipairs(tags) do
        b.visible = allv
        if not allv then b.toggle_state, b.excluded, b.required = false, false, false end
      end
      rt_after_change(true)
    end
  end
  local _, body_top = ImGui.GetCursorScreenPos(ctx)

  if not (E.clipper and ImGui.ValidatePtr(E.clipper, "ImGui_ListClipper*")) then
    E.clipper = ImGui.CreateListClipper(ctx)
  end
  local clipper = E.clipper
  E.grip_hot_prev, E.grip_hot = E.grip_hot, nil
  ImGui.ListClipper_Begin(clipper, #rows)
  if E.scroll_to and ImGui.ListClipper_IncludeItemByIndex then
    for i, b in ipairs(rows) do
      if b.id == E.scroll_to then ImGui.ListClipper_IncludeItemByIndex(clipper, i - 1) end
    end
  end
  while ImGui.ListClipper_Step(clipper) do
  local first, last = ImGui.ListClipper_GetDisplayRange(clipper)
  for ri = first + 1, last do
    local b = rows[ri]
    ImGui.PushID(ctx, b.id)
    ImGui.TableNextRow(ctx)

    ImGui.TableSetColumnIndex(ctx, 0)
    local row = rt_row_begin(ctx, b)
    local clicked, drop = rt_row_handle(ctx, row, b, nums[b], can_move, why, numw)
    if clicked then rt_click_select(ctx, rows, b) end
    if drop then pending = { op = "move", id = drop, target = b } end
    if E.scroll_to == b.id then
      ImGui.SetScrollHereY(ctx, 0.5)
      E.scroll_to = nil
    end

    if b.type == "separator" then
      ImGui.TableSetColumnIndex(ctx, 1)
      do
        local cx, cy = ImGui.GetCursorScreenPos(ctx)
        rt_row_text_pop(ctx, row)
        local rvv, vis = theme.checkbox("##on", b.visible ~= false, true)
        local vbox_x = ImGui.GetItemRectMin(ctx)
        rt_row_text_push(ctx, row)
        if rvv then
          rt_push_undo(nil, vis and "show separator" or "hide separator")
          for _, t in ipairs(rt_targets(rows, b, "separator")) do t.visible = vis end
          rt_after_change(true)
        end
        if ImGui.IsItemHovered(ctx) then
          ImGui.SetTooltip(ctx, "Show this separator in the bar.\nUnticked: hidden, not removed.")
        end
        local c2, d2 = rt_grip_zone2(ctx, cx, cy, vbox_x, b, can_move, why)
        if c2 then rt_click_select(ctx, rows, b) end
        if d2 then pending = { op = "move", id = d2, target = b } end
      end
      ImGui.TableSetColumnIndex(ctx, 2)
      E.name_col_w = ImGui.GetContentRegionAvail(ctx)
      ImGui.SetNextItemWidth(ctx, -1)
      local rvs, title = ImGui.InputTextWithHint(ctx, "##sep", "(separator, no title)", b.lbl or "")
      if ImGui.IsItemActivated(ctx) then rt_select_row(b); rt_push_undo(b.id .. "sep", "rename separator") end
      if ImGui.IsItemDeactivated(ctx) then E.coalesce = nil end
      if rvs then
        b.lbl = (title:gsub("^%s+", ""))
        b:update_lbl_size()
        b:update_w_by_lbl_w()
        update_button_positions()
        E.dirty_at = reaper.time_precise()
      end
      ImGui.TableSetColumnIndex(ctx, 5)
      ImGui.AlignTextToFramePadding(ctx)
      rt_row_text(ctx, row, "separator")
    else
      local r = b.rule
      local is_rule = b.type == "rule"
      local res = is_rule and results[b] or nil

      ImGui.TableSetColumnIndex(ctx, 1)
      local vcx, vcy = ImGui.GetCursorScreenPos(ctx)
      local rvv, vis = theme.checkbox("##on", b.visible ~= false, true)
      local vbox_x = ImGui.GetItemRectMin(ctx)
      if rvv then
        rt_push_undo(nil, vis and "show tag" or "hide tag")
        for _, t in ipairs(rt_targets(rows, b, "tag")) do
          t.visible = vis
          if not vis then t.toggle_state, t.excluded, t.required = false, false, false end
        end
        rt_after_change(true)
      end
      if ImGui.IsItemHovered(ctx) then
        ImGui.SetTooltip(ctx, "Show this tag in the bar.\nUnticked: hidden (and switched off), not removed.")
      end
      do
        local c2, d2 = rt_grip_zone2(ctx, vcx, vcy, vbox_x, b, can_move, why)
        if c2 then rt_click_select(ctx, rows, b) end
        if d2 then pending = { op = "move", id = d2, target = b } end
      end

      ImGui.TableSetColumnIndex(ctx, 2)
      E.name_col_w = ImGui.GetContentRegionAvail(ctx)
      rt_name_button_begin(ctx, row, b, isz)
      ImGui.PushStyleColor(ctx, ImGui.Col_Text, row.name_col)
      local rvl, lbl = ImGui.InputTextWithHint(ctx, "##label", "(name)", b.lbl or "")
      ImGui.PopStyleColor(ctx)
      rt_name_button_end(ctx)
      if ImGui.IsItemActivated(ctx) then
        rt_select_row(b)
        E.name_before = b.lbl
        rt_push_undo(b.id .. "lbl", "rename tag")
      end
      if rvl then b.lbl = lbl; rt_after_change(false) end
      if ImGui.IsItemDeactivated(ctx) then
        E.coalesce = nil
        if (b.lbl or ""):match("^%s*$") then
          b.lbl = (is_rule and r.pattern ~= "" and r.pattern) or E.name_before or "Tag"
          rt_after_change(false)
        end
        if tt_name_taken(b.lbl, b) then
          E.name_warn = { txt = "\"" .. b.lbl .. "\" is already the name of another tag.", t0 = reaper.time_precise() }
          b.lbl = tt_unique_name(E.name_before or "Tag", b)
          rt_after_change(false)
        end
      end

      ImGui.TableSetColumnIndex(ctx, 3)
      if is_rule then rt_mode_combo(ctx, b, rows) else rt_dash(ctx) end

      ImGui.TableSetColumnIndex(ctx, 4)
      if is_rule then
        local rvn, inv = theme.checkbox("##not", r.invert, true)
        if rvn then
          rt_push_undo(nil, "edit rule")
          for _, t in ipairs(rt_targets(rows, b, "rule")) do t.rule.invert = inv end
          rt_after_change(false)
        end
        if ImGui.IsItemHovered(ctx) then
          ImGui.SetTooltip(ctx, "Not: the tag takes every track whose name does NOT match.\n" ..
                                "With Children = include, an excluded folder excludes its tracks too.")
        end
      else
        rt_dash(ctx)
      end

      ImGui.TableSetColumnIndex(ctx, 5)
      if is_rule then
        local perr, ppos = res.err, res.errpos
        if perr then ImGui.PushStyleColor(ctx, ImGui.Col_FrameBg, rt_rgba(TTL.look.err_field)) end
        ImGui.SetNextItemWidth(ctx, -1)
        local rvp, pat = ImGui.InputText(ctx, "##pat", r.pattern)
        if perr then ImGui.PopStyleColor(ctx) end
        if ImGui.IsItemActivated(ctx) then rt_select_row(b); rt_push_undo(b.id .. "pat", "edit pattern") end
        if rvp then r.pattern = pat; rt_after_change(false) end
        if ImGui.IsItemDeactivated(ctx) then E.coalesce = nil end
        if perr and ImGui.IsItemHovered(ctx) then
          ImGui.SetTooltip(ctx, "Invalid pattern: " .. tostring(perr) ..
                                (ppos and ("\nat character " .. ppos) or "") ..
                                "\n\nThis rule matches nothing until it is fixed.")
        end
      else
        local names = tt_track_names(b, 12)
        ImGui.BeginDisabled(ctx)
        ImGui.SetNextItemWidth(ctx, -1)
        ImGui.InputText(ctx, "##trk", names ~= "" and names or "(no track)", ImGui.InputTextFlags_ReadOnly)
        ImGui.EndDisabled(ctx)
        if ImGui.IsItemHovered(ctx, ImGui.HoveredFlags_AllowWhenDisabled) then
          ImGui.SetTooltip(ctx, (names ~= "" and (tt_track_names(b, 60) .. "\n") or "") ..
                                "Set automatically (not editable here).")
        end
      end

      ImGui.TableSetColumnIndex(ctx, 6)
      if is_rule then
        local rvc, ci = theme.checkbox("##ci", r.ci, true)
        if rvc then
          rt_push_undo(nil, "edit rule")
          for _, t in ipairs(rt_targets(rows, b, "rule")) do t.rule.ci = ci end
          rt_after_change(false)
        end
        if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, "Ignore case (ASCII only)") end
      else
        rt_dash(ctx)
      end

      ImGui.TableSetColumnIndex(ctx, 7)
      if is_rule then rt_filter_combo(ctx, b, rows) else rt_dash(ctx) end

      ImGui.TableSetColumnIndex(ctx, 8)
      rt_row_text_pop(ctx, row)
      local own = (is_rule and r.color) or (not is_rule and b.custom_color) or nil
      local rvcol, rgb = theme.color_swatch("##col", tt_tag_rgb(b) or TT_DEFAULT_RGB)
      TTL.swatch_outline(ctx, tt_tag_rgb(b) or TT_DEFAULT_RGB)
      if ImGui.IsItemActivated(ctx) then rt_select_row(b); rt_push_undo(nil, "tag colour") end
      if rvcol then
        for _, t in ipairs(rt_targets(rows, b, "tag")) do
          if t.type == "rule" then t.rule.color = rgb & 0xFFFFFF else t.custom_color = rgb & 0xFFFFFF end
        end
        rt_after_change(false)
      end
      if ImGui.IsItemHovered(ctx) then
        ImGui.SetTooltip(ctx, own and "Colour of its own (click to change it)"
                                  or "Colour of its tracks (click to give it a colour of its own)")
      end
      if own then
        theme.same_line_tight()
        if theme.icon_button("x") then
          rt_push_undo(nil, "tag colour")
          for _, t in ipairs(rt_targets(rows, b, "tag")) do
            if t.type == "rule" then t.rule.color = nil else t.custom_color = nil end
          end
          rt_after_change(false)
        end
        if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, "Back to the colour of its tracks") end
      end

      rt_row_text_push(ctx, row)
      ImGui.TableSetColumnIndex(ctx, 9)
      if is_rule then rt_children_combo(ctx, b, rows) else rt_dash(ctx) end

      ImGui.TableSetColumnIndex(ctx, 10)
      if is_rule then
        local rvf, fl = theme.checkbox("##fl", r.parent, true)
        if rvf then
          rt_push_undo(nil, "edit rule")
          local lit = false
          for _, t in ipairs(rt_targets(rows, b, "rule")) do
            t.rule.parent = fl
            if t.toggle_state then lit = true end
          end
          rt_after_change(lit)
        end
        if ImGui.IsItemHovered(ctx) then
          ImGui.SetTooltip(ctx, "Folder: when this tag is on, also show the parent\n" ..
                                "folder track of each matched track.")
        end
      else
        rt_dash(ctx)
      end

      ImGui.TableSetColumnIndex(ctx, 11)
      if is_rule then
        local perr = res.err
        local main = res.timed_out and ("!" .. #res.tracks) or (perr and "err" or tostring(#res.tracks))
        theme.center_text(main)
        if res.timed_out then
          ImGui.TextColored(ctx, rt_rgba(RT_COL_WARN), main)
          if ImGui.IsItemHovered(ctx) then
            ImGui.SetTooltip(ctx, "This pattern is too slow and timed out.\nSimplify it.")
          end
        elseif perr then
          ImGui.TextColored(ctx, rt_rgba(RT_COL_ERR), main)
        else
          rt_row_text(ctx, row, main)
        end
      else
        local n = 0
        for _, tr in ipairs(b.tracks or {}) do
          if reaper.ValidatePtr(tr, "MediaTrack*") then n = n + 1 end
        end
        theme.center_text(tostring(n))
        rt_row_text(ctx, row, tostring(n))
      end

      ImGui.TableSetColumnIndex(ctx, 12)
      rt_slot_combo(ctx, b)
    end

    ImGui.TableSetColumnIndex(ctx, 13)
    rt_row_text_pop(ctx, row)
    local menu = theme.icon_button("...", true)
    if menu or rt_row_right_clicked(ctx, row) then
      rt_select_row(b)
      ImGui.OpenPopup(ctx, "rowmenu")
    end
    if ImGui.BeginPopup(ctx, "rowmenu") then
      if ImGui.IsKeyPressed(ctx, ImGui.Key_Escape, false) then ImGui.CloseCurrentPopup(ctx) end
      local p = rt_row_menu(ctx, rows, b, results)
      if p then pending = p end
      ImGui.EndPopup(ctx)
    end
    rt_row_end(ctx, row, E.multi and E.multi[b.id], body_top)
    ImGui.PopID(ctx)
  end
  end
  TTL.pop_list(ctx)
  rt_pop_rows(ctx)
  ImGui.EndTable(ctx)
  return pending
end

------------------------------------------------------------ action bar
local function rt_plus_button(ctx, txt)
  local th = ImGui.GetTextLineHeight(ctx)
  local sz = math.max(6, floor(th * 0.65 + 0.5))
  local gap = math.max(3, floor(th * 0.35 + 0.5))
  local spw = ImGui.CalcTextSize(ctx, " ")
  local n = math.max(1, math.ceil((sz + gap) / math.max(1, spw)))
  local clicked = theme.button(string.rep(" ", n) .. txt)
  local x1, y1 = ImGui.GetItemRectMin(ctx)
  local _, y2 = ImGui.GetItemRectMax(ctx)
  local padx = ImGui.GetStyleVar(ctx, ImGui.StyleVar_FramePadding)
  local t = math.max(2, floor(sz * 0.22 + 0.5))
  if (sz - t) % 2 == 1 then sz = sz + 1 end
  local x = floor(x1 + padx + 0.5)
  local y = floor((y1 + y2) * 0.5 - sz * 0.5 + 0.5)
  local o = (sz - t) // 2
  local col = ImGui.GetColor(ctx, ImGui.Col_Text)
  local dl = ImGui.GetWindowDrawList(ctx)
  ImGui.DrawList_AddRectFilled(dl, x + o, y, x + o + t, y + sz, col)
  ImGui.DrawList_AddRectFilled(dl, x, y + o, x + sz, y + o + t, col)
  return clicked
end

local function rt_action_bar(ctx, FS, rows)
  local E = RuleEditor
  local startx = ImGui.GetCursorPosX(ctx)
  local availw = ImGui.GetContentRegionAvail(ctx)
  local HOVER_DIS = ImGui.HoveredFlags_AllowWhenDisabled
  if rt_plus_button(ctx, "Rule tag") then rt_add_rule() end
  if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, "New tag made by a rule on the track names\n(under the selected row).") end
  ImGui.SameLine(ctx)
  ImGui.BeginDisabled(ctx, reaper.CountSelectedTracks(0) == 0)
  if rt_plus_button(ctx, "Selection tag") then rt_add_from_selection() end
  ImGui.EndDisabled(ctx)
  if ImGui.IsItemHovered(ctx, HOVER_DIS) then
    ImGui.SetTooltip(ctx, "New tag from the selected tracks\n(under the selected row).")
  end
  ImGui.SameLine(ctx)
  if rt_plus_button(ctx, "Folder tag") then ImGui.OpenPopup(ctx, "foldermenu") end
  if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, "New tag for a folder track\n(choose it in the list).") end
  rt_folder_menu(ctx, FS)
  ImGui.SameLine(ctx)
  ImGui.BeginDisabled(ctx, main_menu.button_ordering ~= 3)
  if rt_plus_button(ctx, "Separator") then rt_add_separator() end
  ImGui.EndDisabled(ctx)
  if ImGui.IsItemHovered(ctx, HOVER_DIS) then
    ImGui.SetTooltip(ctx, main_menu.button_ordering == 3 and "Insert a separator under the selected row."
      or "Separators need manual sorting\n(Settings > Behaviour > Sort buttons > manually).")
  end
  local sel, res = {}, nil
  for _, b in ipairs(rows or {}) do
    if E.multi and E.multi[b.id] then sel[#sel + 1] = b end
  end
  ImGui.SameLine(ctx, 0, FS * 3)
  ImGui.BeginDisabled(ctx, #sel == 0)
  if theme.button("Remove selected") then res = { op = "del", list = sel } end
  ImGui.EndDisabled(ctx)
  if ImGui.IsItemHovered(ctx, HOVER_DIS) then
    ImGui.SetTooltip(ctx, (#sel == 0 and "Select rows first (click, Ctrl+click, Shift+click)."
      or (#sel == 1 and "Remove the selected row." or ("Remove the %d selected rows."):format(#sel)))
      .. "\n(Delete key in this window)")
  end
  local ul, rl = tt_undo_label(), tt_redo_label()
  ImGui.SameLine(ctx, 0, FS * 3)
  ImGui.BeginDisabled(ctx, not ul)
  if theme.button("Undo", FS * 4) then tt_undo() end
  ImGui.EndDisabled(ctx)
  if ImGui.IsItemHovered(ctx, HOVER_DIS) then
    ImGui.SetTooltip(ctx, (ul and ("Undo: " .. ul) or "Nothing to undo") .. "\n(Ctrl+Z in this window)")
  end
  ImGui.SameLine(ctx)
  ImGui.BeginDisabled(ctx, not rl)
  if theme.button("Redo", FS * 4) then tt_redo() end
  ImGui.EndDisabled(ctx)
  if ImGui.IsItemHovered(ctx, HOVER_DIS) then
    ImGui.SetTooltip(ctx, (rl and ("Redo: " .. rl) or "Nothing to redo") .. "\n(Ctrl+Shift+Z in this window)")
  end
  local now = reaper.time_precise()
  if E.dirty_at then
    ImGui.SameLine(ctx)
    ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), "saving...")
  elseif E.toast and now - (E.toast_at or 0) < 2 then
    ImGui.SameLine(ctx)
    ImGui.TextColored(ctx, rt_rgba(RT_COL_OK), E.toast)
  end
  local w = E.name_warn
  if w then
    if now - w.t0 < 4 then
      ImGui.SameLine(ctx)
      ImGui.TextColored(ctx, rt_rgba(RT_COL_ERR), w.txt)
    else
      E.name_warn = nil
    end
  end
  rt_footer_close(ctx, FS, startx, availw)
  return res
end

function rt_footer_close(ctx, FS, startx, availw, extra)
  local E = RuleEditor
  local wclose, whelp, wset, gap = FS * 6.5, FS * 4.5, FS * 6, FS * 0.4
  local x2 = ImGui.GetItemRectMax(ctx)
  local padx = ImGui.GetStyleVar(ctx, ImGui.StyleVar_WindowPadding)
  rt_need(x2 - (E.win_x or 0) + FS + wset + gap + whelp + gap + wclose + padx + (extra or 0), nil)
  ImGui.SameLine(ctx, startx + availw - wclose - whelp - wset - 2 * gap)
  if theme.button("Settings", wset) then E.settings = E.settings or "ask" end
  ImGui.SameLine(ctx, 0, gap)
  if theme.button("Help", whelp) then E.help_open = true end
  ImGui.SameLine(ctx, 0, gap)
  if theme.button("Close", wclose) then E.close_requested = true end
end

------------------------------------------------------------ pattern tester
local RT_TESTER_MODES = {
  { value = "substring", label = "Contains" },
  { value = "glob",      label = "Glob" },
  { value = "regex",     label = "Regex" },
}

local function rt_run_tester(t)
  if t.pattern == "" then return { ok = true, note = "empty pattern: matches any name" } end
  local m, err, pos = Matcher.compile(t.mode, t.pattern, false)
  if not m then return { err = err, pos = pos } end
  local hit, why = m:test(t.subject)
  local res = { ok = hit, budget = (why == "budget") }
  if hit then
    if m.rx then
      local a, b2, caps = m.rx:find(t.subject)
      if a then res.span = { a, b2 }; res.caps = caps end
    else
      local a, b2 = string.find(t.subject, t.pattern, 1, true)
      if a then res.span = { a, b2 } end
    end
  end
  return res
end

local function rt_draw_tester(ctx, FS, w, h)
  if not ImGui.BeginChild(ctx, "tester", w, h, ImGui.ChildFlags_Borders) then return end
  local t = RuleEditor.tester
  theme.section("Pattern tester")
  local picked = theme.segmented("tmode", RT_TESTER_MODES, t.mode)
  if picked then t.mode = picked end
  ImGui.Spacing(ctx)
  ImGui.SetNextItemWidth(ctx, -1)
  local rvp, pat = ImGui.InputTextWithHint(ctx, "##pattern", "pattern", t.pattern)
  if rvp then t.pattern = pat end
  ImGui.SetNextItemWidth(ctx, -1)
  local rvs, subj = ImGui.InputTextWithHint(ctx, "##subject", "a name to try it on", t.subject)
  if rvs then t.subject = subj end
  ImGui.Spacing(ctx)
  RuleEditor.tester_top = ImGui.GetCursorPosY(ctx)
  local res = rt_run_tester(t)
  if res.err then
    ImGui.TextColored(ctx, rt_rgba(RT_COL_ERR), "Invalid pattern")
    ImGui.TextWrapped(ctx, tostring(res.err) .. (res.pos and ("  (at character " .. res.pos .. ")") or ""))
  elseif res.budget then
    ImGui.TextColored(ctx, rt_rgba(RT_COL_WARN), "Gave up: this pattern is too slow")
    ImGui.TextWrapped(ctx, "It exceeded the safety budget, so it is treated as " ..
      "no-match rather than being allowed to freeze REAPER. Simplify it -- " ..
      "nested quantifiers like (a+)+ are the usual cause.")
  elseif res.note then
    ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), res.note)
  elseif res.ok then
    ImGui.TextColored(ctx, rt_rgba(RT_COL_OK), "Match")
    if res.span then
      local s = t.subject
      local a, b2 = res.span[1], res.span[2]
      ImGui.Text(ctx, "matched: ")
      ImGui.SameLine(ctx, 0, 0)
      if a > 1 then
        ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), s:sub(1, a - 1)); ImGui.SameLine(ctx, 0, 0)
      end
      ImGui.TextColored(ctx, rt_rgba(RT_COL_OK), s:sub(a, b2))
      if b2 < #s then
        ImGui.SameLine(ctx, 0, 0); ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), s:sub(b2 + 1))
      end
    end
    if res.caps and #res.caps > 0 then
      ImGui.Spacing(ctx)
      ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), "groups:")
      for i, c in ipairs(res.caps) do
        ImGui.Text(ctx, string.format("  %d: %s", i,
          c == false and "(did not participate)" or ('"' .. c .. '"')))
      end
    end
  elseif t.subject ~= "" then
    ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), "No match")
  else
    ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), "--")
  end
  ImGui.EndChild(ctx)
end

------------------------------------------------------------ settings window
-- Small tick box, the size of the ones in the tables (same padding as the table rows)
local function rt_small_checkbox(ctx, FS, label, value)
  rt_push_rows(ctx, FS)
  local rv, v = theme.checkbox(label, value)
  rt_pop_rows(ctx)
  return rv, v
end

-- Radio button as small as the tick boxes (no vertical padding: the circle is as high as the text)
local function rt_small_radio(ctx, FS, label, active)
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_FramePadding, math.floor(FS * theme.PAD_X + 0.5), 0)
  local rv = ImGui.RadioButton(ctx, label, active)
  ImGui.PopStyleVar(ctx)
  return rv
end

local function st_check(ctx, label, key, after, tip)
  local rv, v = rt_small_checkbox(ctx, ImGui.GetFontSize(ctx), label, main_menu[key] and true or false)
  if rv then
    main_menu[key] = v
    if after then after() end
    store_state()
  end
  if tip and ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, tip) end
end

local ST_SLIDERS = {
  { "start_x", "Side margins", 0, 50 },
  { "start_y", "Top margin", 0, 50 },
  { "h", "Height (x font)", 1, 3, true },
  { "pad_y", "Space between buttons", 0, 20 },
  { "edge_radius", "Edge radius", 0, 100 },
  { "edge_thickness", "Edge thickness", 1, 5 },
}

local function st_buttons_changed()
  update_all_buttons_w()
  update_button_positions()
  store_state()
end

local function rt_draw_settings(ctx, FS)
  local m = main_menu
  do
    theme.section("Configuration")
    if theme.button("Load configuration...") then config_load() end
    ImGui.SameLine(ctx)
    if theme.button("Save configuration...") then config_save() end
    ImGui.SameLine(ctx)
    ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), TT_LAST_CONFIG and ("Last: " .. TT_LAST_CONFIG) or "")
    ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), "Presets folder: " .. RuleStore.dir)
    ImGui.SameLine(ctx)
    if theme.button("Open folder") then
      reaper.RecursiveCreateDirectory(RuleStore.dir, 0)
      if reaper.CF_ShellExecute then reaper.CF_ShellExecute(RuleStore.dir) end
    end
    local dp = tt_default_config_path()
    ImGui.AlignTextToFramePadding(ctx)
    ImGui.Text(ctx, "Default for projects without tags:")
    ImGui.SameLine(ctx)
    if dp then
      local name = dp:match("[^/\\]+$") or dp
      if reaper.file_exists(dp) then
        ImGui.Text(ctx, name)
      else
        ImGui.TextColored(ctx, rt_rgba(RT_COL_ERR), name .. " (file not found)")
      end
      if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, dp) end
    else
      ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), "none")
    end
    ImGui.SameLine(ctx)
    if theme.button("Choose...##defconf") then tt_choose_default_config() end
    if ImGui.IsItemHovered(ctx) then
      ImGui.SetTooltip(ctx, "A configuration file (.ttconf) whose tags are given to every project that has\n"
        .. "no tags yet: new projects, and older projects never used with Track Tags.\n"
        .. "Projects that already have tags are not changed. The display settings are not changed.")
    end
    if dp then
      ImGui.SameLine(ctx)
      if theme.button("None##defconf") then reaper.DeleteExtState(TT_GLOBAL_SECTION, TT_DEFAULT_KEY, true) end
      if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, "No default configuration") end
    end

    if ImGui.BeginTable(ctx, "settings_cols", 2, ImGui.TableFlags_SizingStretchSame) then
      ImGui.TableNextRow(ctx)
      ImGui.TableSetColumnIndex(ctx, 0)
      theme.section("Display", true)
      st_check(ctx, "Show master button", "show_master_button", update_button_positions)
      st_check(ctx, "Show ALL button", "show_all_button", function()
        if not m.show_all_button and m.all_paused then m.all_paused = false; update_visibility() end
        update_button_positions() end)
      st_check(ctx, "Show icon buttons (uncollapse, collapse, minimize, settings)", "show_folder_buttons", update_button_positions)
      st_check(ctx, "Show search box", "show_search_box", function()
        update_button_positions(); update_visibility() end)
      st_check(ctx, "Show track count on tags", "show_track_count")
      ImGui.Text(ctx, "Bar background:")
      local mode = m.bar_bg_custom and 3 or m.bar_bg_theme and 2 or 1
      for i, lbl in ipairs({ "REAPER theme", "Color theme", "Own colour" }) do
        ImGui.SameLine(ctx, 0, FS)
        if rt_small_radio(ctx, FS, lbl .. "##barmode", mode == i) and mode ~= i then
          m.bar_bg_custom, m.bar_bg_theme = i == 3, i == 2
          tt_apply_bar_bg()
          store_state()
        end
      end
      ImGui.SameLine(ctx)
      local cr, cg, cb = reaper.ColorFromNative(GUI.bg_col_int)
      local cur = (cr << 16) | (cg << 8) | cb
      do -- swatch the size of a tick box, centred on the row
        rt_push_rows(ctx, FS)
        local full = ImGui.GetFrameHeight(ctx)
        rt_pop_rows(ctx)
        local box = math.floor(math.max(full * theme.CHECKBOX_SCALE, theme.text_height()) + 0.5)
        ImGui.SetCursorPosY(ctx, ImGui.GetCursorPosY(ctx) + (full - box) * 0.5)
        if ImGui.ColorButton(ctx, "##barbg", cur,
                             ImGui.ColorEditFlags_NoAlpha | ImGui.ColorEditFlags_NoTooltip, box, box) then
          ImGui.OpenPopup(ctx, "##barbg_pick")
        end
        TTL.swatch_outline(ctx, cur)
        if ImGui.IsItemHovered(ctx) then
          ImGui.SetTooltip(ctx, m.bar_bg_custom and "Colour of the bar (click to change it)"
                                               or "Colour of the bar (click to choose your own)")
        end
        if ImGui.BeginPopup(ctx, "##barbg_pick") then
          if ImGui.IsKeyPressed(ctx, ImGui.Key_Escape, false) then ImGui.CloseCurrentPopup(ctx) end
          local rvc, nc = ImGui.ColorPicker3(ctx, "##barbg_picker", cur, ImGui.ColorEditFlags_NoSidePreview)
          if rvc then m.bar_bg_custom, m.bar_bg_color = true, nc & 0xFFFFFF; tt_apply_bar_bg(); store_state() end
          ImGui.EndPopup(ctx)
        end
      end
      st_check(ctx, "Show tag type icons", "show_type_icons", update_button_positions)
      st_check(ctx, "Show \"+ track\" button (new tag from the selected track)", "show_plus_button",
        update_button_positions)

      theme.section("Behaviour", true)
      ImGui.Text(ctx, "Sort buttons")
      ImGui.Indent(ctx)
      for i, lbl in ipairs({ "by track index (separators hidden)", "alphabetically (separators hidden)",
                             "manually (Ctrl+Alt+drag)" }) do
        if rt_small_radio(ctx, FS, lbl, m.button_ordering == i) and m.button_ordering ~= i then
          m.button_ordering = i
          if i < 3 then sort_buttons() end
          update_button_positions()
          store_state()
        end
      end
      ImGui.Unindent(ctx)
      st_check(ctx, "Keep pinned tracks visible", "keep_pinned_visible", update_visibility)
      st_check(ctx, "Show closest parent track (folder tags)", "show_closest_parent", function()
        update_folder_type_tag_buttons(); update_visibility() end)
      if TTL.launch == nil then TTL.launch = TTL.startup_enabled() end
      local rvl, vl = rt_small_checkbox(ctx, FS, "Launch with REAPER", TTL.launch)
      if rvl and TTL.startup_set(vl) then TTL.launch = vl end
      if ImGui.IsItemHovered(ctx) then
        ImGui.SetTooltip(ctx, "Opens Track Tags each time REAPER starts\n(a few lines in Scripts/__startup.lua, removed when unticked)")
      end

      ImGui.TableSetColumnIndex(ctx, 1)
      theme.section("Buttons", true)
      local p = properties.buttons
      local lblw = ImGui.CalcTextSize(ctx, "Font size (Ctrl+wheel)")
      for _, sd in ipairs(ST_SLIDERS) do lblw = math.max(lblw, (ImGui.CalcTextSize(ctx, sd[2]))) end
      rt_push_rows(ctx, FS)
      ImGui.SetNextItemWidth(ctx, -(lblw + FS))
      local rvf, vf = ImGui.SliderInt(ctx, "Font size (Ctrl+wheel)", floor(tonumber(p.font_size) or 14), 13, 40)
      if rvf then tt_set_font_size(vf) end
      for _, sd in ipairs(ST_SLIDERS) do
        local key, lbl, mn, mx, isf = sd[1], sd[2], sd[3], sd[4], sd[5]
        ImGui.SetNextItemWidth(ctx, -(lblw + FS))
        local rv, v
        if isf then
          rv, v = ImGui.SliderDouble(ctx, lbl, tonumber(p[key]) or mn, mn, mx, "%.2f")
        else
          rv, v = ImGui.SliderInt(ctx, lbl, floor(tonumber(p[key]) or mn), mn, mx)
        end
        if rv then p[key] = v; st_buttons_changed() end
      end
      rt_pop_rows(ctx)
      ImGui.Text(ctx, "Tag text in the bar:")
      for i, lbl in ipairs({ "Left", "Centred" }) do
        ImGui.SameLine(ctx, 0, FS)
        local left = i == 1
        if rt_small_radio(ctx, FS, lbl .. "##tagtext", (m.tag_text_left ~= false) == left) then
          m.tag_text_left = left
          store_state()
        end
      end
      ImGui.Dummy(ctx, 0, math.floor(FS * 0.4 + 0.5))
      if theme.button("Reset to defaults") then
        m.tag_text_left = true
        for _, sd in ipairs(ST_SLIDERS) do p[sd[1]] = default_values.buttons[sd[1]] end
        st_buttons_changed()
        tt_set_font_size(default_values.buttons.font_size or 14)
      end
      ImGui.EndTable(ctx)
    end

    theme.section("Interface", true)
    rt_push_rows(ctx, FS)
    ImGui.SetNextItemWidth(ctx, FS * 12)
    local cur = TTL.themes.get(TTL.theme_id)
    if ImGui.BeginCombo(ctx, "Color theme", cur.name, ImGui.ComboFlags_HeightLargest) then
      for _, t in ipairs(TTL.themes.list) do
        if ImGui.Selectable(ctx, t.name .. "##" .. t.id, t == cur) then
          TTL.theme_id = t.id
          reaper.SetExtState(RT_EXT, "theme", t.id, true)
          tt_apply_bar_bg()
        end
      end
      ImGui.EndCombo(ctx)
    end
    ImGui.SetNextItemWidth(ctx, FS * 12)
    local _, size = ImGui.SliderInt(ctx, "Text size", TTL.new_size or TTL.font_size, 10, 28)
    if ImGui.IsItemDeactivatedAfterEdit(ctx) then
      TTL.font_size = math.max(10, math.min(28, size))
      reaper.SetExtState(RT_EXT, "text_size", tostring(TTL.font_size), true)
    end
    TTL.new_size = ImGui.IsItemActive(ctx) and size or nil -- applied when the slider is released
    ImGui.SetNextItemWidth(ctx, FS * 12)
    local rvh, ha = ImGui.SliderInt(ctx, "Greyed line opacity",
                                    floor((tonumber(m.hidden_alpha) or 0.55) * 100 + 0.5), 20, 100, "%d%%")
    if rvh then m.hidden_alpha = ha / 100; store_state() end
    if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, "Tags that are not visible in the bar, in the list of the Tags tab") end
    rt_pop_rows(ctx)
    if TTL.linux then
      local rvf, vf = rt_small_checkbox(ctx, FS, "Linux only: system window frame (lets the window go past the screen edges)", TTL.frame)
      if rvf then
        TTL.frame = vf
        reaper.SetExtState(RT_EXT, "system_frame", vf and "1" or "0", true)
      end
    end
  end
end

-- Opened by the Settings button, the window menu or the menu of the bar
function TTL.settings_window(ctx, FS)
  local E = RuleEditor
  if not E.settings then return end
  local id = "Settings##tt_settings"
  if E.settings ~= "open" then
    E.settings, E.settings_busy = "open", true
    ImGui.OpenPopup(ctx, id)
  end
  local max_h = FS * 60
  local okv, vp = pcall(ImGui.GetMainViewport, ctx)
  if okv and vp then
    local _, vh = ImGui.Viewport_GetWorkSize(vp)
    max_h = math.max(FS * 16, vh - FS * 5)
  end
  ImGui.SetNextWindowSize(ctx, FS * 74, math.min(FS * 58, max_h), ImGui.Cond_Appearing)
  ImGui.SetNextWindowSizeConstraints(ctx, FS * 40, FS * 14, 1e6, max_h)
  TTL.push_thin_title(ctx)
  -- background of a normal window: with the one of a popup, the margin under the title bar has
  -- the colour of the bar and makes it look taller
  ImGui.PushStyleColor(ctx, ImGui.Col_PopupBg, ImGui.GetStyleColor(ctx, ImGui.Col_WindowBg))
  local visible, open = ImGui.BeginPopupModal(ctx, id, true, ImGui.WindowFlags_NoCollapse | ImGui.WindowFlags_NoDocking)
  ImGui.PopStyleColor(ctx)
  ImGui.PopStyleVar(ctx)
  if not visible then
    if not open or not ImGui.IsPopupOpen(ctx, id) then E.settings = nil end
    return
  end
  local h = select(2, ImGui.GetContentRegionAvail(ctx)) - ImGui.GetFrameHeightWithSpacing(ctx)
  if ImGui.BeginChild(ctx, "settings_body", 0, math.max(FS * 6, h)) then
    rt_draw_settings(ctx, FS)
    ImGui.EndChild(ctx)
  end
  local close = not open
  if theme.button(E.docked and "Undock" or "Dock", FS * 6) then
    TTL.toggle_dock()
    close = true
  end
  ImGui.SameLine(ctx)
  if TTL.right_button(ctx, "Close", FS * 6.5) then close = true end
  -- Escape closes the window, unless it was for a field, a list or a small window
  local busy = ImGui.IsAnyItemActive(ctx) or ImGui.IsPopupOpen(ctx, "##barbg_pick")
  if not busy and not E.settings_busy and ImGui.IsKeyPressed(ctx, ImGui.Key_Escape, false) then close = true end
  E.settings_busy = busy
  if close then
    E.settings = nil
    ImGui.CloseCurrentPopup(ctx)
  end
  ImGui.EndPopup(ctx)
end

-- Menu of the window: menu button of the title bar, or right-click on an empty place
function TTL.window_menu(ctx)
  local E = RuleEditor
  if TTL.menu_click then
    TTL.menu_click = nil
    ImGui.OpenPopup(ctx, "windowmenu")
  elseif not E.settings and ImGui.IsMouseClicked(ctx, ImGui.MouseButton_Right) and not ImGui.IsAnyItemHovered(ctx)
     and not ImGui.IsPopupOpen(ctx, "", ImGui.PopupFlags_AnyPopup)
     and ImGui.IsWindowHovered(ctx, ImGui.HoveredFlags_ChildWindows) then
    ImGui.OpenPopup(ctx, "windowmenu")
  end
  if ImGui.BeginPopup(ctx, "windowmenu") then
    if ImGui.IsKeyPressed(ctx, ImGui.Key_Escape, false) then ImGui.CloseCurrentPopup(ctx) end
    if ImGui.MenuItem(ctx, "Settings...") then E.settings = "ask" end
    if ImGui.MenuItem(ctx, "Help...") then E.help_open = true end
    ImGui.Separator(ctx)
    if ImGui.MenuItem(ctx, E.docked and "Undock" or "Dock") then TTL.toggle_dock() end
    if ImGui.MenuItem(ctx, "Close") then E.close_requested = true end
    ImGui.EndPopup(ctx)
  end
end

-- Lists: nothing lights up under the mouse while the tags window does not have the focus (the
-- mouse is seen even through the window of another program). Around the content of a table.
function TTL.push_list(ctx)
  TTL.quiet = not ImGui.IsWindowFocused(ctx, ImGui.FocusedFlags_AnyWindow)
  if not TTL.quiet then return end
  ImGui.PushStyleColor(ctx, ImGui.Col_HeaderHovered, 0)
  ImGui.PushStyleColor(ctx, ImGui.Col_FrameBgHovered, ImGui.GetStyleColor(ctx, ImGui.Col_FrameBg))
  ImGui.PushStyleColor(ctx, ImGui.Col_ButtonHovered, ImGui.GetStyleColor(ctx, ImGui.Col_Button))
end
function TTL.pop_list(ctx)
  if TTL.quiet then ImGui.PopStyleColor(ctx, 3) end
  TTL.quiet = nil
end

------------------------------------------------------------ Select / Update
-- Select: the tag's tracks become the track selection of the project (nothing else selected)
function tag_select_tracks(b)
  local first = true
  for _, tr in ipairs(b.tracks or {}) do
    if reaper.ValidatePtr(tr, "MediaTrack*") then
      if first then reaper.SetOnlyTrackSelected(tr); first = false
      else reaper.SetTrackSelected(tr, true) end
    end
  end
  if first then
    for i = reaper.CountSelectedTracks(0) - 1, 0, -1 do
      reaper.SetTrackSelected(reaper.GetSelectedTrack(0, i), false)
    end
  end
  reaper.UpdateArrange()
  tag_scroll_to_first_track(b)
end

-- Update (selection tags): the selected tracks become the tag's tracks
function tag_update_from_selection(b)
  local n = reaper.CountSelectedTracks(0)
  if n == 0 then return end
  tt_undo_push("update tag " .. (b.lbl or ""))
  b.tracks, b.track_guids = {}, {}
  for i = 0, n - 1 do
    local tr = reaper.GetSelectedTrack(0, i)
    b.tracks[#b.tracks + 1] = tr
    b.track_guids[#b.track_guids + 1] = reaper.GetTrackGUID(tr)
  end
  b:set_color_to_track_color()
  update_visibility()
  store_btns()
end

------------------------------------------------------------ Tags tab
-- Every tag of the bar (rule, selection, folder) and the separators, in the bar order
local function rt_draw_tags_tab(ctx, FS, all)
  local E = RuleEditor
  all = all or tt_all_rows()
  local flt = rt_filter_get()
  local count = { rule = 0, selection = 0, ["folder parent"] = 0 }
  for _, b in ipairs(all) do
    if count[b.type] then count[b.type] = count[b.type] + 1 end
  end
  local complete = true
  for k, n in pairs(count) do
    if n > 0 and not flt[k] then complete = false end
  end
  local rows, nums, n = {}, {}, 0
  for _, b in ipairs(all) do
    if b.type == "separator" then
      if complete then rows[#rows + 1] = b end
    else
      n = n + 1
      nums[b] = n
      if flt[b.type] then rows[#rows + 1] = b end
    end
  end
  E.last_rows = rows
  if E.multi then
    local shown = {}
    for _, b in ipairs(rows) do shown[b.id] = true end
    for id in pairs(E.multi) do
      if not shown[id] then E.multi[id] = nil end
    end
  end
  local results = {}
  for _, b in ipairs(rows) do
    if b.type == "rule" then
      RuleTags.refresh_if_needed(b)
      results[b] = { tracks = b.tracks or {}, timed_out = b.match_timed_out, err = b.match_err,
                     errpos = b.match_errpos }
    end
  end

  rt_push_rows(ctx, FS)
  ImGui.AlignTextToFramePadding(ctx)
  rt_pop_rows(ctx)
  ImGui.Text(ctx, "Show in this list:")
  for _, kd in ipairs(RT_LIST_KINDS) do
    ImGui.SameLine(ctx, 0, FS)
    local rv, v = rt_small_checkbox(ctx, FS, kd[2] .. " (" .. count[kd[1]] .. ")##flt_" .. kd[3], flt[kd[1]] and true or false)
    if rv then flt[kd[1]] = v; rt_filter_save() end
  end
  rt_need_row(ctx)
  local can_move, why = false, nil
  if main_menu.button_ordering ~= 3 then
    why = "Moving rows needs manual sorting (Settings > Behaviour)"
  elseif not complete then
    why = "Show every kind of tag (Show in this list) to move rows"
  else
    can_move = #rows > 1
  end
  if not complete then
    ImGui.SameLine(ctx, 0, FS * 1.5)
    ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), "Some tags are left out: rows can't be moved")
  end

  local availw, availh = ImGui.GetContentRegionAvail(ctx)
  local _, pady = ImGui.GetStyleVar(ctx, ImGui.StyleVar_WindowPadding)
  local bottom = math.floor((E.tester_top or FS * 6) + 2 * ImGui.GetTextLineHeightWithSpacing(ctx) + pady + 0.5)
  local barh = ImGui.GetFrameHeight(ctx) + FS * 0.9
  local noteh = #all == 0 and ImGui.GetTextLineHeightWithSpacing(ctx) or 0
  local tableh = availh - bottom - barh - FS * 0.6 - noteh
  rt_need_height(ctx, FS * 6 + bottom + barh + FS * 0.6 + noteh)

  local pending = rt_draw_tags_table(ctx, FS, math.max(tableh, FS * 6), rows, nums, results, can_move, why)
  if #all == 0 then
    ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), "No tag yet -- click + Rule tag, + Selection tag or + Folder tag.")
  end
  ImGui.Spacing(ctx)
  local pa = rt_action_bar(ctx, FS, rows)
  if pa then pending = pa end
  ImGui.Spacing(ctx)
  rt_draw_tester(ctx, FS, availw, bottom)

  if ImGui.IsWindowFocused(ctx, ImGui.FocusedFlags_RootAndChildWindows) and not ImGui.IsAnyItemActive(ctx)
     and not ImGui.IsPopupOpen(ctx, "", ImGui.PopupFlags_AnyPopupId) then
    if E.multi and next(E.multi) and TTL.escape(ctx) then E.multi, TTL.esc_used = {}, true end
    if ImGui.IsKeyPressed(ctx, ImGui.Key_Delete) then
      local sel = {}
      for _, b in ipairs(rows) do
        if E.multi and E.multi[b.id] then sel[#sel + 1] = b end
      end
      if #sel > 0 then pending = { op = "del", list = sel } end
    end
  end
  rt_apply_pending(pending)
end

------------------------------------------------------------ syntax tab
local RT_SYNTAX = {
  { "Search box (tag bar)", "Type in the search box at the top of the tag bar.", {
    { "basse", "tracks whose name contains \"basse\" (upper / lower case ignored)" },
    { "#i", "tracks with an instrument (also bypassed, offline or inside a container)" },
    { "#i piano", "tracks with an instrument AND \"piano\" in their name" },
    { "#r", "tracks that receive from other tracks (buses, returns...)" },
    { "#s", "tracks that send to other tracks" },
    { "#fx", "tracks with at least one FX" },
    { "#fx reverb", "tracks with an FX whose name contains \"reverb\"" },
  } },
  { "Rule patterns: contains", "Match column = contains. The text is taken as it is, nothing is interpreted.", {
    { "gtr", "Gtr L, Acoustic GTR, gtr solo... (Aa ticked: upper / lower case ignored)" },
    { "(empty)", "every track (useful with a Filter, e.g. has an instrument)" },
  } },
  { "Rule patterns: glob", "Match column = glob. The pattern must match the WHOLE name.", {
    { "*", "any text, even none" },
    { "?", "exactly one character" },
    { "[abc]", "one character among a, b, c  ([a-z] = a range, [!abc] = none of them)" },
    { "Gtr*", "names starting with Gtr: Gtr L, Gtr solo" },
    { "*bass*", "names containing bass" },
    { "Vox ?", "Vox 1, Vox 2, Vox A (but not Vox 10)" },
    { "bass", "only a track named exactly bass" },
  } },
  { "Rule patterns: regex", "Match column = regex. Found anywhere in the name unless ^ or $ is used.", {
    { ".", "any character" },
    { "* + ?", "0 or more, 1 or more, 0 or 1 of what comes before" },
    { "{2} {2,4}", "exactly 2, from 2 to 4 times" },
    { "^  $", "start of the name, end of the name" },
    { "a|b", "a or b" },
    { "( )", "group: (L|R)$ = name ending with L or R" },
    { "[abc] [^abc]", "one of a, b, c / anything but a, b, c" },
    { "\\d \\w \\s", "a digit, a letter or digit, a space" },
    { "\\b", "start or end of a word: \\bkick\\b finds Kick In, not Kicker" },
    { "^(Gtr|Guit)", "names starting with Gtr or Guit" },
    { "\\d+$", "names ending with a number" },
  } },
  { "Rule columns", "Other columns of the Rule tags tab that change what is found.", {
    { "Not", "takes every track that does NOT match" },
    { "Filter", "keeps only the tracks that also pass the filter (folder, instrument, MIDI input...)" },
    { "Children", "the tracks inside a matched folder are taken too" },
    { "Fl", "the folder that contains a matched track is shown too" },
  } },
}

local function rt_draw_syntax_tab(ctx, FS)
  local availw = ImGui.GetContentRegionAvail(ctx)
  local footh = ImGui.GetFrameHeightWithSpacing(ctx) + FS * 0.5
  local _, availh = ImGui.GetContentRegionAvail(ctx)
  rt_need_height(ctx, FS * 10 + footh)
  if ImGui.BeginChild(ctx, "syntax_body", 0, math.max(FS * 10, availh - footh)) then
    for si, sec in ipairs(RT_SYNTAX) do
      theme.section(sec[1], si > 1)
      ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), sec[2])
      if ImGui.BeginTable(ctx, "syn" .. si, 2, theme.table_border_flags() | ImGui.TableFlags_RowBg) then
        ImGui.TableSetupColumn(ctx, "a", ImGui.TableColumnFlags_WidthFixed, FS * 9)
        ImGui.TableSetupColumn(ctx, "b", ImGui.TableColumnFlags_WidthStretch, 1.0)
        for _, row in ipairs(sec[3]) do
          ImGui.TableNextRow(ctx)
          ImGui.TableSetColumnIndex(ctx, 0)
          ImGui.Text(ctx, row[1])
          ImGui.TableSetColumnIndex(ctx, 1)
          ImGui.TextWrapped(ctx, row[2])
        end
        ImGui.EndTable(ctx)
      end
    end
    ImGui.EndChild(ctx)
  end
  ImGui.Spacing(ctx)
  local startx = ImGui.GetCursorPosX(ctx)
  ImGui.Dummy(ctx, 1, 1)
  rt_footer_close(ctx, FS, startx, availw)
end

------------------------------------------------------------ overview tab
local rt_type_image

local RT_OV_KINDS = { { "rule", "Rules", "rules" }, { "selection", "Selection", "selection" },
                      { "folder parent", "Folder", "folder" } }
local function rt_overview_rows()
  local E = RuleEditor
  local now = reaper.time_precise()
  if E.ov_rows and now - (E.ov_time or 0) < 0.5 then return E.ov_rows, E.ov_ntag end
  for _, b in ipairs(GUI.elements.buttons.selection_type or {}) do
    if b.type == "rule" and not b.removed then RuleTags.refresh_if_needed(b) end
  end
  local member = {}
  for _, list in pairs(GUI.elements.buttons) do
    for _, b in ipairs(list) do
      if b.type ~= "separator" and not b.removed then
        local name = b.visible == false and ("(" .. (b.lbl or "") .. ")") or (b.lbl or "")
        for _, tr in ipairs(b.tracks or {}) do
          local t = member[tr]
          if not t then t = {}; member[tr] = t end
          local k = t[b.type]
          if not k then k = {}; t[b.type] = k end
          k[#k + 1] = name
        end
      end
    end
  end
  local rows, ntag = {}, 0
  for i = 0, reaper.CountTracks(0) - 1 do
    local tr = reaper.GetTrack(0, i)
    local _, name = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
    local m = member[tr] or {}
    local cols, n = {}, 0
    for j, kd in ipairs(RT_OV_KINDS) do
      local l = m[kd[1]] or {}
      cols[j] = table.concat(l, ", ")
      n = n + #l
    end
    if n > 0 then ntag = ntag + 1 end
    local c = reaper.GetTrackColor(tr)
    local rgb
    if c ~= 0 then
      local r, g, b = reaper.ColorFromNative(c)
      rgb = (r << 16) | (g << 8) | b
    end
    rows[#rows + 1] = { tr = tr, n = i + 1, name = name, rgb = rgb, cols = cols, ntags = n }
  end
  E.ov_rows, E.ov_ntag, E.ov_time = rows, ntag, now
  return rows, ntag
end

local function rt_overview_headers(ctx)
  ImGui.PushStyleColor(ctx, ImGui.Col_Text, TTL.look.C.accent)   -- as in Lolol_Action List
  ImGui.TableNextRow(ctx, ImGui.TableRowFlags_Headers)
  for c = 0, 5 do
    if ImGui.TableSetColumnIndex(ctx, c) then
      local name = ImGui.TableGetColumnName(ctx, c) or ""
      local kd = RT_OV_KINDS[c - 2]
      local img = kd and rt_type_image and rt_type_image(ctx, kd[3])
      if img then
        local sz = ImGui.GetTextLineHeight(ctx)
        ImGui.Image(ctx, img, sz, sz)
        ImGui.SameLine(ctx)
      elseif c == 0 or c == 2 then
        theme.center_text(name)
      end
      ImGui.TableHeader(ctx, name)
    end
  end
  ImGui.PopStyleColor(ctx)
end

local function rt_draw_overview_tab(ctx, FS)
  local E = RuleEditor
  local availw = ImGui.GetContentRegionAvail(ctx)
  local rows, ntag = rt_overview_rows()
  local total = #rows
  ImGui.Text(ctx, string.format("%d tracks:  %d tagged,", total, ntag))
  ImGui.SameLine(ctx)
  ImGui.TextColored(ctx, rt_rgba(RT_COL_WARN), string.format("%d untagged", total - ntag))
  ImGui.SameLine(ctx, 0, FS * 2)
  local rv, v = rt_small_checkbox(ctx, FS, "Untagged only", E.ov_untagged == true)
  if rv then E.ov_untagged = v end
  ImGui.SameLine(ctx, 0, FS * 2)
  ImGui.SetNextItemWidth(ctx, FS * 14)
  local rvf, f = ImGui.InputTextWithHint(ctx, "##ovfilter", "filter by name...", E.ov_filter or "")
  if rvf then E.ov_filter = f end
  rt_need_row(ctx)
  local flt = (E.ov_filter or ""):lower()

  local footh = ImGui.GetFrameHeightWithSpacing(ctx) + FS * 0.5
  local _, availh = ImGui.GetContentRegionAvail(ctx)
  local flags = theme.table_border_flags() | ImGui.TableFlags_RowBg | ImGui.TableFlags_ScrollY
  rt_need_height(ctx, FS * 6 + footh)
  if ImGui.BeginTable(ctx, "overview3", 6, flags, 0, math.max(FS * 6, availh - footh)) then
    rt_push_rows(ctx, FS)
    TTL.push_list(ctx)
    local FIX, STRETCH = ImGui.TableColumnFlags_WidthFixed, ImGui.TableColumnFlags_WidthStretch
    ImGui.TableSetupScrollFreeze(ctx, 0, 1)
    ImGui.TableSetupColumn(ctx, "#", FIX, FS * 3)
    ImGui.TableSetupColumn(ctx, "Track", FIX, FS * 13)
    ImGui.TableSetupColumn(ctx, "Colour", FIX, FS * 4)
    ImGui.TableSetupColumn(ctx, "Rules", STRETCH, 1.0)
    ImGui.TableSetupColumn(ctx, "Selection", STRETCH, 1.0)
    ImGui.TableSetupColumn(ctx, "Folder", STRETCH, 1.0)
    rt_overview_headers(ctx)
    for _, r in ipairs(rows) do
      if (not E.ov_untagged or r.ntags == 0) and (flt == "" or r.name:lower():find(flt, 1, true)) then
        ImGui.TableNextRow(ctx)
        ImGui.TableSetColumnIndex(ctx, 0)
        local sel = reaper.IsTrackSelected(r.tr)
        -- without the focus, a selected line keeps its colour under the mouse
        local keep = TTL.quiet and sel
        if keep then ImGui.PushStyleColor(ctx, ImGui.Col_HeaderHovered, ImGui.GetStyleColor(ctx, ImGui.Col_Header)) end
        local hit = ImGui.Selectable(ctx, tostring(r.n) .. "##ov" .. r.n, sel, ImGui.SelectableFlags_SpanAllColumns)
        if keep then ImGui.PopStyleColor(ctx) end
        if hit then
          reaper.SetOnlyTrackSelected(r.tr)
          scroll_to_track(r.tr)
          reaper.UpdateArrange()
        end
        ImGui.TableSetColumnIndex(ctx, 1)
        ImGui.Text(ctx, r.name ~= "" and r.name or ("Track " .. r.n))
        ImGui.TableSetColumnIndex(ctx, 2)
        if r.rgb then
          local x, y = ImGui.GetCursorScreenPos(ctx)
          local h = ImGui.GetTextLineHeight(ctx)
          ImGui.DrawList_AddRectFilled(ImGui.GetWindowDrawList(ctx), x + FS * 0.4, y + h * 0.15,
                                       x + FS * 2.4, y + h * 0.85, rt_rgba(r.rgb))
        end
        if r.ntags == 0 then
          ImGui.TableSetColumnIndex(ctx, 3)
          ImGui.TextColored(ctx, rt_rgba(RT_COL_WARN), "(no tag)")
        else
          for j = 1, 3 do
            local txt = r.cols[j]
            if txt ~= "" then
              ImGui.TableSetColumnIndex(ctx, 2 + j)
              ImGui.Text(ctx, txt)
              if ImGui.IsItemHovered(ctx) and ImGui.CalcTextSize(ctx, txt) > ImGui.GetContentRegionAvail(ctx) then
                ImGui.SetTooltip(ctx, (txt:gsub(", ", "\n")))
              end
            end
          end
        end
      end
    end
    TTL.pop_list(ctx)
    rt_pop_rows(ctx)
    ImGui.EndTable(ctx)
  end
  ImGui.Spacing(ctx)
  local startx = ImGui.GetCursorPosX(ctx)
  ImGui.Dummy(ctx, 1, 1)
  rt_footer_close(ctx, FS, startx, availw)
end

------------------------------------------------------------ tabs
local RT_TAB_INFO = {
  overview  = "Every track of the project and the tags it belongs to. Click a row to select the track.",
  syntax    = "How to write a search (search box of the tag bar) and a rule pattern (Tags tab).",
}

local RT_TAB_PNG = { rules = "tt_type_rule.png", selection = "tt_type_selection.png", folder = "tt_type_folder.png" }

-- Smooth PNG icons (resources) in the tags window
function rt_type_image(ctx, key)
  local E = RuleEditor
  if E.type_img_ctx ~= ctx then E.type_imgs, E.type_img_ctx = {}, ctx end
  local img = E.type_imgs[key]
  if img and not ImGui.ValidatePtr(img, "ImGui_Image*") then img = nil end
  if img == nil then
    img = false
    local f = RT_TAB_PNG[key]
    local path = f and (script.dir .. "/resources/" .. f)
    if path and reaper.file_exists(path) and ImGui.CreateImage then
      local ok, res = pcall(ImGui.CreateImage, path)
      if ok and res then pcall(ImGui.Attach, ctx, res); img = res end
    end
    E.type_imgs[key] = img
  end
  return img or nil
end

local function rt_tab_info(ctx, key)
  ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), RT_TAB_INFO[key])
end

local function rt_draw(ctx, FS)
  local E = RuleEditor
  local req = E.tab_request
  E.tab_request = nil
  if req == "settings" then
    E.settings, req = E.settings or "ask", nil
  elseif req == "rules" or req == "selection" or req == "folder" then req = "tags" end
  local cur_tab = req or E.last_tab
  if cur_tab ~= "overview" and cur_tab ~= "syntax" then cur_tab = "tags" end
  local all = tt_all_rows()
  local ntags = 0
  for _, b in ipairs(all) do
    if b.type ~= "separator" then ntags = ntags + 1 end
  end
  do
    local room = 0
    if not TTL.own_title then
      if TTL.look.menu_button() then TTL.menu_click = true end
      room = ImGui.GetFrameHeight(ctx) + 8
      TTL.look.logo(FS, E.docked or TTL.has_focus(ctx))
    end
    local picked = TTL.look.segmented("##tabs", {
      { value = "tags", label = "Tags (" .. ntags .. ")" },
      { value = "overview", label = "Overview" },
      { value = "syntax", label = "Syntax" },
    }, cur_tab)
    rt_need_row(ctx, room)
    cur_tab = picked or cur_tab
  end
  ImGui.Spacing(ctx)
  rt_remember_tab(cur_tab)
  if cur_tab == "tags" then
    rt_draw_tags_tab(ctx, FS, all)
  else
    rt_tab_info(ctx, cur_tab)
    if cur_tab == "overview" then rt_draw_overview_tab(ctx, FS) else rt_draw_syntax_tab(ctx, FS) end
  end
  TTL.settings_window(ctx, FS)
  TTL.window_menu(ctx)
end

------------------------------------------------------------ help window
local function rt_md_plain(t)
  t = t:gsub("%[([^%]]*)%]%(([^%)]*)%)", "%1"):gsub("%*%*(.-)%*%*", "%1"):gsub("`(.-)`", "%1"):gsub("\\_", "_")
  t = t:gsub("^%*(.-)%*$", "%1"):gsub("([%s%(])%*([^%*]-)%*", "%1%2")
  return t
end

local function rt_help_lines()
  local E = RuleEditor
  if E.help_lines then return E.help_lines end
  local lines = {}
  local f = io.open(script.dir .. TT_HELP_BASE .. ".md", "rb")
  if f then
    local txt = f:read("*a") or ""
    f:close()
    for line in (txt .. "\n"):gmatch("([^\r\n]*)\r?\n") do lines[#lines + 1] = line end
  else
    lines = { "The help was not found:", "", script.dir .. TT_HELP_BASE .. ".md" }
  end
  E.help_lines = lines
  return lines
end

local function rt_draw_help_content(ctx, FS)
  local indent = FS * 0.8
  local in_code = false
  for _, line in ipairs(rt_help_lines()) do
    if line:match("^%s*```") then
      in_code = not in_code
    elseif in_code then
      ImGui.Indent(ctx, indent)
      ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), line)
      ImGui.Unindent(ctx, indent)
    else
      local h = line:match("^#+%s+(.*)$")
      local bullet = line:match("^%s*[%-%*]%s+(.*)$")
      local num, ntext = line:match("^%s*(%d+)%.%s+(.*)$")
      if h then
        ImGui.Spacing(ctx)
        ImGui.SeparatorText(ctx, rt_md_plain(h))
      elseif line:match("^%s*%-%-%-+%s*$") then
        ImGui.Separator(ctx)
      elseif line:match("^%s*>") then
        ImGui.Indent(ctx, indent)
        ImGui.PushStyleColor(ctx, ImGui.Col_Text, rt_rgba(RT_COL_DIM))
        ImGui.TextWrapped(ctx, rt_md_plain((line:gsub("^%s*>%s?", ""))))
        ImGui.PopStyleColor(ctx)
        ImGui.Unindent(ctx, indent)
      elseif line:match("^%s*|") then
        if not line:match("^%s*|[%s%-:|]+|%s*$") then
          local cells = {}
          for cell in line:gmatch("|([^|]*)") do
            local c = cell:gsub("^%s+", ""):gsub("%s+$", "")
            if c ~= "" then cells[#cells + 1] = rt_md_plain(c) end
          end
          ImGui.Indent(ctx, indent)
          ImGui.TextWrapped(ctx, table.concat(cells, "  \u{2014}  "))
          ImGui.Unindent(ctx, indent)
        end
      elseif bullet then
        ImGui.Indent(ctx, indent)
        ImGui.Bullet(ctx)
        ImGui.TextWrapped(ctx, rt_md_plain(bullet))
        ImGui.Unindent(ctx, indent)
      elseif num then
        ImGui.Indent(ctx, indent)
        ImGui.TextWrapped(ctx, num .. ".  " .. rt_md_plain(ntext))
        ImGui.Unindent(ctx, indent)
      elseif line:match("^%s*$") then
        ImGui.Spacing(ctx)
      else
        ImGui.TextWrapped(ctx, rt_md_plain(line))
      end
    end
  end
end


local function rt_draw_help_window(ctx, FS)
  local E = RuleEditor
  if not E.help_open then return end
  ImGui.SetNextWindowSize(ctx, FS * 38, FS * 42, ImGui.Cond_Appearing)
  ImGui.SetNextWindowSizeConstraints(ctx, FS * 24, FS * 16, 1e6, 1e6)
  -- grey title bar without the focus, as the tags window
  local off = TTL.look.title_colors(false)
  ImGui.PushStyleColor(ctx, ImGui.Col_TitleBg, off.bar)
  ImGui.PushStyleColor(ctx, ImGui.Col_Text, E.help_focus and TTL.look.C.text or off.text)
  TTL.push_thin_title(ctx)
  local visible, open = ImGui.Begin(ctx, "Track Tags - Help " .. tt_version() .. "###tt_help", true,
    ImGui.WindowFlags_NoCollapse | ImGui.WindowFlags_NoDocking | TTL.frame_flag(false))
  ImGui.PopStyleVar(ctx)
  ImGui.PopStyleColor(ctx, 2)
  E.help_focus = visible and TTL.has_focus(ctx)
  if visible then
    local ok, err = xpcall(function()
      ImGui.AlignTextToFramePadding(ctx)
      ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), "Lolol Track Tags " .. tt_version())
      if reaper.file_exists(script.dir .. TT_HELP_BASE .. ".pdf") then
        ImGui.SameLine(ctx)
        if TTL.right_button(ctx, "Open PDF", FS * 6.5) then open_documentation() end
      end
      local h = select(2, ImGui.GetContentRegionAvail(ctx)) - ImGui.GetFrameHeightWithSpacing(ctx)
      if ImGui.BeginChild(ctx, "help_text", 0, math.max(FS * 4, h), ImGui.ChildFlags_Borders) then
        local ok2, err2 = xpcall(rt_draw_help_content, debug.traceback, ctx, FS)
        ImGui.EndChild(ctx)
        if not ok2 then error(err2, 0) end
      end
      if theme.button("Settings", FS * 6) then E.settings, open = E.settings or "ask", false end
      ImGui.SameLine(ctx)
      if TTL.right_button(ctx, "Close", FS * 6.5) then open = false end
      if E.help_focus and TTL.escape(ctx) then open = false end
    end, debug.traceback)
    ImGui.End(ctx)
    if not ok then
      reaper.ShowConsoleMsg("Lolol Track Tags: help window error\n" .. tostring(err) .. "\n\n")
      open = false
    end
  end
  if not open then E.help_open = false end
end

local function rt_geometry_before_begin(ctx, FS)
  local E = RuleEditor
  if E.geom_applied then
    ImGui.SetNextWindowSize(ctx, FS * 78, FS * 44, ImGui.Cond_FirstUseEver)
    return
  end
  E.geom_applied = true
  local t = {}
  for v in reaper.GetExtState(RT_EXT, "tags_window"):gmatch("%S+") do t[#t + 1] = tonumber(v) end
  if #t == 4 and t[3] and t[4] and t[3] > 0 and t[4] > 0
     and reaper.GetExtState(RT_EXT, "tags_window_docked") ~= "1" then
    ImGui.SetNextWindowPos(ctx, t[1], t[2], ImGui.Cond_Always)
    ImGui.SetNextWindowSize(ctx, t[3], t[4], ImGui.Cond_Always)
  else
    ImGui.SetNextWindowSize(ctx, FS * 78, FS * 44, ImGui.Cond_FirstUseEver)
  end
end

local function rt_geometry_after_begin(ctx)
  local E = RuleEditor
  E.geom_frames = (E.geom_frames or 0) + 1
  if E.geom_frames < 3 then return end
  if ImGui.IsMouseDown(ctx, ImGui.MouseButton_Left) then return end
  local cur
  if E.docked then
    cur = "docked"
  else
    cur = ("%d %d %d %d"):format(math.floor(E.win_x + 0.5), math.floor(E.win_y + 0.5),
                                 math.floor(E.win_w + 0.5), math.floor(E.win_h + 0.5))
  end
  if cur == E.last_geom then return end
  E.last_geom = cur
  if E.docked then
    reaper.SetExtState(RT_EXT, "tags_window_docked", "1", true)
  else
    reaper.SetExtState(RT_EXT, "tags_window", cur, true)
    reaper.SetExtState(RT_EXT, "tags_window_docked", "0", true)
  end
end

-- Called once per Track Tags loop
function rule_editor_frame()
  local E = RuleEditor
  E.just_opened = false
  if not E.open or not E.ctx then return end
  rt_ensure_ctx()
  local proj = reaper.EnumProjects(-1, "")
  if proj ~= E.proj then
    E.proj, E.sel_id, E.dirty_at, E.coalesce = proj, nil, nil, nil
  end

  local ctx = E.ctx
  TTL.apply_frame(ctx)
  TTL.apply_theme()
  TTL.look.use(ctx)
  ImGui.PushFont(ctx, E.font, TTL.font_size)
  local FS = ImGui.GetFontSize(ctx)
  local n_pal = TTL.look.push()
  theme.push(FS)
  local n_opaque = 0
  for _, idx in ipairs({ ImGui.Col_WindowBg, ImGui.Col_ChildBg, ImGui.Col_PopupBg }) do
    local col = ImGui.GetStyleColor(ctx, idx)
    if idx == ImGui.Col_ChildBg and (col & 0xFF) == 0 then col = ImGui.GetStyleColor(ctx, ImGui.Col_WindowBg) end
    ImGui.PushStyleColor(ctx, idx, (col & ~0xFF) | 0xFF)
    n_opaque = n_opaque + 1
  end
  ImGui.SetNextWindowBgAlpha(ctx, 1.0)
  rt_geometry_before_begin(ctx, FS)
  if TTL.ask_dock then
    ImGui.SetNextWindowDockID(ctx, TTL.ask_dock)
    TTL.ask_dock = nil
  end
  ImGui.SetNextWindowSizeConstraints(ctx, math.max(FS * 30, E.need_last_w or 0),
                                     math.max(FS * 18, E.need_last_h or 0), 1e6, 1e6)
  -- floating without the system frame: the lolol title bar is drawn over the one of ImGui
  TTL.own_title = not E.docked and not TTL.frame
  if TTL.own_title then TTL.look.push_title(FS) end
  local visible, open = ImGui.Begin(ctx, TTL.TITLE_PAD .. RT_TITLE, not E.docked and true or nil, -- no X on a docked window
    ImGui.WindowFlags_NoCollapse | TTL.frame_flag(E.docked))
  if TTL.own_title then TTL.look.pop_title() end
  if visible then
    E.win_w, E.win_h = ImGui.GetWindowSize(ctx)
    E.win_x, E.win_y = ImGui.GetWindowPos(ctx)
    E.docked = ImGui.IsWindowDocked(ctx)
    if E.docked then
      local d = ImGui.GetWindowDockID(ctx)
      if d >= -16 and d <= -1 and d ~= TTL.last_dock then
        TTL.last_dock = d
        reaper.SetExtState(RT_EXT, "last_dock", tostring(d), true)
      end
    end
    if TTL.own_title then
      local menu, close = TTL.look.title_bar("Track Tags", FS)
      if menu then TTL.menu_click = true end
      if close then E.close_requested = true end
    end
    E.need_w, E.need_h = 0, 0
    rt_geometry_after_begin(ctx)
    if not ImGui.IsAnyItemActive(ctx) then
      if ImGui.IsKeyChordPressed(ctx, ImGui.Mod_Ctrl | ImGui.Mod_Shift | ImGui.Key_Z) then tt_redo()
      elseif ImGui.IsKeyChordPressed(ctx, ImGui.Mod_Ctrl | ImGui.Key_Z) then tt_undo() end
    end
    local ok, err = pcall(rt_draw, ctx, FS)
    if not ok then
      if not E.draw_error_shown then
        reaper.ShowConsoleMsg("Lolol Track Tags: tags window drawing error: " .. tostring(err) .. "\n")
        E.draw_error_shown = true
      end
      ImGui.TextColored(ctx, 0xC2413BFF, "Drawing error: " .. tostring(err))
    end
    E.need_last_w, E.need_last_h = E.need_w, E.need_h
    if not E.docked and not E.settings and not TTL.esc_used and TTL.has_focus(ctx) and TTL.escape(ctx) then
      E.close_requested = true
    end
    TTL.esc_used = nil
    ImGui.End(ctx)
  end
  rt_draw_help_window(ctx, FS)
  TTL.was_busy = ImGui.IsAnyItemActive(ctx) or ImGui.IsPopupOpen(ctx, "", ImGui.PopupFlags_AnyPopup)
  ImGui.PopStyleColor(ctx, n_opaque)
  theme.pop()
  ImGui.PopStyleColor(ctx, n_pal)
  ImGui.PopFont(ctx)

  if E.dirty_at and reaper.time_precise() - E.dirty_at > RT_SAVE_DELAY then rt_save_now() end
  if open == false or E.close_requested then
    E.close_requested = false
    rule_editor_close()
  end
end

------------------------------------------------------------
local function on_script_error(err)
  if script.crashed then return end
  script.crashed = true
  if prevent_ui_depth > 0 then
    pcall(real_PreventUIRefresh, -prevent_ui_depth)
    prevent_ui_depth = 0
  end
  pcall(Tracks.restore_initial_visibility_states, Tracks)
  pcall(gfx.quit)
  pcall(reaper.ShowConsoleMsg,
    "Lolol Track Tags: the script stopped on an error (REAPER and audio are not affected).\n"
    .. tostring(err) .. "\n")
end

function mainloop()
  if script.crashed then return end
  local ok, err = xpcall(mainloop_unsafe, debug.traceback)
  if not ok then on_script_error(err) end
end

function mainloop_unsafe()
  process_pending_scroll()
  if handle_resize_grip() then
    mouse.cap = 0
  else
  get_mouse_state()
  if GUI.active_element then
    if GUI.active_element.type ~= "edit box" and GUI.active_element.type ~= "main frame" and GUI.edit_box_has_focus then
      GUI.edit_box_has_focus = false
      Edit_boxes:set_toggle_state(false)
      Edit_boxes:remove_focus()
    end
    GUI.active_element:handle_mouse_events(GUI.active_element_index)
  end
  if GUI.pending_focus_arrange then
    GUI.pending_focus_arrange = false
    setCursorContext()
  end
  end

  curr_proj_id, curr_proj_file_name = EnumProjects(-1, "")
  proj_change_count = GetProjectStateChangeCount(curr_proj_id)

  if curr_proj_id ~= script.project_id then
    exit()
    init()
    on_track_list_change()
  elseif curr_proj_id == script.project_id and curr_proj_file_name ~= script.project_filename then
    Tracks:restore_initial_visibility_states()
    gfx.quit()
    init()
    reaper.defer(mainloop)
    return
  end

  if proj_change_count ~= last_proj_change_count then
    if reaper.CountTracks(0) == 0 then
      local keep = {}
      for _, b in ipairs(GUI.elements.buttons.selection_type or {}) do
        if b.type == "rule" and not b.removed then keep[#keep+1] = b end
      end
      GUI.elements.buttons = {folder_type = {}, selection_type = keep}
    end

    local last_action = reaper.Undo_CanUndo2(0)
    if last_action ~= nil then
      local la = last_action:lower()
      if la:find("color", 1, true) then
        update_buttons_color()
      elseif la:find("track", 1, true) and not la:find("select", 1, true) then
        on_track_list_change()
      end
    end
    last_proj_change_count = proj_change_count
    local _, now_tags = reaper.GetProjExtState(0, TT_PROJ_SECTION, "tags")
    if TT_LAST_TAGS ~= nil and now_tags ~= TT_LAST_TAGS then
      restore_button_states(EnumProjects(-1, ""))
      update_button_positions()
    end
    GUI.rules_pending = true
  end
  if GUI.rules_pending and reaper.time_precise() - (GUI.rules_last or 0) >= 0.5 then
    GUI.rules_pending, GUI.rules_last = false, reaper.time_precise()
    if not rule_tags_on_project_change() then GUI.rules_pending = true end
  end
  process_slot_requests()

  if GUI.drag then
    _, GUI.x, GUI.y, GUI.w, GUI.h = gfx.dock(-1,0,0,0,0)
    local x, y, w, h = GUI.x, GUI.y, GUI.w, GUI.h
    if script.os == "OSX32" or script.os == "OSX64" then
      y = screen_bottom-h-y-GUI.reaper_titlebar_h
    else
      y = y - GUI.reaper_titlebar_h
    end
    gfx.set(1,1,1,1)
    gfx.x, gfx.y = 0, 0
    local wx1, wy1, wx2, wy2
    local got_rect = false
    if reaper.JS_Window_GetRect and script.win_id then
      got_rect, wx1, wy1, wx2, wy2 = reaper.JS_Window_GetRect(script.win_id)
    end
    if not got_rect then
      wx1, wy1, wx2, wy2 = x, y, x+w, y+h
    end
    local vl, vt, vr, vb = get_monitor_workarea_for_rect(wx1, wy1, wx2-wx1, wy2-wy1)
    local ml, mt, mr, mb = get_main_monitor_workarea()
    local on_main_monitor = same_monitor_rect(vl, vt, vr, vb, ml, mt, mr, mb)
    local edge = 2

    if on_main_monitor and wx1 <= vl + edge and wy1 > vt + edge then
      gfx.drawstr("Dock to left of main window", 1|4, gfx.w, gfx.h)
    elseif on_main_monitor and wy1 <= vt + edge then
      gfx.drawstr("Dock to top of main window", 1|4, gfx.w, gfx.h)
    elseif on_main_monitor and wx2 >= vr - edge and wx1 <= vr and wy1 > vt + edge then
      gfx.drawstr("Dock to right of main window", 1|4, gfx.w, gfx.h)
    else
      draw_and_update_buttons()
      draw_btn_create_new()
      draw_edit_boxes()
    end
  else
    draw_and_update_buttons()
    draw_btn_create_new()
    draw_edit_boxes()
    draw_manual_drag_overlay()

  end

  if not main_menu.show_only_tagged_tracks then
    gfx.set(0.1,0.1,0.1,0.4)
    gfx.rect(0,0,gfx.w, gfx.h)
  end
  draw_resize_grip()

  char = gfx.getchar()
  if char > 0 then
    local sb = GUI.elements.edit_boxes[1]
    if sb.toggle_state and sb.is_focused then
      GUI.elements.edit_boxes[1]:onchar(char)
    end
  end

  if gfx.w ~= last_gui_w or gfx.h ~= last_gui_h then
    on_gui_resize(gfx.w, gfx.h)
    last_gui_w, last_gui_h = gfx.w, gfx.h
  end

  mouse.last_cap = mouse.cap
  mouse.last_x = mouse.x
  mouse.last_y = mouse.y
  mouse.last_x_screen = mouse.x_screen
  mouse.last_y_screen = mouse.y_screen
  gfx.mouse_wheel = 0

  if char == 32 and not GUI.edit_box_has_focus then reaper.Main_OnCommand(40044, 0) end
  rule_editor_frame()
  if char == -1 or main_menu.quit then rules_flush() end
  if char~=-1 and not main_menu.quit then reaper.defer(mainloop) end
  gfx.update()
end

------------------------------------------------------------
function remove_obsolete_buttons()
  local removed_btns_count = 0
  local t = GUI.elements.buttons.folder_type
  local j, n = 1, #t
  for index=1, n do
    local btn = t[index]
    if #btn.tracks > 0 or btn.type == "separator" then
      if index ~= j then
        t[j] = t[index]
        t[index] = nil
      end
      j = j + 1;
    else
      t[index] = nil
      removed_btns_count = removed_btns_count + 1
    end
  end

  local t = GUI.elements.buttons.selection_type
  local j, n = 1, #t
  for index=1, n do
    local btn = t[index]
    if (#btn.tracks > 0 or btn.type == "separator" or btn.type == "rule") and not btn.removed then
      if (index ~= j) then
        t[j] = t[index]
        t[index] = nil
      end
      j = j + 1;
    else
      t[index] = nil
      removed_btns_count = removed_btns_count + 1
    end
  end
  local has_tag = #GUI.elements.buttons.folder_type > 0
  for _, b in ipairs(t) do
    if b and b.type ~= "separator" then has_tag = true; break end
  end
  if not has_tag then
    for index = #t, 1, -1 do
      if t[index] and t[index].type == "separator" then
        table.remove(t, index)
        removed_btns_count = removed_btns_count + 1
      end
    end
  end
  return removed_btns_count
end

------------------------------------------------------------
function exit()

  store_btns(script.project_id)
  set_window_style("", true)
  store_state()
  gfx.quit()
  Tracks:restore_initial_visibility_states()
end

------------------------------------------------------------
function store_state()
  local dock, x, y, w, h = gfx.dock(-1,0,0,0,0)
  local script_state = {}
  script_state.GUI =  {
                        dock = dock,
                        x = x,
                        y = y,
                        h = h,
                        w = w
                      }

  script_state.main_menu = main_menu
  script_state.properties = properties
  local pk = pickle(script_state)
  tt_store_global_state(pk)
  if reaper.ValidatePtr(script.project_id, "ReaProject*") then
    local _, old = reaper.GetProjExtState(script.project_id, TT_PROJ_SECTION, "script state")
    if not tt_same_data(old, script_state) then
      reaper.SetProjExtState(script.project_id, TT_PROJ_SECTION, "script state", pk)
    end
  end
end

------------------------------------------------------------
function store_btns(proj_id)
  proj_id = proj_id or EnumProjects(-1, "")
  if not reaper.ValidatePtr(proj_id, "ReaProject*") then return end
  local data = config_build_data(true)
  data.main_menu, data.properties = nil, nil
  data.kind = "Track Tags project"
  local _, old = reaper.GetProjExtState(proj_id, TT_PROJ_SECTION, "tags")
  if not tt_same_data(old, data) then
    local pk = pickle(data)
    reaper.SetProjExtState(proj_id, TT_PROJ_SECTION, "tags", pk)
    if not TT_NO_DIRTY then reaper.MarkProjectDirty(proj_id) end
    TT_LAST_TAGS = pk
  else
    TT_LAST_TAGS = old
  end
end

------------------------------------------------------------
function restore_button_states(proj_id)
  proj_id = proj_id or EnumProjects(-1, "")
  GUI.elements.buttons = { folder_type = {}, selection_type = {} }
  GUI.manual_order = {}
  local _, pk = reaper.GetProjExtState(proj_id, TT_PROJ_SECTION, "tags")
  TT_LAST_TAGS = pk
  if pk ~= "" then
    local ok, data = pcall(unpickle, pk)
    if ok and type(data) == "table" and type(data.buttons) == "table" then
      config_apply_data(data, true)
    end
  end
  local n = #GUI.elements.buttons.folder_type + #GUI.elements.buttons.selection_type
  if n > 0 then
    sort_buttons()
    update_button_positions()
    update_buttons_color()
    update_visibility()
  end
  return n, pk == ""
end

------------------------------------------------------------

-- Every extension the script needs is checked first, with a clear message
local function tt_missing_extensions()
  local miss = {}
  if not reaper.APIExists("JS_Window_Find") then
    miss[#miss + 1] = "js_ReaScriptAPI  (ReaPack: \"js_ReaScriptAPI: API functions for ReaScripts\")"
  end
  if not reaper.APIExists("BR_GetMediaTrackByGUID") then
    miss[#miss + 1] = "SWS extension  (https://www.sws-extension.org)"
  end
  if not reaper.ImGui_GetBuiltinPath then
    miss[#miss + 1] = "ReaImGui 0.10 or newer  (ReaPack: \"ReaImGui: ReaScript binding for Dear ImGui\")"
  end
  return miss
end

local tt_miss = tt_missing_extensions()
if #tt_miss > 0 then
  reaper.ShowMessageBox("Lolol Track Tags needs these REAPER extensions:\n\n- " .. table.concat(tt_miss, "\n- ")
    .. "\n\nInstall them (Extensions > ReaPack > Browse packages; ReaTeam Extensions repository),"
    .. " restart REAPER, then run the script again.", "Lolol Track Tags - missing extensions", 0)
else
  -- running it again closes the bar; on / off state in the action list, menus and toolbars
  if reaper.set_action_options then reaper.set_action_options(1 | 4) end
  reaper.atexit(function()
    pcall(rules_flush)   -- a change of the tags window not saved yet
    if reaper.set_action_options then reaper.set_action_options(8) end
  end)
  local ok, err = xpcall(init, debug.traceback)
  if ok then
    mainloop()
  else
    on_script_error(err)
  end
end
