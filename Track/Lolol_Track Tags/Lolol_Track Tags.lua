-- @description Lolol_Track Tags (beta)
-- @version 0.9.3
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
--   lib/LICENSE-AutoColor.txt
-- @changelog
--   0.9.3 (beta)
--   + Help files in a docs folder (were README.md / README.pdf); the version is shown at the
--     top of the Help window
--   0.9.2 (beta)
--   + Smaller tick boxes and option buttons in the Settings tab and in the header rows,
--     the size of the ones in the tables
--   + Settings tab: Help and Close stay visible when the window is made lower
--   # Fix: "attempt to index a nil value (field 'active_element')" when the mouse button was
--     released after resizing the window with its grip, or after a click on no element
--   + Tags window called "Lolol Track Tags"; text size 13 and lower table rows and sliders,
--     like the other Lolol scripts
--   + "Help" button (was "?") opens a Help window: Open PDF, and the help text; the "Help" part
--     and the "Documentation (README)" button of the Settings tab are gone
--   + Tags window position and size kept between openings
--   + Minimum size of the tags window: buttons and tab names can no longer be hidden
--   0.9.1 (beta): link to the forum thread.
--   0.9.0 (beta): first public release.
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
--   - Folder tags: one tag per folder, created automatically.
--
--   ## Main features
--
--   - Tags window (ReaImGui) to manage every tag, with an overview of tagged / untagged tracks.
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
                  version = "0.9.3",
                  title = "Track Tags", -- custom.153: kept: the bar is found by this title, it must differ from the tags window ("Lolol Track Tags")
                  project_filename = "",
                  project_id = nil,
                  win_id = -1,
                  guid = "",
                  debug = false
                }
script.os = reaper.GetOS()
-- custom.35: folder of this script; lib/ (AutoColor modules) and presets/ (rule sets) sit next to it
script.dir = (select(2, reaper.get_action_context()) or ""):match("^(.*)[/\\]") or (reaper.GetResourcePath() .. "/Scripts")
package.path = script.dir .. "/lib/?.lua;" .. package.path
if not reaper.file_exists(script.dir .. "/lib/matcher.lua") then
  reaper.ShowMessageBox("The lib folder was not found:\n" .. script.dir .. "/lib\n\n"
    .. "Reinstall the script with ReaPack, or copy the whole script folder (with lib and resources).", "Lolol Track Tags", 0)
  return
end
-- custom.14: OS families (REAPER returns e.g. "Win64", "OSX64", "macOS-arm64", "linux-x86_64", "Other")
script.is_windows = script.os:find("Win") ~= nil
script.is_mac = script.os:find("OSX") ~= nil or script.os:find("macOS") ~= nil
-- custom.122: Verdana is usually missing on Linux: use DejaVu Sans there (the saved setting is not changed)
function tt_font(name)
  if name == "Verdana" and not script.is_windows and not script.is_mac then return "DejaVu Sans" end
  return name
end
script.is_linux = not script.is_windows and not script.is_mac

-- custom.27: SAFETY NET (live use). Count PreventUIRefresh calls so that, if the
-- script ever stops on an error, REAPER's display is never left frozen.
local real_PreventUIRefresh = reaper.PreventUIRefresh
local prevent_ui_depth = 0
reaper.PreventUIRefresh = function(n)
  prevent_ui_depth = prevent_ui_depth + n
  return real_PreventUIRefresh(n)
end

-- custom.14: script-drawn resize grip (Linux only; Windows uses JS_Window_AttachResizeGrip)
local resize_grip = { size = 14, active = false, min_w = 60, min_h = 40 }

local GUI = {
              last_hovered_element = {},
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

-- Drag and drop docking
if script.os == "OSX32" or script.os == "OSX64" then
  GUI.reaper_titlebar_h = 22+8 -- reaper's title bar height on macOS is 22 pixels?
else
  GUI.reaper_titlebar_h = 0 -- other OSes: dock when window is at the top of screen
end

GUI.elements =  {
                  buttons = {folder_type = {}, selection_type = {}},
                  panes = {folder_btns = {0,0,0,0}, selection_btns = {0,0,0,0}},
                  extra_buttons = {}, edit_boxes = {}, frames = {}
                }

local Element = {}

local main_menu =  {
                str = "",
                quit = false,
                show_only_tagged_tracks = true,
                button_ordering = 1, -- 1=by track index, 2=alphabetically, 3=manual
                use_track_color = true,
                show_closest_parent = false,
                auto_create_folder_tags = false, -- custom.13 legacy field; automatic recreation disabled
                show_titlebar = false,
                show_search_box = true, -- custom.127: factory default on
                show_folder_buttons = true, -- custom.40; custom.127: factory default on
                show_master_button = true, -- custom.42; custom.127: factory default on
                show_track_count = false, -- custom.52
                show_type_icons = true, -- custom.133: kind icon (pill) on the tags
                show_plus_button = true, -- custom.137: "+ track name" button (new tag from the selection)
                bar_bg_custom = false, -- custom.150: own background colour for the bar (false = theme)
                bar_bg_color = 0x202020, -- custom.150: that colour (0xRRGGBB)
                keep_pinned_visible = true, -- custom.71
                show_all_button = true, -- custom.76
                all_paused = false -- custom.76
              }

local button_menu = {
                      str = "",
                      show_in_tcp = true,
                      show_in_mcp = true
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
local tooltip_text, last_tooltip_text = "", ""
local first_selected_track = -1
local last_selected_track = -1

local default_values = {}
default_values.buttons =  {
                            font = "Verdana",
                            font_size = 14,

                            start_x = 8,
                            start_y = 8,
                            w = 80,
                            h = 1.2,              -- times font_size
                            min_w = 48,
                            min_h = 14,
                            pad_x = 5,            -- x space between buttons
                            pad_y = 5,            -- y space between buttons
                            edge_radius = 30,
                            edge_thickness = 2,

                            -- Tracktion 6 track tags colors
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
properties.buttons = {} -- will have the same keys as "default_values.buttons" (see "init" function)

local initial_track_visibility_states = {} -- store initial track visibility states (populated in "init" function)

local abs = math.abs
local floor = math.floor
local max = math.max
local sqrt = math.sqrt
local string_len = string.len
local string_sub = string.sub
local string_gsub = string.gsub
local string_find = string.find
local reaper = reaper
local EnumProjects = reaper.EnumProjects
local screen_left, screen_top, screen_right, screen_bottom = reaper.my_getViewport(0, 0, 0, 0, 0, 0, 0, 0, true)

-- custom.2-exp: monitor-aware helpers.
-- my_getViewport() selects the monitor that best matches the supplied source rectangle.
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

-- Static elements
local search_box = {}
local main_frame = {}

------------------------------------------------------------
------------------------------------------------------------
local Tracks = {}
------------------------------------------------------------

------------------------------------------------------------
function Tracks:get_name(track, default_name)
-- Returns:
--   track name (if the track is named)
--   default_name (if default_name is passed to the function and the track isn't named)
--   track number (if default_name is not passed to the function and the track isn't named)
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
-- unpickle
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
  else -- number, string, boolean, etc
    copy = orig
  end
  return copy
end

------------------------------------------------------------

------------------------------------------------------------
function get_project_filename(proj)
  local ret, proj_filename = reaper.EnumProjects(-1, "")
  if ret then
    return proj_filename
  end
  return ret
end

------------------------------------------------------------
function msg(m)
  if script.debug then
    reaper.ShowConsoleMsg(tostring(m) .. "\n")
  end
end

------------------------------------------------------------
function scroll_to_track(track_id, relative_y_pos, include_envelopes)
  relative_y_pos = relative_y_pos or 0 -- default position is "top"
  local p = "I_WNDH"
  if not include_envelopes then -- include envelope lane heights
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
  local lastCursorContext = reaper.GetCursorContext2(true) -- 0=TCP, 1=items (arrange view), 2=envelopes, -1=unknown
  if lastCursorContext < 0 then -- unknown
    lastCursorContext = 1 -- if unknown, focus will be set to arrange view
  elseif lastCursorContext == 2 then -- envelope
    selectedEnv = reaper.GetSelectedEnvelope(0)
  end
  reaper.SetCursorContext(lastCursorContext, selectedEnv)
end

------------------------------------------------------------
function set_all_tracks_visible(visibility) -- 1 -> show all, 0 -> hide all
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
-- custom.32: sort with a fixed tie-break (name, then id). Lua's table.sort is
-- not stable, so two tags with the same first track (or the same name) used to
-- swap places from one sort to the next.
-- custom.128: a tag whose first track no longer exists (deleted, or another project while a
-- project is being opened) goes to the end instead of stopping the script.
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
  -- custom.19: 1 = track index, 2 = alphabetical, 3 = manual.
  -- In manual mode the arrays are kept by track index; that base order only
  -- decides where tags not yet placed by hand (new tags) appear.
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
      tr = f_btns[i].tracks[1] -- parent track
      if not tr then
        break
      end
    end
    if tr then
      if order == "track index" then
        table.sort(f_btns, tag_order_by_track) -- custom.32
      elseif order == "alphabetical" then
        table.sort(f_btns, tag_order_by_name) -- custom.32
      end
    end
  end
  -- custom.18: separators live in selection_type too and have no track, which made
  -- the original loop give up and leave custom tags unsorted. Sort the tags only;
  -- separators are drawn after their anchored tag anyway, so keep them at the end.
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
      table.sort(tags, tag_order_by_track) -- custom.32
    elseif order == "alphabetical" then
      table.sort(tags, tag_order_by_name) -- custom.32
    end
    local n = 0
    for i = 1, #tags do n = n + 1; s_btns[n] = tags[i] end
    for i = 1, #others do n = n + 1; s_btns[n] = others[i] end
  end
end

------------------------------------------------------------
function update_visibility()
  -- custom.46: shown tracks = tracks of the tags that are ON (every track if none is on),
  -- kept only if they are also in EACH "keep only" tag (Alt+click),
  -- minus the tracks of the EXCLUDED tags (Ctrl+Shift+right-click).
  local btns = GUI.elements.buttons
  local anchor, anchor_y = tcp_top_anchor() -- custom.59
  local scrolled_to_top = false
  reaper.PreventUIRefresh(1)
  if main_menu.show_only_tagged_tracks and not main_menu.all_paused then -- custom.76: ALL = everything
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
              -- show closest parent (folder tags) / Fl (rule tags): parent shown if the track stays shown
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
      if main_menu.keep_pinned_visible then -- custom.71: pinned tracks (REAPER 7) always shown
        for i = 0, tr_count - 1 do
          local tr = reaper.GetTrack(0, i)
          if reaper.GetMediaTrackInfo_Value(tr, "B_TCPPIN") == 1 then show[tr] = true end
        end
      end
      -- custom.108: exclusions last, so they also hide a parent folder added by Fl / closest parent,
      -- or a pinned track kept visible (before, such a track stayed shown although excluded)
      for _, b in ipairs(ex) do
        for _, tr in ipairs(b.tracks) do show[tr] = nil end
      end
      for i = 0, tr_count - 1 do
        local tr = reaper.GetTrack(0, i)
        local vis = show[tr] == true
        Tracks:show_or_hide(tr, vis, vis)
      end
      -- Unselect items in hidden tracks (if hidden from TCP)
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
  else -- main_menu.show_only_tagged_tracks is false
    set_all_tracks_visible(1)
  end
  reaper.PreventUIRefresh(-1)
  reaper.TrackList_AdjustWindows(false)
  -- custom.60: always, also when a tag is switched on (ALL is a tag too): from ALL to GTR the
  -- first guitar track comes to the top, and back to ALL the guitars stay at the top.
  tcp_restore_anchor(anchor, anchor_y)
  reaper.UpdateArrange()
end

-- custom.59: keep the view on the same tracks when the shown tracks change
-- (e.g. BRASS, then ALL: the view stays on the brass tracks instead of jumping).
-- Anchor = first track shown at the top of the track view, with its position.
function tcp_top_anchor()
  -- custom.65: a scroll still in progress keeps its track. Without this, a second refresh
  -- right after the click (the view already pushed to the top) took the first track of
  -- the project as the new reference, and the view stayed at the top.
  local ps = GUI.pending_scroll
  if ps and reaper.ValidatePtr(ps.tr, "MediaTrack*") then
    return ps.tr, ps.target
  end
  -- custom.66: the view as it was at the start of this cycle, before the click changed anything
  if GUI.view_anchor and reaper.ValidatePtr(GUI.view_anchor, "MediaTrack*") then
    return GUI.view_anchor, GUI.view_anchor_y
  end
  return tcp_scan_top()
end

-- custom.67: pinned tracks (REAPER 7, B_TCPPIN) stay at the top whatever the scroll: they are
-- never used as reference, and positions are counted from the bottom of the pinned area.
PINNED_DIVIDER_PX = 10 -- custom.70: height of the bar under the pinned tracks (adjust if needed)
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
  -- custom.70: the pinned area ends with a divider bar below the last pinned track;
  -- without this margin the first track under it was partly hidden.
  if bottom > 0 then bottom = bottom + PINNED_DIVIDER_PX end
  return bottom
end

-- returns the first non-pinned track shown under the pinned area, and its position
-- relative to the bottom of the pinned area
-- custom.68: a folder track shown at the top only because it contains the tracks of the tag
-- (e.g. TOUT above the basses) is not a good reference: the first non-folder track under it
-- is preferred, if it is in view. A folder is kept when nothing else is in view.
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
        if view_h > 0 and y > view_h then break end -- below the view
        if not first then first, first_y = tr, y - pb end
        if reaper.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH") ~= 1 then return tr, y - pb end
      end
    end
  end
  return first, first_y
end

function tcp_restore_anchor(tr, old_y)
  old_y = math.max(0, old_y or 0) -- custom.64: same place on screen (a track cut at the top: at the top)
  if not tr or not reaper.ValidatePtr(tr, "MediaTrack*") then return end
  if not reaper.IsTrackVisible(tr, false) then
    -- custom.61: hidden by a collapse: its closest visible folder takes its place
    local par = reaper.GetParentTrack(tr)
    while par and not reaper.IsTrackVisible(par, false) do par = reaper.GetParentTrack(par) end
    if par then tr = par end
  end
  if not reaper.IsTrackVisible(tr, false) then
    -- hidden now: use the next track that is still shown
    local idx = reaper.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER")
    tr = nil
    for i = idx, reaper.CountTracks(0) - 1 do
      local t = reaper.GetTrack(0, i)
      if reaper.IsTrackVisible(t, false) and not tcp_is_pinned(t) then tr = t; break end
    end
    if not tr then return end
  end
  -- custom.63: REAPER only updates track positions (I_TCPY) after it has redrawn, and on
  -- Linux the direct scroll of the js extension may not move the view. So the scroll is
  -- done over the next cycles of the script, re-reading the position each time.
  GUI.pending_scroll = { tr = tr, target = old_y, cycles = 0, last_y = nil, still = 0 }
end


-- custom.63: called at each cycle of the main loop; brings GUI.pending_scroll.tr to the top.
-- custom.72: bring the first shown track of a tag to the top (under the pinned tracks)
function tag_scroll_to_first_track(btn)
  local best, best_idx
  for _, tr in ipairs(btn.tracks or {}) do
    if reaper.ValidatePtr(tr, "MediaTrack*") and reaper.IsTrackVisible(tr, false)
       and reaper.GetMediaTrackInfo_Value(tr, "B_TCPPIN") ~= 1 then
      local idx = reaper.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER")
      if not best_idx or idx < best_idx then best, best_idx = tr, idx end
    end
  end
  if not best then return end -- none of its tracks is shown right now
  GUI.pending_scroll = { tr = best, target = 0, cycles = 0, last_y = nil, still = 0 }
end

-- custom.83: right click on a tag = scroll to its first shown track.
-- custom.146: if none of its tracks is shown, nothing is turned on any more (it made two tags lit):
-- the tag flashes and a tip says that a left click shows its tracks.
function tag_reveal_and_scroll(btn)
  local any_shown = false
  for _, tr in ipairs(btn.tracks or {}) do
    if reaper.ValidatePtr(tr, "MediaTrack*") and reaper.IsTrackVisible(tr, false) then any_shown = true; break end
  end
  if not any_shown then
    GUI.flash = { btn = btn, t0 = reaper.time_precise(), hidden = true }
    return
  end
  -- custom.148: some of its tracks are shown: scroll to them and flash once (even if the view
  -- does not move, the click visibly did something); nothing is turned on
  GUI.flash = { btn = btn, t0 = reaper.time_precise(), hidden = false }
  tag_scroll_to_first_track(btn)
end

function process_pending_scroll()
  local ps = GUI.pending_scroll
  if not ps then
    -- custom.66: remember the top track at the start of each cycle (nothing changed yet)
    local a, ay = tcp_scan_top()
    GUI.view_anchor, GUI.view_anchor_y = a, ay
    return
  end
  GUI.view_anchor = nil
  local tr = ps.tr
  ps.cycles = ps.cycles + 1
  if ps.cycles > 60 or not reaper.ValidatePtr(tr, "MediaTrack*") or not reaper.IsTrackVisible(tr, false) then
    GUI.pending_scroll = nil
    return
  end
  local y = reaper.GetMediaTrackInfo_Value(tr, "I_TCPY") - (ps.target or 0) - tcp_pinned_bottom() -- custom.67
  if math.abs(y) <= 2 then GUI.pending_scroll = nil; return end
  if ps.last_y == y then
    ps.still = ps.still + 1
    if ps.still >= 4 then GUI.pending_scroll = nil; return end -- end of the project: cannot scroll further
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

-- custom.95: open the help with the system's default program
-- custom.155: the help is in the docs folder (was README.pdf / README.md next to the script)
local TT_HELP_BASE = "/docs/Lolol_Track Tags help"
function open_documentation()
  -- custom.149: the PDF first (easy to read everywhere), the Markdown file if it is missing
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


------------------------------------------------------------
function show_main_menu(x, y)
  -- custom.110: the menu is built from a list of entries; each one carries its own action,
  -- so entries can be added, moved or removed without renumbering anything.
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
  -- submenu header (not an entry); closes_parent when it is the last entry of its own parent
  local function sub(label, closes_parent)
    tokens[#tokens + 1] = ">" .. (closes_parent and "<" or "") .. label
  end
  local function toggle(key, after)
    return function() m[key] = not m[key]; if after then after() end; store_state() end
  end

  -- create / edit
  sub("Create new tag(s) from...")
  item("Track selection (tag with a bar on the left)", create_button_from_selection,
       { disabled = reaper.CountSelectedTracks(0) == 0 })
  item("Folder parent tracks (tag with a bar on the left)", function()
    local n = count_missing_folder_tags() -- custom.84: say how many tags will be created first
    if n == 0 then
      reaper.ShowMessageBox("Every folder track already has its tag: nothing to create.", "Lolol Track Tags", 0)
    elseif reaper.ShowMessageBox(("Warning: %d tag%s will be created (one per folder track without a tag).\n\nContinue?")
             :format(n, n > 1 and "s" or ""), "Lolol Track Tags", 1) == 1 then
      tt_undo_push(("create %d folder tag%s"):format(n, n > 1 and "s" or "")) -- custom.93
      create_buttons_from_folder_parents(false)
    end
  end)
  item("Rules... (tag without a bar)", rule_editor_new_rule, { last = true }) -- custom.51
  item("Edit tags...", function() rule_editor_open(nil) end, { sep = true }) -- custom.111 (was Edit tag rules)

  -- undo / redo (custom.93)
  local ul, rl = tt_undo_label(), tt_redo_label()
  item(ul and ("Undo tags: " .. ul) or "Undo tags", tt_undo, { disabled = not ul })
  item(rl and ("Redo tags: " .. rl) or "Redo tags", tt_redo, { disabled = not rl, sep = true })

  -- window
  -- custom.127: "Dock" or "Undock" (says what the click does), and the title bar option next to it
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
  -- custom.111: every option, Load / Save and the help are in the Settings tab of the tags window
  item("Settings...", function() rule_editor_open_tab("settings") end, { sep = true })

  item("Quit", function()
    rules_flush() -- custom.32
    gfx.quit()
    m.quit = true
  end, { sep = true })
  tokens[#tokens + 1] = "#Track Tags v." .. script.version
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
-- custom.48: font 2 = smaller font, for separator titles. Font 1 stays selected.
function update_small_font()
  local p = properties.buttons
  gfx.setfont(2, tt_font(p.font), math.max(9, floor((p.font_size or 14) * 0.78 + 0.5)))
  gfx.setfont(1)
end

------------------------------------------------------------
local function roundrect(x, y, w, h, r, fill, antialias)
  --
  r = floor(r)
  local aa = antialias or 1
  -- If we aren't filling it in, the original function is fine
  if fill == 0 or false then
    gfx.roundrect(x, y, w, h, r, aa)

  else

    -- Corners
    gfx.circle(x + r, y + r, r, 1, aa)
    gfx.circle(x + w - r, y + r, r, 1, aa)
    gfx.circle(x + w - r, y + h - r, r , 1, aa)
    gfx.circle(x + r, y + h - r, r, 1, aa)

    -- Ends
    gfx.rect(x, y + r, r, h - r * 2)
    gfx.rect(x + w - r, y + r, r + 1, h - r * 2)

    -- Body + sides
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
  if self.scroll_hidden then return false end -- custom.114: scrolled out of view
  return self:pointIN(mouse.x, mouse.y)
end

------------------------------------------------------------
function Element:mouseLDown()
  return gfx.mouse_cap & 1 == 1 and self:pointIN(mouse.ox, mouse.oy)
end

------------------------------------------------------------

------------------------------------------------------------
function Element:mouseLmbRelease()
  return mouse.cap & 1 == 0 and mouse.last_cap & 1 == 1 and
  self:pointIN(mouse.x, mouse.y)-- and self:pointIN(mouse.ox, mouse.oy)
end

------------------------------------------------------------
function Element:mouseRmbRelease()
  return mouse.cap & 2 == 0 and mouse.last_cap & 2 == 2 and
  self:pointIN(mouse.x, mouse.y)-- and self:pointIN(mouse.ox, mouse.oy)
end

------------------------------------------------------------

------------------------------------------------------------
local Frame = {}
extended(Frame, Element)
local Frames = {}
------------------------------------------------------------

function Frames:create_new()
  local frames = GUI.elements.frames
  local f = Frame:new(
                          0,                    --  x
                          0,                    --  y
                          gfx.w,                  --  w
                          gfx.h,                  --  h
                          0.5,                  --  r
                          0.5,                  --  g
                          0.5,                  --  b
                          1.0,                  --  a
                          "Frame",               --  lbl
                          "Verdana",            --  label font
                          14,                   --  label font size
                          1,                    -- label color r
                          1,                    -- label color g
                          1,                    -- label color b
                          1,                    -- label color a
                          0,                    -- norm_val
                          false                 -- toggle state
                        )

  f.is_focused = false

  f.tooltip_text = ""
  f.lbl_w, f.lbl_h = gfx.measurestr(f.lbl)

  f.onLmbRelease =  function()
                      if not f.is_focused then
                        f.is_focused = true
                      end
                    end

  f.onRmbRelease =  function(index)
                    end

  f.onMouseOver = function()
                    end

  f.id = reaper.genGuid()
  frames[#frames+1] = f
  return f
end

------------------------------------------------------------
function Frame:handle_mouse_events(frame_index)
  if self:mouseLDown() and gfx.mouse_cap & 1 == 0 then
    self.lmb_down_time = os.clock()
  end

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
      -- custom.148: a tag whose tracks have no colour stays grey when lit (was spk77's yellow)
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
function Button:set_color_to_track_color()
  -- custom.35: custom colour (rule tags: rule.color; folder/selection tags: custom_color)
  local custom = (self.type == "rule" and self.rule and self.rule.color) or self.custom_color
  if custom then
    self.r, self.g, self.b = ((custom >> 16) & 255) / 255, ((custom >> 8) & 255) / 255, (custom & 255) / 255
    local r, g, b = self.r * 255, self.g * 255, self.b * 255
    if self.toggle_state then
      local brightness = sqrt(0.241*r*r + 0.691*g*g + 0.068*b*b)
      if brightness < 146.8 then self:set_lbl_color(1, 1, 1, 1) else self:set_lbl_color(0, 0, 0, 1) end
    else
      self:set_lbl_color(1, 1, 1, 1)
    end
    return
  end
  local tr = self.tracks[1]
  if self.type == "rule" then
    -- custom.31: a rule tag takes the colour of the first matched track that HAS a colour
    for i = 1, #self.tracks do
      local t = self.tracks[i]
      if reaper.ValidatePtr(t, "MediaTrack*") and reaper.GetTrackColor(t) ~= 0 then
        tr = t
        break
      end
    end
  end
  if not reaper.ValidatePtr(tr, "MediaTrack*") then
    if self.type == "rule" then self:set_to_default_color() end -- custom.29: rule tag without tracks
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
      local r,g,b = self.r*255, self.g*255, self.b*255
      if self.toggle_state then
        local brightness = sqrt(0.241*r*r + 0.691*g*g + 0.068*b*b)
        -- if brightness < 130
        if brightness < 146.8 then
          r,g,b = 1,1,1
        else
          r,g,b = 0,0,0
        end
      else
        r,g,b = 1,1,1
      end
      if self.toggle_state then
        self:set_lbl_color(r, g, b, 1)
      else
        self:set_lbl_color(1, 1, 1, 1)
      end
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
-- custom.144: background colour of the REAPER theme (native colour), old fixed grey if not found
function tt_theme_bg_native()
  local ok, c = pcall(reaper.GetThemeColor, "col_main_bg2", 0)
  if ok and type(c) == "number" and c >= 0 then return c end
  return 3355443
end

-- custom.150: bar background = REAPER theme, or the user's colour (Settings > Display)
function tt_apply_bar_bg()
  if main_menu.bar_bg_custom then
    local c = tonumber(main_menu.bar_bg_color) or 0x202020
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
      b.w = properties.buttons.w -- the layout gives every tag the window's width
      if properties.buttons.h < 1 then properties.buttons.h = 1
      elseif properties.buttons.h > 3 then properties.buttons.h = 3 end -- custom.137: up to 3
      b.h = floor(b.lbl_h*properties.buttons.h+0.5)
    end
  end
  local btn_create_new = GUI.elements.extra_buttons[1]
  btn_create_new:update_lbl_size()
  btn_create_new:update_w_by_lbl_w()
end

------------------------------------------------------------
-- custom.45: exclusion. Shown tracks = tracks of the tags that are on, minus the
-- tracks of the excluded tags (only excluded tags: every track minus them).
function tag_set_excluded(btn, on)
  btn.excluded = on and true or false
  if btn.excluded then btn.toggle_state, btn.required = false, false end
  btn:set_color_to_track_color()
end

-- custom.46: "keep only" (Alt+click): only the shown tracks that are also in this tag
function tag_set_required(btn, on)
  btn.required = on and true or false
  if btn.required then btn.toggle_state, btn.excluded = false, false end
  btn:set_color_to_track_color()
end

function clear_all_exclusions() -- also clears "keep only" (custom.46)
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
    -- keep button active (behaves the same way as when clicking on a track on TCP or MCP)
    self.toggle_state = true
  end
end

------------------------------------------------------------

------------------------------------------------------------
-- Checks if tracks (guids) are still valid, removes invalid guids and
--   possible gaps from "track_guids" -table
-- Also creates a table from track pointers
-- Returns guids and track pointers in separate tables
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
      -- Move old_index's kept value to new_index's position, if it's not already there.
      if old_index ~= new_index then
        guid_table[new_index] = guid_table[old_index]
        guid_table[old_index] = nil
      end
      new_index = new_index + 1 -- Increment position of where we'll place the next kept value.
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
function Button:update_lbl_size(w, h)
  if self.type == "separator" then
    if (self.lbl or "") ~= "" then -- custom.48: titled separator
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
    if (self.lbl or "") ~= "" then -- custom.48: titled separator: as tall as its text
      self.w = self.lbl_w or 40
      self.h = (self.lbl_h or 12) + 6
      return
    end
    self.w = 12
    self.h = floor(properties.buttons.min_h * properties.buttons.h + 0.5)
    return
  end
  self.w = properties.buttons.w -- the layout gives every button the window's width
  if properties.buttons.h < 1 then properties.buttons.h = 1
  elseif properties.buttons.h > 3 then properties.buttons.h = 3 end -- custom.137: up to 3
  self.h = floor(self.lbl_h*properties.buttons.h+0.5)
end

------------------------------------------------------------
-- custom.129: one icon per kind of tag, on the left of its name (and in the tags window):
-- lightning = rule tag (finds its tracks by itself), mouse pointer = selection tag (tracks chosen
-- by hand), folder = folder tag. Shapes in 1/10 of the icon size, from (left, vertical centre).
-- custom.130: redrawn as one clean outline each (split into convex pieces that share their edges)
TAG_TYPE_ICONS = {
  ["rule"]          = { { "quad", 6.8, -5, 0.9, 1.1, 4.5, 1.1, 5.5, -1.3 },   -- custom.131: wider, thicker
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

-- custom.130: smooth icons in the bar. gfx draws shapes without anti-aliasing, so each icon is
-- drawn 4x bigger in a hidden image, reduced to 2x there, and reduced again when shown: the
-- reductions average the pixels and smooth the edges. One cached image per kind, colour and size.
local TT_ICO_CACHE, TT_ICO_FIRST, TT_ICO_LAST, TT_ICO_TMP = {}, 900, 1018, 1019
local tt_ico_next = TT_ICO_FIRST
local function tt_clear_img(slot, w, h, r, g, b)
  gfx.setimgdim(slot, -1, -1)
  gfx.setimgdim(slot, w, h)
  gfx.dest = slot
  -- transparent, but in the icon's own colour (custom.135): with a black transparent background,
  -- the reductions mixed black into the edges and white icons looked thinner than black ones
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

-- custom.137: rounded rectangle filled one pixel row at a time: no overlapping pieces (a see-through
-- fill showed rounds where they overlapped) and nothing drawn past the right edge.
-- left / right: round that side (true) or keep it square (false).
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
  -- custom.49: number of tracks on the right (small font), label kept clear of it
  -- and of the selection band on the left.
  local pad_r = 4
  if main_menu.show_track_count and self ~= GUI.elements.extra_buttons[1] then
    -- custom.142: counted again only when the project or the tag's tracks change (it was counted
    -- for every tag 30 times a second, checking each track)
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
    -- custom.137: kept clear of a thick and rounded edge
    local et = properties.buttons.edge_thickness or 1
    local rad = properties.buttons.edge_radius / 100 * 0.5 * h
    local inset = 4 + et + floor(rad * 0.35 + 0.5)
    gfx.x, gfx.y = x + w - nw - inset, y + floor((h - gfx.texth) * 0.5 + 0.5)
    gfx.drawstr(ns)
    gfx.setfont(1)
    pad_r = nw + inset + 3
  end
  local pad_l = 4
  if main_menu.show_type_icons ~= false and TAG_TYPE_ICONS[self.type]
     and self ~= GUI.elements.extra_buttons[1] then -- custom.133: can be hidden (Settings)
    -- custom.129: the icon always shows; a name too long for the button is cut, not the icon
    local isz = max(6, floor(gfx.texth * 0.8 + 0.5))
    -- custom.132: off = a small rounded square ("pill") in the tag colour with the icon on it,
    -- white, or black on a light colour; on = the dark icon on the filled button, as before
    local ps = max(isz, floor(h * 0.64 + 0.5)) -- custom.135: back to the custom.132 size
    local px, py = x + 4, floor(y + (h - ps) * 0.5 + 0.5)
    if self.toggle_state then
      draw_tag_type_icon_smooth(self.type, px + floor((ps - isz) * 0.5), y + h * 0.5, isz, 0.11, 0.12, 0.13, 0.9)
    else
      -- custom.136: a coloured band on the whole left side (same width as the pill and its
      -- margins: the name does not move), rounded like the button on the left, square on the right
      local bw = ps + 6
      local rad = floor(properties.buttons.edge_radius / 100 * 0.5 * h)
      gfx.set(self.r, self.g, self.b, 1)
      fill_roundrect_rows(x, y, bw, h, rad, true, false) -- custom.137: square on the right, exactly
      local lum = 0.299 * self.r + 0.587 * self.g + 0.114 * self.b
      local ic = lum > 0.67 and 0.10 or 0.96
      draw_tag_type_icon_smooth(self.type, x + floor((bw - isz) * 0.5), y + h * 0.5, isz, ic, ic, ic, 1)
    end
    pad_l = 4 + ps + 4
  end
  gfx.set(self.lbl_r, self.lbl_g, self.lbl_b, self.lbl_a)
  local tw = gfx.measurestr(self.lbl)
  gfx.y = y
  if (w - tw) * 0.5 >= math.max(pad_l, pad_r) then
    gfx.x = x
    gfx.drawstr(self.lbl, 1|4, x+w, y+h)                  -- centred on the button
  elseif tw <= w - pad_l - pad_r then
    gfx.x = x + pad_l
    gfx.drawstr(self.lbl, 1|4, x+w-pad_r, y+h)            -- centred between band and number
  else
    gfx.x = x + pad_l
    gfx.drawstr(self.lbl, 0|4, x+w-pad_r, y+h)            -- too long: clipped before the number
  end
end

------------------------------------------------------------
SEP_TITLE_NUDGE = -1 -- custom.119: separator titles: pixels down (+) or up (-); custom.138: 1 px up

-- custom.137: separator titles are written twice as big in a hidden image filled with the bar
-- background, then shown at half size: the reduction smooths the small text. One image per title,
-- size and colour (cache), rebuilt only when one of them changes.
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
  if self.scroll_hidden then return x,y,w,h end -- custom.114
  if self.hidden and self.type ~= "separator" then
    return x,y,w,h -- custom.30: rule tag with Visible unticked
  end

  -- custom.2-exp: separator is visual only; it never controls track visibility.
  if self.type == "separator" then
    if not self.hidden and (self.lbl or "") ~= "" then
      -- custom.49: titled separator: name only (no line), lighter grey, vertically centred.
      -- Capitals have no descender, so the text is pushed down a little to look centred.
      gfx.setfont(2)
      local txt = self.lbl:upper()
      local a = self:mouseIN() and 1 or 0.9
      gfx.set(0.78, 0.80, 0.82, a)
      gfx.x = x + 2
      -- custom.53: was still too high (about 6 px on a small font): pushed down by half a text line
      -- custom.119: about 3 px higher than custom.83 (they looked too low again); SEP_TITLE_NUDGE moves
      -- every separator title up (negative) or down (positive), in pixels
      gfx.y = y + floor((h - gfx.texth) * 0.5 + gfx.texth * 0.12 + 0.5) + max(1, floor(gfx.texth * 0.25 + 0.5)) + SEP_TITLE_NUDGE
      -- custom.137: smooth text (see draw_text_smooth); the hover still makes it a little brighter
      local small = math.max(9, floor((properties.buttons.font_size or 14) * 0.78 + 0.5))
      local lv = a >= 1 and 0.86 or 0.78
      draw_text_smooth(txt, small, gfx.x, gfx.y, lv, lv + 0.02, lv + 0.04)
      gfx.setfont(1)
      return x,y,w,h
    end
    -- custom.19: a separator is just empty space. A faint line appears only
    -- under the mouse, so it can still be found and right-clicked (Remove separator).
    if self.hidden or not self:mouseIN() then -- custom.25: hidden in auto sorting
      return x,y,w,h
    end
    gfx.set(0.65, 0.65, 0.65, 0.35)
    local cy = floor(y + h * 0.5 + 0.5)
    gfx.line(x + 2, cy, x + w - 2, cy)
    return x,y,w,h
  end

  if self.type == "master action" or self.type == "folder action" or self.type == "all action" then
    -- custom.48: "tool" style: flat grey, no coloured outline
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
        -- custom.146: number of tracks of the project (same option and style as the tags)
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

  local tr = self.tracks[1]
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

  if self == GUI.elements.extra_buttons[1] then
    return
  end
  if self.toggle_state then
    roundrect(x,y,w,h,radius,1)
  else
    roundrect(x,y,w,h,radius,1)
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
    -- custom.48: the tag under the mouse is slightly lighter
    gfx.set(1, 1, 1, 0.09)
    fill_roundrect_rows(x, y, w, h, properties.buttons.edge_radius/100*0.5*h, true, true) -- custom.137
  end
  self:draw_lbl()
  local fl = GUI.flash
  if fl and fl.btn == self then -- custom.146: 3 short flashes
    local t = reaper.time_precise() - fl.t0
    if t < (fl.hidden and 0.9 or 0.3) then -- custom.148: one flash when its tracks are shown
      if floor(t / 0.15) % 2 == 0 then
        gfx.set(1, 1, 1, 0.35)
        fill_roundrect_rows(x, y, w, h, properties.buttons.edge_radius/100*0.5*h, true, true)
      end
    end
  end
  if self.required then
    -- custom.46: "keep only" tag: green outline
    local et = properties.buttons.edge_thickness
    local rr = properties.buttons.edge_radius/100*0.5*h
    gfx.set(0.3, 0.85, 0.4, 1)
    for i = 0, et - 1 do roundrect(x + i, y + i, w - 2*i, h - 2*i, max(0, rr - i), 0) end
  end
  if self.excluded then
    -- custom.45: excluded tag: red outline, label struck through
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
  -- custom.129: the band on the left of selection tags is replaced by the kind icon (draw_lbl)
  if main_menu.all_paused and self ~= GUI.elements.extra_buttons[1] then
    -- custom.76: ALL is on: the tags are greyed (kept, not applied)
    gfx.set(GUI.bg_col_r, GUI.bg_col_g, GUI.bg_col_b, ALL_DIM) -- custom.90: lighter (was 0.62)
    gfx.rect(x, y, w, h, 1)
  end
  return x,y,w,h
end

------------------------------------------------------------
local move_manual_tag -- custom.6-exp: forward declaration for drag handler

-- custom.20: Shift+click range selection, in the order the tags are displayed
-- (GUI.visual_order is rebuilt by update_button_positions; separators excluded).
function select_tag_range(from_btn, to_btn)
  local list = GUI.visual_order or {}
  local i1, i2
  for i = 1, #list do
    if list[i] == from_btn then i1 = i end
    if list[i] == to_btn then i2 = i end
  end
  if not i1 or not i2 then return false end -- first tag no longer exists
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

function Button:handle_mouse_events(btn_index)
  if GUI.edit_box_has_focus then
    return
  end
  if self.type == "folder action" or self.type == "master action" or self.type == "all action" then -- custom.40/42/76
    if self:mouseLmbRelease() then self.onLmbRelease()
    elseif self:mouseRmbRelease() then
      -- custom.131: right-click on the top row (MASTER, ALL, icons) = main menu, so it can
      -- still be opened when the tags fill the whole bar
      show_main_menu()
    end
    return
  end

  -- custom.21: latch Shift while the left button is held, instead of reading it
  -- only at the release instant (unreliable on Linux). Reset at each new press.
  if gfx.mouse_cap & 1 == 1 then
    if not GUI.shift_latch_down then
      GUI.shift_latch_down = true
      GUI.shift_latch = false
    end
    if gfx.mouse_cap & 8 == 8 or mouse.cap & 8 == 8
       or reaper.JS_Mouse_GetState(8) & 8 == 8 then -- custom.22: system Shift state, independent of window focus
      GUI.shift_latch = true
    end
    if not GUI.alt_latch_down then -- custom.45: same for Alt (exclusion)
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

  -- custom.16: CTRL + ALT + left-drag = manual tag reorder (was ALT only).
  -- Ordinary clicks and CTRL-only behavior remain untouched.
  if not self.hidden then -- custom.25: separators can be dragged too
    GUI.drag_order = GUI.drag_order or {active=false, btn=nil}
    local ctrl_alt_down = gfx.mouse_cap&4 == 4 and gfx.mouse_cap&16 == 16
    local lmb_down = gfx.mouse_cap&1 == 1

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
        if not b.hidden then candidates[#candidates+1] = b end -- custom.25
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
        tt_undo_push(self.type == "separator" and "move separator" or "move tag") -- custom.93
        move_manual_tag(self.id, target.id)
        -- custom.19: a hand-made move switches to manual sorting and is saved.
        main_menu.button_ordering = 3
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
      local ret = gfx.showmenu("Rename separator...||Remove separator|Remove all separators")
      if ret == 1 then
        -- custom.48: a title for the separator (empty = plain separator)
        local ok, title = reaper.GetUserInputs("Separator title", 1, "Title (empty = none):,extrawidth=120",
                                               self.lbl or "")
        if ok then
          tt_undo_push("rename separator") -- custom.93
          self.lbl = title:gsub("^%s+", ""):gsub("%s+$", "")
          self:update_lbl_size()
          self:update_w_by_lbl_w()
          update_button_positions()
          store_btns()
        end
        return
      end
      -- custom.36: remove by identity. The index found at mouse-down could point
      -- to another button once the list had been re-sorted in between.
      local s_btns = GUI.elements.buttons.selection_type
      if ret == 2 or ret == 3 then tt_undo_push(ret == 2 and "remove separator" or "remove all separators") end -- custom.93
      for i = #s_btns, 1, -1 do
        if (ret == 2 and s_btns[i] == self) or (ret == 3 and s_btns[i].type == "separator") then
          table.remove(s_btns, i)
        end
      end
      if ret > 0 then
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
    -- custom.82: plain left click = show only this tag again (as before custom.75), then scroll to it
    local was_paused = main_menu.all_paused
    end_all_pause() -- custom.76
    if main_menu.show_only_tagged_tracks then
      -- custom.20: Shift+click = turn on every tag between the last clicked tag
      -- and this one (display order); all other tags are turned off.
      local anchor = GUI.range_anchor
      local shift_click = GUI.shift_latch or gfx.mouse_cap & 8 == 8 -- custom.21
      -- custom.111: Alt shortcuts removed (Alt+click moves windows on Linux Mint)
      local ctrl_click = mouse.ctrl or gfx.mouse_cap & 4 == 4
      GUI.shift_latch = false
      GUI.alt_latch = false
      if ctrl_click and shift_click then
        -- custom.111: Ctrl+Shift+click = keep only the tracks also in this tag (again: off)
        tag_set_required(self, not self.required)
      elseif shift_click and anchor and anchor ~= self and select_tag_range(anchor, self) then
        -- range applied; the anchor stays on the first tag
      else
        if was_paused and self.toggle_state and not mouse.ctrl then self.toggle_state = false end -- lit + ALL: show it
        self.toggle_state = not self.toggle_state
        if not mouse.ctrl then-- and self.toggle_state then
          self:set_other_buttons_off(btn_index)
          clear_all_exclusions() -- custom.45: a plain click starts again from scratch
        end
        if self.toggle_state then self.excluded, self.required = false, false end
        self:set_color_to_track_color()
        GUI.range_anchor = self -- custom.20
        GUI.scroll_after_click = self.toggle_state and not mouse.ctrl -- custom.82
      end
    else
      scroll_to_track(tr)
    end
    self.onLmbRelease()
    if GUI.scroll_after_click then tag_scroll_to_first_track(self) end -- custom.82
    GUI.scroll_after_click = false
    store_btns(proj_id)
  elseif self:mouseRmbRelease() then
    local rshift = GUI.shift_latch or gfx.mouse_cap & 8 == 8
    local rctrl = mouse.ctrl or gfx.mouse_cap & 4 == 4
    if rshift and rctrl and main_menu.show_only_tagged_tracks then
      -- custom.123: Ctrl+Shift+right-click = exclude this tag's tracks (again: no longer excluded)
      -- (was Shift+right-click; now the pair of Ctrl+Shift+click = keep only)
      GUI.shift_latch = false
      end_all_pause()
      tag_set_excluded(self, not self.excluded)
      self.onLmbRelease() -- update_visibility
      store_btns(proj_id)
    elseif rctrl or not main_menu.show_only_tagged_tracks then
      GUI.shift_latch = false
      -- custom.75: Ctrl+right-click = tag menu (was the plain right click)
      self.onRmbRelease(btn_index)
      store_btns()
    else
      -- custom.82: right click = scroll to this tag's first track (one tag, no multi-selection).
      -- custom.83: if none of its tracks is shown, the tag is added to the shown ones
      -- (like Ctrl+click): nothing already shown is hidden.
      tag_reveal_and_scroll(self)
      store_btns(proj_id)
    end
  else
  end
end

------------------------------------------------------------
-- Button related functions
------------------------------------------------------------
local Buttons = {}
------------------------------------------------------------
function Buttons:create_new(btn_type)
  local folder_type_btns = GUI.elements.buttons.folder_type
  local selection_type_btns = GUI.elements.buttons.selection_type
  local extra_btns = GUI.elements.extra_buttons
  local d = default_values.buttons
  local btn = Button:new(
                          0,                    --  x
                          0,                    --  y
                          d.w,                  --  w
                          d.h,                  --  h
                          0.5,                  --  r
                          0.5,                  --  g
                          0.5,                  --  b
                          1.0,                  --  a
                          "Tag " .. #GUI.elements.buttons.selection_type + 1,  --  lbl (button name)
                          "Verdana",              --  label font
                          14,                   --  label font size
                          1,                    -- label color r
                          1,                    -- label color g
                          1,                    -- label color b
                          1,                    -- label color a
                          0,                    -- norm_val
                          false                 -- toggle state
                        )

  btn.tracks = {}
  btn.track_guids = {} -- from version 0.2.6 ->
  btn.type = btn_type or ""
  btn.tooltip_text = ""
  btn.lbl_w, btn.lbl_h = gfx.measurestr(btn.lbl)
  btn.track_color = {r=0,g=0,b=0}

  btn.onLmbRelease =  function()
                        update_visibility()
                      end

  btn.onRmbRelease =
                  function(buttonindex)
                    if btn.type ~= "folder parent" and btn.type ~= "selection" and btn.type ~= "rule" then -- custom.29
                      return
                    end
                    gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
                    local m = button_menu
                    -- custom.103: menu built from a list; each entry keeps its original number
                    -- (handled below), so entries can be moved freely. "Remove lit tags" removed:
                    -- "Remove tag" on a lit tag already removes every lit tag.
                    local items = {}
                    local function item(num, label, flag) items[#items + 1] = { num = num, label = label, flag = flag or "" } end
                    local function sep() if #items > 0 then items[#items].sep = true end end
                    item(1, "Rename tag")
                    item(2, "Remove tag")
                    item(3, "Update tag", btn.type ~= "selection" and "#" or "") -- custom.29: selection tags only
                    if btn.type == "rule" then
                      item(7, "Edit rules...") -- custom.32
                      item(8, "Copy as selection tag") -- custom.104: was "Copy as fixed tag"
                    end
                    sep()
                    item(5, "Insert separator before") -- custom.24
                    item(6, "Insert separator after")
                    sep()
                    if btn.type ~= "rule" then -- custom.35: folder / selection tags
                      item(7, "Set colour...")
                      item(8, "Use track colour", btn.custom_color and "" or "#")
                      sep()
                    end
                    -- custom.111: Keep only / Exclude: Ctrl+Shift+click / Ctrl+Shift+right-click only (custom.123)
                    local parts = {}
                    for _, it in ipairs(items) do parts[#parts + 1] = it.flag .. it.label .. (it.sep and "|" or "") end
                    m.str = table.concat(parts, "|")
                    local ret = gfx.showmenu(m.str)
                    ret = (items[ret] and items[ret].num) or 0 -- custom.103: back to the original numbers
                    if ret == 1 then
                      local newname = tt_ask_tag_name("Rename", "Set new tag name:", btn.lbl, btn) -- custom.150
                      if newname then
                        tt_undo_push("rename tag") -- custom.93
                        btn.lbl = newname
                        btn:update_lbl_size(w, h)
                        btn:update_w_by_lbl_w()
                        if btn.type == "rule" then rules_save_global() end -- custom.32
                      end
                      sort_buttons()
                      update_button_positions()
                    elseif ret == 2 and btn.toggle_state and #lit_tags() > 1 then
                      remove_lit_tags() -- custom.92: Remove tag on a lit tag = every lit tag (with a warning)
                    elseif ret == 2 then
                      tt_undo_push("remove tag " .. (btn.lbl or "")) -- custom.93
                      btn.removed = true -- custom.29: rule tags may have no tracks, so mark it
                      rule_editor_forget(btn)
                      btn.tracks = {}
                      btn.track_guids = {}
-- TODO: remove by index
                      -- button is automatically removed if button's "tracks" -table is empty
                      remove_obsolete_buttons()
                      update_button_positions()
                      update_visibility()
                      if btn.type == "rule" then rules_save_global() end -- custom.32
                    elseif ret == 3 then
                      -- X-Raym mod
                      btn.type = "selection"
                      btn.tracks = {}
                      btn.track_guids = {}
                      local sel_tr_count = reaper.CountSelectedTracks(0)
                      for i=1, sel_tr_count do
                        local tr = reaper.GetSelectedTrack(0, i-1)
                        local retval, tr_name = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
                        btn.tracks[#btn.tracks+1] = tr
                        btn.track_guids[#btn.track_guids+1] = reaper.GetTrackGUID(tr) -- from version 0.2.6 ->
                        btn.tooltip_text = btn.tooltip_text .. tr_name .. "\n"
                      end
                    elseif (ret == 5 or ret == 6) and main_menu.button_ordering ~= 3 then
                      -- custom.26: no automatic switch to manual sorting; just inform.
                      reaper.ShowMessageBox("Separators can only be added or shown in manual sorting.\n\nFirst choose: Sort buttons > manually (Ctrl+Alt+drag).", "Lolol Track Tags", 0)
                    elseif ret == 5 or ret == 6 then
                      -- custom.25: a separator is an independent item, inserted
                      -- before (5) or after (6) this tag in the manual order.
                      enter_manual_order() -- already manual here: only syncs the order
                      tt_undo_push("insert separator") -- custom.93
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
                      -- custom.29: edit the rule
                      rule_editor_open(btn)
                    elseif ret == 9 then
                      -- custom.46: keep only / no longer
                      tag_set_required(btn, not btn.required)
                      update_visibility()
                    elseif ret == 10 then
                      -- custom.45: exclude / no longer exclude this tag's tracks
                      tag_set_excluded(btn, not btn.excluded)
                      update_visibility()
                    elseif ret == 7 and btn.type ~= "rule" then
                      -- custom.35: colour of its own for a folder / selection tag
                      local okc, native = reaper.GR_SelectColor(reaper.GetMainHwnd())
                      if okc and okc ~= 0 then
                        local cr, cg, cb = reaper.ColorFromNative(native)
                        btn.custom_color = (cr << 16) | (cg << 8) | cb
                        btn:set_color_to_track_color()
                        store_btns()
                      end
                    elseif ret == 8 and btn.type ~= "rule" then
                      btn.custom_color = nil -- custom.35: back to the track colour
                      btn:set_color_to_track_color()
                      store_btns()
                    elseif ret == 8 and btn.type == "rule" then
                      -- custom.32: copy the current tracks into a fixed tag of this
                      -- project; the rule (common to all projects) is kept.
                      if #btn.tracks == 0 then
                        reaper.ShowMessageBox("This rule does not match any track in this project.", "Lolol Track Tags", 0)
                      else
                        local nb = Buttons:create_new("selection")
                        nb.lbl = tt_unique_name(btn.lbl, nb) -- custom.150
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

  btn.onMouseOver = function()
                    end

  btn.id = reaper.genGuid()
  if btn.type == "folder parent" then
    folder_type_btns[#folder_type_btns+1] = btn
  elseif  btn.type == "selection" then
    selection_type_btns[#selection_type_btns+1] = btn
  elseif  btn.type == "separator" then
    selection_type_btns[#selection_type_btns+1] = btn
  elseif  btn.type == "rule" then -- custom.29: rule tags live with the custom tags
    selection_type_btns[#selection_type_btns+1] = btn
  elseif  btn.type == "" then
    extra_btns[#extra_btns+1] = btn
  end


  btn.tooltip_text = ""--btn.lbl

  return btn
end

------------------------------------------------------------
-- custom.25: separators are independent items of the manual order.
-- GUI.manual_order = list of ids (tags AND separators), in display order.

local function tag_and_sep_lists()
  local tags, seps = {}, {}
  for _, b in ipairs(GUI.elements.buttons.folder_type or {}) do tags[#tags+1] = b end
  for _, b in ipairs(GUI.elements.buttons.selection_type or {}) do
    if b.type == "separator" then seps[#seps+1] = b else tags[#tags+1] = b end
  end
  return tags, seps
end

-- Make GUI.manual_order consistent with the existing buttons:
-- drop ids that no longer exist, append new tags, place separators missing
-- from the list (older versions anchored them to a tag) next to their tag.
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

-- Switch to manual sorting, starting from the order currently displayed.
-- Separators keep their place after the tag that preceded them before.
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
  sync_rule_pos_from_manual_order() -- custom.54
end

-- custom.54: a drag in the tag bar also reorders the rows of the rules window, so
-- both orders stay the same (before, the next edit in the window undid the drag).
function sync_rule_pos_from_manual_order()
  local by_id, list = {}, rule_buttons_in_order()
  if #list == 0 then return end
  for _, b in ipairs(list) do by_id[b.id] = b end
  local k, done = 0, {}
  for _, id in ipairs(GUI.manual_order or {}) do
    local b = by_id[id]
    if b and not done[b] then k = k + 1; b.rule_pos = k; done[b] = true end
  end
  for _, b in ipairs(list) do -- rules not in the bar order (should not happen): after the others
    if not done[b] then k = k + 1; b.rule_pos = k end
  end
  rules_save_global()
  if RuleEditor then RuleEditor.edit_gen = (RuleEditor.edit_gen or 0) + 1 end
end

function update_button_positions()
  -- custom.139: rewritten for the vertical bar only (the horizontal / fit-to-window layouts and
  -- variable-width buttons are gone): every row takes the width of the window.
  local p = properties.buttons
  -- custom.113: one spacing everywhere: the gap between buttons sharing a row (MASTER / ALL,
  -- the top icons) is the same as between two tags
  p.pad_x = p.pad_y
  local btns = GUI.elements.buttons
  local search_box = GUI.elements.edit_boxes[1]
  local f_btns, s_btns = btns.folder_type, btns.selection_type
  local extra_btn = GUI.elements.extra_buttons[1]
  local row_w = math.max(12, gfx.w - 2 * p.start_x)
  local x, y = p.start_x, p.start_y
  main_frame.w, main_frame.h = gfx.w, gfx.h

  local top_y = p.start_y
  -- custom.76: first row = MASTER and/or ALL, sharing the width of the tags
  local row1 = {}
  local mb = GUI.elements.master_button -- custom.42
  if mb and main_menu.show_master_button then row1[#row1 + 1] = mb end
  local allb = GUI.elements.all_button
  if allb and main_menu.show_all_button then row1[#row1 + 1] = allb end
  if #row1 > 0 then
    -- custom.78: if MASTER and ALL don't both fit side by side (dot + text), each gets its own row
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
      if col == per_row then -- next row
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
    -- custom.41 / custom.115: the icon buttons share one row, as wide as the tags
    local fab = GUI.elements.folder_action_buttons or {}
    if #fab > 0 then
      for _, ab in ipairs(fab) do
        ab:update_lbl_size()   -- labels are only used for the height (same as the tags)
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
    -- custom.112: as tall as a tag button
    local th = 0
    for _, t in ipairs(s_btns or {}) do
      if t.type ~= "separator" and t.h and t.h > th then th = t.h end
    end
    if th == 0 then th = floor(gfx.texth * (p.h or 1.2) + 0.5) end
    search_box.h = math.max(18, th)
    y = top_y + search_box.h + p.pad_y
  end
  GUI.tags_top = y -- custom.114: the tag list starts here (scrolled area)

  -- custom.25: display list.
  --   manual sorting  -> GUI.manual_order (tags AND separators, freely placed)
  --   auto sorting    -> tags only (folder tags first, then the others); separators hidden (kept)
  GUI.manual_order = GUI.manual_order or {}
  GUI.drag_order = GUI.drag_order or {active=false, btn=nil}
  local visual_btns = {}
  local manual = main_menu.button_ordering == 3

  for i = 1, #s_btns do
    local t = s_btns[i]
    if t.type == "separator" then t.hidden = not manual
    else t.hidden = t.visible == false end -- custom.30 / custom.117
  end
  for i = 1, #f_btns do f_btns[i].hidden = f_btns[i].visible == false end -- custom.117

  if manual then
    sync_manual_order()
    local by_id = {}
    for i = 1, #f_btns do by_id[f_btns[i].id] = f_btns[i] end
    for i = 1, #s_btns do by_id[s_btns[i].id] = s_btns[i] end
    for _, id in ipairs(GUI.manual_order) do
      local b = by_id[id]
      if b and not (b.type ~= "separator" and b.hidden) then visual_btns[#visual_btns + 1] = b end
    end
  else
    for i = 1, #f_btns do
      if not f_btns[i].hidden then visual_btns[#visual_btns + 1] = f_btns[i] end
    end
    for i = 1, #s_btns do
      if s_btns[i].type ~= "separator" and not s_btns[i].hidden then visual_btns[#visual_btns + 1] = s_btns[i] end
    end
  end

  -- custom.20: the displayed tag order, for Shift+click range selection
  GUI.visual_order = {}
  for i = 1, #visual_btns do
    if visual_btns[i].type ~= "separator" then GUI.visual_order[#GUI.visual_order + 1] = visual_btns[i] end
  end

  for i = 1, #visual_btns do
    local b = visual_btns[i]
    b.w = row_w
    if b.type == "separator" and (b.lbl or "") == "" then
      -- thin but clickable row; the line itself is drawn under the mouse only
      b.h = math.max(6, floor((p.min_h * p.h) * 0.35 + 0.5))
    elseif b.type == "separator" then
      b:update_lbl_size() -- custom.48: titled separator keeps its text height
      b.h = (b.lbl_h or 12) + 6
    end
    b.x, b.y = x, y
    y = y + b.h + p.pad_y -- custom.18
  end

  if extra_btn then
    extra_btn.w, extra_btn.x, extra_btn.y = row_w, x, y
  end

  apply_tag_scroll() -- custom.114
  return x, y
end

-- custom.114: scroll of the tag list (mouse wheel). The top buttons (MASTER, ALL, icons,
-- search) stay in place; tags moved above them or below the window are not drawn or clickable.
function apply_tag_scroll()
  local top = GUI.tags_top or 0
  local list = {}
  for _, b in ipairs(GUI.visual_order or {}) do list[#list + 1] = b end
  local plus = GUI.elements.extra_buttons[1]
  if plus then list[#list + 1] = plus end
  -- custom.130: separators are not in visual_order: they scroll with the tags too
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
local Pane = {}
extended(Pane, Element)
------------------------------------------------------------
function Pane:handle_mouse_events(pane_index)
  if self:mouseLDown() then
    self.y = mouse.y
    if GUI.drag then
      GUI.drag = false
    end
  end
  if self:mouseLmbRelease() then
    if self.toggle_state then
    else
    end
    self.onLmbRelease()
  elseif self:mouseRmbRelease() then
    self.onRmbRelease(btn_index)
  else
 end
end

------------------------------------------------------------
function on_gui_resize(w, h)
  GUI.dock, GUI.x, GUI.y, GUI.w, GUI.h = gfx.dock(-1,0,0,0,0)
  update_button_positions(w, h)
end

------------------------------------------------------------
function draw_btn_create_new()
  local btn_create_new = GUI.elements.extra_buttons[1]
  if btn_create_new and main_menu.show_plus_button ~= false then -- custom.137: can be hidden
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

-- custom.7-exp: purely visual drag feedback.
-- Does not mutate button positions or ordering; the actual move still happens only on mouse release.
local function draw_manual_drag_overlay()
  local d = GUI.drag_order
  if not d or not d.active or not d.btn then
    return
  end

  local btn = d.btn
  local mx, my = gfx.mouse_x, gfx.mouse_y

  -- 1) Dim the original button position.
  gfx.set(GUI.bg_col_r, GUI.bg_col_g, GUI.bg_col_b, 0.55)
  gfx.rect(btn.x, btn.y, btn.w, btn.h, 1)

  -- 2) Find current drop target and show an insertion cue.
  local target = nil
  local candidates = {}

  for _, b in ipairs(GUI.elements.buttons.folder_type or {}) do
    candidates[#candidates+1] = b
  end
  for _, b in ipairs(GUI.elements.buttons.selection_type or {}) do
    if not b.hidden then -- custom.25: visible separators are drop targets too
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

  -- 3) Draw a ghost copy that follows the mouse.
  local ghost_w = btn.w
  local ghost_h = btn.h
  local gx = mx - ghost_w * 0.5
  local gy = my - ghost_h * 0.5

  local radius = properties.buttons.edge_radius/100*0.5*ghost_h
  local edge = properties.buttons.edge_thickness

  -- Outer color uses the tag's own color.
  gfx.set(btn.r or 0.7, btn.g or 0.7, btn.b or 0.7, 0.88)
  roundrect(gx, gy, ghost_w, ghost_h, radius, 1)

  -- Inner background keeps the ghost readable while making it visibly "floating".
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

  -- Label.
  gfx.set(btn.lbl_r or 1, btn.lbl_g or 1, btn.lbl_b or 1, 0.95)
  gfx.x, gfx.y = gx, gy
  gfx.drawstr(btn.lbl or "", 1|4, gx + ghost_w, gy + ghost_h)
end

function draw_and_update_buttons()
  local tip = ""
  local inside = gfx.mouse_x >= 0 and gfx.mouse_y >= 0 and gfx.mouse_x < gfx.w and gfx.mouse_y < gfx.h
  local mb = GUI.elements.master_button
  if mb and main_menu.show_master_button then -- custom.42: follows the real master visibility
    local on = reaper.GetMasterTrackVisibility() & 1 == 1
    if on ~= mb.toggle_state then mb.toggle_state = on end
    mb:set_to_default_color()
    mb.a, mb.lbl_a = 1, 1
    mb:draw()
    if inside and mb:pointIN(gfx.mouse_x, gfx.mouse_y) then tip = mb.tip end
  end
  local allb = GUI.elements.all_button
  if allb and main_menu.show_all_button then -- custom.76
    allb.toggle_state = main_menu.all_paused
    allb:draw()
    if inside and allb:pointIN(gfx.mouse_x, gfx.mouse_y) then tip = allb.tip end
  end
  if main_menu.show_folder_buttons then -- custom.40
    for _, ab in ipairs(GUI.elements.folder_action_buttons or {}) do
      ab.a, ab.lbl_a = 1, 1
      ab:draw()
      if inside and ab:pointIN(gfx.mouse_x, gfx.mouse_y) then tip = ab.tip or "" end
    end
  end
  if main_menu.show_search_box then -- custom.125: reminder of the search shortcuts
    local sb = GUI.elements.edit_boxes and GUI.elements.edit_boxes[1]
    if inside and sb and sb.x and gfx.mouse_x >= sb.x and gfx.mouse_x < sb.x + (sb.w or 0)
       and gfx.mouse_y >= sb.y and gfx.mouse_y < sb.y + (sb.h or 0) then
      tip = "Search: part of a track name\n#i  tracks with an instrument\n#r  tracks with receives\n"
         .. "#s  tracks with sends\n#fx  tracks with FX (#fx reverb: FX name)\n"
         .. "#i piano: instrument AND name\nMore: tags window > Syntax tab"
    end
  end
  if GUI.flash then -- custom.146: why the right click did not scroll
    local t = reaper.time_precise() - GUI.flash.t0
    if GUI.flash.hidden and t < 2.5 then
      tip = "Tracks hidden - left-click to show them"
    elseif t >= 2.5 then
      GUI.flash = nil
    end
  end
  if tip ~= (GUI.last_tip or "") then -- custom.41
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

  -- custom.114: thin scroll indicator on the right when the tag list is longer than the window
  if (GUI.tag_scroll_max or 0) > 0 then
    local top = GUI.tags_top or 0
    local h = gfx.h - top
    local total = h + GUI.tag_scroll_max
    local bh = math.max(12, floor(h * h / total))
    local by = top + floor((h - bh) * (GUI.tag_scroll or 0) / GUI.tag_scroll_max)
    gfx.set(1, 1, 1, 0.25)
    gfx.rect(gfx.w - 3, by, 2, bh, 1)
  end

  -- custom.36: no tag -> say what this window is (it has the colour of REAPER)
  local tag_count = 0
  for _, v in pairs(GUI.elements.buttons) do
    for i = 1, #v do
      if v[i].type ~= "separator" and not v[i].hidden then tag_count = tag_count + 1 end
    end
  end
  if tag_count == 0 then draw_empty_hint() end
end

-- custom.36: text shown while the window has no tag
function draw_empty_hint()
  local _, fn = reaper.EnumProjects(-1, "")
  local proj = (fn or ""):match("([^/\\]+)$") or ""
  if proj == "" then proj = "(unsaved project)" end
  local lines = { { "Lolol Track Tags", 1, 1, 1, 0.9 }, { proj, 1, 1, 1, 0.7 }, { "", 1, 1, 1, 0 },
                  { "right-click: menu", 1, 1, 1, 0.45 } }
  local lh = gfx.texth + 2
  local y = GUI.tags_top or properties.buttons.start_y -- custom.150: below the top row
  local plus = GUI.elements.extra_buttons[1]
  if reaper.GetSelectedTrack(0, 0) and plus then y = plus.y + plus.h + lh end -- below "+ track"
  local free = gfx.h - y
  if free < #lines * lh then lines = { lines[#lines] } end -- custom.150: no room: "right-click: menu" only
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
  btn:update_lbl_size(w, h)
  btn:update_w_by_lbl_w()
  btn.a = 0.4
  btn.lbl_a = 0.4
  btn.onLmbRelease =  function()
                        create_button_from_selection()
                      end
  return btn
end

------------------------------------------------------------
-- custom.41: folder icon with an arrow (down = expand, up = collapse), drawn in
-- the label colour and centred; it shrinks if the button gets narrower than it.
-- custom.96: PNG icons from the "resources" folder next to the script (loaded once). custom.97: was "icons".
-- If a file is missing, the drawn icon below is used instead.
local TT_ICON_FILES = { [0] = "tt_uncollapse.png", [2] = "tt_collapse.png", [3] = "tt_minimize.png",
                        [4] = "tt_settings.png" } -- custom.123: gear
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
      gfx.set(1, 1, 1, 1) -- custom.124: always fully shown (was 0.85 when not hovered)
      gfx.blit(slot, 1, 0, 0, 0, iw, ih, dx, dy, sz, sz)
      return
    end
  end
  -- custom.48: tree triangles, like a file browser: pointing down = uncollapse,
  -- pointing right = collapse. Centred, shrinks if the button gets too narrow.
  local sz = floor(math.min(b.h * 0.42, b.w - 6))
  if sz < 4 then return end
  local cx = floor(b.x + b.w * 0.5)
  local cy = floor(b.y + b.h * 0.5)
  gfx.set(b.lbl_r, b.lbl_g, b.lbl_b, 0.95)
  local half = floor(sz * 0.5)
  if b.fold_state == 4 then
    -- custom.123: gear (used only if tt_settings.png is missing)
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
    -- custom.81: icon C, bigger (it was too small to see): two arrows meeting in the middle
    local sz3 = floor(math.min(b.h * 0.62, b.w - 6)) -- custom.83: a bit smaller (was 0.8)
    if sz3 < 6 then return end
    local h2 = floor(sz3 / 2)            -- height of one arrow
    local hw = max(3, floor(sz3 * 0.38)) -- half width of an arrow head
    local stem = max(1, floor(h2 * 0.4))
    local head = h2 - stem
    local th = max(2, floor(sz3 * 0.16 + 0.5))
    local sx = cx - floor(th / 2)
    -- top arrow, pointing down
    gfx.rect(sx, cy - h2, th, stem, 1)
    gfx.triangle(cx - hw, cy - head - 1, cx + hw, cy - head - 1, cx, cy - 1)
    -- bottom arrow, pointing up
    gfx.rect(sx, cy + h2 - stem + 1, th, stem, 1)
    gfx.triangle(cx - hw, cy + head + 1, cx + hw, cy + head + 1, cx, cy + 1)
  elseif b.fold_state == 0 then
    gfx.triangle(cx - half - 1, cy - floor(half * 0.6), cx + half + 1, cy - floor(half * 0.6), cx, cy + floor(half * 0.8))
  else
    gfx.triangle(cx - floor(half * 0.6), cy - half - 1, cx - floor(half * 0.6), cy + half + 1, cx + floor(half * 0.8), cy)
  end
end

------------------------------------------------------------
-- custom.40: fold / unfold folders. Selected folder tracks if there are any,
-- otherwise every folder track visible in the TCP. One undo point.
function folders_set_compact(state) -- 0 = expanded, 2 = fully collapsed
  -- custom.55: works with a tag on (e.g. BRASS only).
  --   1. selected folder tracks that are VISIBLE (a selected folder hidden by the tag is ignored);
  --   2. otherwise the visible folder tracks;
  -- custom.56: only what is visible; folders hidden by the tag are never touched.
  local list, seen = {}, {}
  local function add(tr)
    if tr and not seen[tr] then seen[tr] = true; list[#list + 1] = tr end
  end
  local function is_folder(tr) return reaper.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH") == 1 end
  -- custom.58: all visible folder tracks; the track selection is no longer used.
  for i = 0, reaper.CountTracks(0) - 1 do
    local tr = reaper.GetTrack(0, i)
    if is_folder(tr) and reaper.IsTrackVisible(tr, false) then add(tr) end
  end
  -- custom.87: uncollapse only: also the folders that contain visible tracks, even when the tag
  -- hides them (a track inside a folder set to "small" or collapsed can then be seen again).
  -- Never for collapse: that would hide the visible tracks themselves.
  if state == 0 then
    for i = 0, reaper.CountTracks(0) - 1 do
      local tr = reaper.GetTrack(0, i)
      if reaper.GetMediaTrackInfo_Value(tr, "B_SHOWINTCP") == 1 then
        local par = reaper.GetParentTrack(tr)
        while par do add(par); par = reaper.GetParentTrack(par) end
      end
    end
  end
  -- custom.57: nested folders too. For each folder found, every folder inside it is included,
  -- even if it is hidden because its parent is collapsed; folders hidden by a tag
  -- (B_SHOWINTCP = 0) stay untouched.
  local roots = {}
  for i = 1, #list do roots[i] = list[i] end
  for _, root in ipairs(roots) do
    local idx = reaper.GetMediaTrackInfo_Value(root, "IP_TRACKNUMBER") -- 1-based = index of the next track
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
  local anchor, anchor_y = tcp_top_anchor() -- custom.61: the view keeps its place
  reaper.PreventUIRefresh(1)
  for _, tr in ipairs(list) do reaper.SetMediaTrackInfo_Value(tr, "I_FOLDERCOMPACT", state) end
  reaper.PreventUIRefresh(-1)
  reaper.TrackList_AdjustWindows(false)
  tcp_restore_anchor(anchor, anchor_y)
  reaper.UpdateArrange()
  reaper.Undo_EndBlock(state == 0 and "Lolol Track Tags: uncollapse folders" or "Lolol Track Tags: collapse folders", -1)
end

-- custom.42: MASTER button: shows / hides the master track (TCP and mixer).
-- Lit (toggle colour) while the master track is visible in the TCP.
function create_master_button()
  local d = default_values.buttons
  local b = Button:new(0, 0, d.w, d.h, 0.5, 0.5, 0.5, 1, "MASTER", "Verdana", 14, 1, 1, 1, 1, 0, false)
  b.type = "master action"
  b.tracks, b.track_guids = {}, {}
  b.tooltip_text = ""
  b.tip = "Show / hide the master track (TCP and mixer)"
  b.id = reaper.genGuid()
  b.onLmbRelease = function()
    local vis = reaper.GetMasterTrackVisibility() -- &1: visible in TCP, &2: HIDDEN in the mixer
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

-- custom.91: the lit tags (toggle on), in display order
function lit_tags()
  local list = {}
  for _, b in ipairs(GUI.visual_order or {}) do
    if b.toggle_state and b.type ~= "separator" and not b.removed then list[#list + 1] = b end
  end
  return list
end

-- custom.91: remove all the lit tags, after a confirmation that says how many and which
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
  tt_undo_push(("remove %d tags"):format(#lit)) -- custom.93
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

-- custom.76: ALL button: shows every track for a moment; the tags stay as they were (greyed)
-- and come back with a second click, or as soon as a tag is used.
function create_all_button()
  local d = default_values.buttons
  local b = Button:new(0, 0, d.w, d.h, 0.5, 0.5, 0.5, 1, "ALL", "Verdana", 14, 1, 1, 1, 1, 0, false)
  b.type = "all action"
  b.tracks, b.track_guids = {}, {}
  b.tooltip_text = ""
  b.tip = "Show every track (the tags are kept and come back with a second click)"
  b.id = reaper.genGuid()
  b.onLmbRelease = function()
    main_menu.all_paused = not main_menu.all_paused
    update_visibility()
    store_state()
  end
  GUI.elements.all_button = b
end

ALL_DIM = 0.35 -- custom.90: how much the tags are greyed while ALL is on (0 = not at all, 1 = hidden)

-- custom.76: any tag action ends the ALL pause
function end_all_pause()
  if main_menu.all_paused then main_menu.all_paused = false end
end

function create_folder_action_buttons()
  GUI.elements.folder_action_buttons = {}
  local d = default_values.buttons
  for _, def in ipairs({ { "Uncollapse", 0, "Uncollapse the visible folders (nested ones too)\nand the folders that contain the visible tracks" },
                         { "Collapse", 2, "Collapse the visible folders (nested ones too)" },
                         { "Minimize", 3, "Set every track to its minimum height" },
                         { "Settings", 4, "Open / close the tags window (last tab used)" } }) do -- custom.80, custom.123

    local b = Button:new(0, 0, d.w, d.h, 0.5, 0.5, 0.5, 1, def[1], "Verdana", 14, 1, 1, 1, 1, 0, false)
    b.type = "folder action"
    b.tracks, b.track_guids = {}, {}
    b.tooltip_text = ""
    b:set_to_default_color()
    local state = def[2]
    b.fold_state = state  -- custom.41: which icon
    b.tip = def[3]        -- custom.41: tooltip (no text on the button)
    if state == 4 then
      b.onLmbRelease = function() rule_editor_toggle_last_tab() end -- custom.123
    elseif state == 3 then
      b.onLmbRelease = function() tracks_minimize_heights() end -- custom.80
    else
      b.onLmbRelease = function() folders_set_compact(state) end
    end
    b.id = reaper.genGuid()
    GUI.elements.folder_action_buttons[#GUI.elements.folder_action_buttons + 1] = b
  end
end

-- custom.80: every track to its minimum height (always reduces; enlarge again with REAPER).
-- The track at the top of the view stays in place.
function tracks_minimize_heights()
  local anchor, anchor_y = tcp_top_anchor()
  reaper.Undo_BeginBlock()
  reaper.PreventUIRefresh(1)
  for i = 0, reaper.CountTracks(0) - 1 do
    local tr = reaper.GetTrack(0, i)
    if reaper.GetMediaTrackInfo_Value(tr, "B_HEIGHTLOCK") ~= 1 then -- a locked height is left alone
      reaper.SetMediaTrackInfo_Value(tr, "I_HEIGHTOVERRIDE", 1) -- REAPER raises it to the theme's minimum
    end
  end
  reaper.PreventUIRefresh(-1)
  reaper.TrackList_AdjustWindows(false)
  tcp_restore_anchor(anchor, anchor_y)
  reaper.UpdateArrange()
  reaper.Undo_EndBlock("Lolol Track Tags: minimize track heights", -1)
end

------------------------------------------------------------
-- custom.150: no two tags with the same name (any kind, case and outer spaces ignored)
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

-- a free name for tags made automatically: "BRASS", "BRASS 2", "BRASS 3"...
function tt_unique_name(name, except)
  if not tt_name_taken(name, except) then return name end
  local i = 2
  while tt_name_taken(name .. " " .. i, except) do i = i + 1 end
  return name .. " " .. i
end

-- asks for a tag name until it is free (or cancelled): returns the name or nil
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

-- custom.150: before a selection tag is made, say which of its tracks are already in other tags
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
  if not tt_confirm_tracks_already_tagged(sel) then return end -- custom.150

  local def_name = "Tag"
  local tr = reaper.GetSelectedTrack(0, 0)
  if tr then
    local retval, tr_name = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
    if retval and tr_name ~= "" then
      def_name = tr_name
    end
  end
  def_name = tt_unique_name(def_name) -- custom.150: suggest a free name

  local name = tt_ask_tag_name("New tag from selection", "Tag name:", def_name) -- custom.150
  if not name then
    return
  end
  tt_undo_push("create tag") -- custom.93
  local btns = GUI.elements.buttons
  local btn = Buttons:create_new("selection")
  btn.lbl = name
  for i=1, sel_tr_count do
    local tr = reaper.GetSelectedTrack(0, i-1)
    local retval, tr_name = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
    btn.tracks[#btn.tracks+1] = tr
    btn.track_guids[#btn.track_guids+1] = reaper.GetTrackGUID(tr) -- from version 0.2.6 ->
    btn.tooltip_text = btn.tooltip_text .. tr_name .. "\n"
  end
  update_all_buttons_w()
  sort_buttons()
  update_button_positions()
  update_buttons_color()
  store_btns()
end

------------------------------------------------------------
function update_child_tracks(parent_tr, tag_button, tag_button_index)
  if not reaper.ValidatePtr(parent_tr, "MediaTrack*") then
    return
  end
  local parent_tr_index = reaper.CSurf_TrackToID(parent_tr, false) - 1
  local depth = 1
  local tr_count = reaper.CountTracks(0)
  for i=2, #tag_button.tracks do -- remove all child tracks
    tag_button.tracks[i] = nil
    tag_button.track_guids[i] = nil -- from version 0.2.6 ->
  end
  -- custom.106: "Show only parent track" removed: a folder tag always holds its child tracks

  -- "Tag" child tracks
  for j=parent_tr_index+1, tr_count-1 do
    local child_tr = reaper.GetTrack(0, j)
    local retval, tr_name = reaper.GetSetMediaTrackInfo_String(child_tr, "P_NAME", "", false)
    if retval then
      tag_button.tooltip_text = tag_button.tooltip_text .. tr_name .. "\n"
      if tr_name == "" then
        tr_name = "Track " .. tostring(floor(reaper.GetMediaTrackInfo_Value(child_tr, "IP_TRACKNUMBER")))
      end
    end
    depth = depth + reaper.GetMediaTrackInfo_Value(child_tr, "I_FOLDERDEPTH")
    tag_button.tracks[#tag_button.tracks + 1] = child_tr
    tag_button.track_guids[#tag_button.track_guids+1] = reaper.GetTrackGUID(child_tr)
    if depth <= 0 then
      break
    end
  end
  store_btns()
end

------------------------------------------------------------
function update_folder_type_tag_buttons()
  local btns = GUI.elements.buttons.folder_type
  local len_btns = #btns
  for i = 1, len_btns do
    local btn = btns[i]
    btn:validate_track_guids()
    if #btn.tracks > 0 then
      local tr = btn.tracks[1] -- parent track is the first track in "tracks" -table
      if reaper.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH") == 1 then -- still a folder parent?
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
-- custom.84: number of folder tracks that have no folder tag yet
function count_missing_folder_tags()
  local tagged = {}
  for _, b in ipairs(GUI.elements.buttons.folder_type or {}) do
    if b.type == "folder parent" and b.tracks[1] then tagged[b.tracks[1]] = true end
  end
  local n = 0
  for i = 0, reaper.CountTracks(0) - 1 do
    local tr = reaper.GetTrack(0, i)
    if reaper.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH") == 1 and not tagged[tr] then n = n + 1 end
  end
  return n
end

function create_buttons_from_folder_parents()
  local btns = GUI.elements.buttons.folder_type
  local tr_count = reaper.CountTracks(0)
  for i=1, tr_count do
    local tr = reaper.GetTrack(0, i-1)
    local depth_change = reaper.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH")
    if depth_change == 1 then -- folder parent found
      local btn
      local btn_index
      local is_parent_tagged = false
      for i=1, #btns do
        btn = btns[i]
        -- Folder parent track is always the first track
        if btn.tracks[1] == tr and btn.type == "folder parent" then
          is_parent_tagged = true -- Tag-button is already created
          btn_index = i
          break
        end
      end

      -- Not tagged yet? (button doesn't exist)
      if not is_parent_tagged then
        btn = Buttons:create_new("folder parent")
        btn.tracks[#btn.tracks+1] = tr -- Tag parent track
        btn.track_guids[#btn.track_guids+1] = reaper.GetTrackGUID(tr)
        btn_index = #btn.tracks
        local retval, tr_name = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
        if retval then
          btn.tooltip_text = btn.tooltip_text .. tr_name .. "\n"
          if tr_name == "" then
            tr_name = "Track " .. tostring(floor(reaper.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER")))
          end
          btn.lbl = tt_unique_name(tr_name, btn) -- custom.150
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
end

------------------------------------------------------------

------------------------------------------------------------
function Pane:draw(index)
  local x,y,w,h  = self.x, self.y, self.w, self.h
  if self:mouseIN() then
    if self.onMouseOver then
    end
  end

  local r,g,b,a  = self.r,self.g,self.b,self.a
  gfx.set(r,g,b,a)
  local text = self.lbl
  local t_w, t_h = gfx.measurestr(text)

    gfx.line(0,y,gfx.w, y)
    local bg_col_int = 3355443
    local r = bg_col_int & 255
    local g = (bg_col_int >> 8) & 255
    local b = (bg_col_int >> 16) & 255
    r = r/255
    g = g/255
    b = b/255
    gfx.set(r,1,b,1)
    gfx.set(1,1,1,0.5)
    gfx.x, gfx.y = x, y
    gfx.drawstr(text, 1, w,gfx.h)

end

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
    -- custom.48: click on x clears the search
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
  else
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
  -- custom.48: dark rounded field, "search..." placeholder, x on the right to clear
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
    -- x button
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
  -- custom.48: zone of the x button (right end of the field)
  return self.text and self.text ~= "" and gfx.mouse_x >= self.x + self.w - 20 and gfx.mouse_x <= self.x + self.w
    and gfx.mouse_y >= self.y and gfx.mouse_y <= self.y + self.h
end

------------------------------------------------------------
function Edit_box:onchar(c)

  if c == 13 then -- return
    self.toggle_state = false
    self.is_focused = false
    GUI.edit_box_has_focus = false
    update_visibility()
    return
  elseif c == 27 then -- custom.44: Escape clears the search box
    self.text = ""
    self.caret = 0
  elseif c == 37 then -- % char
    return
  elseif c == 0x6C656674 then -- left arrow
    if self.caret > 0 then self.caret=self.caret-1 end
  elseif c == 0x72676874 then -- right arrow
    if self.caret < string.len(self.text) then self.caret=self.caret+1 end
  elseif c == 8 then -- backspace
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
        if track_has_instrument(track) then -- custom.125: containers and offline plugins too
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
                fx_name = fx_name:gsub("(.-):", ""):gsub("%b()", "") -- remove "vst:" and manufacturer
                if fx_name:lower():find(search_string:lower(), 1, true) then
                  show_track = true
                  break
                end
              end
            end
          else
            show_track = true -- show all tracks that have FXs
          end
        end
      end

      search_string = search_string:gsub("^%s*", "")
      if not search_fxs then
        if apply_pre_filter then
          -- For #r/#s/#i, only test the track name if the track already passed
          -- the corresponding pre-filter. This prevents a name match from
          -- re-enabling a track that has no receives/sends/instrument.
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
        -- Tracks:show_or_hide(track, show_in_TCP, show_in_MCP)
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
-- Edit box related functions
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

  e.tooltip_text = ""
  e.lbl_w, e.lbl_h = gfx.measurestr(e.lbl)

  e.onLmbRelease =  function()
                      if not e.is_focused then
                        e.is_focused = true
                      end
                    end

  e.onRmbRelease =  function(buttonindex)
                      show_main_menu() -- custom.131: right-click on the search box = main menu
                    end

  e.onMouseOver = function()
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
function on_track_list_change(last_action_undo_str)
  update_folder_type_tag_buttons()
  update_custom_type_tag_buttons()
  -- custom.13: no automatic folder-tag recreation here.
  -- User intent wins; missing folder tags are created only via the explicit menu action.
  local removed_btns_count = remove_obsolete_buttons()
  if removed_btns_count > 0 then
    update_button_positions()
    update_visibility()
  end
end

---[[ needs JS reascript API
------------------------------------------------------------
function set_window_style(style, attach_resize_grip)

  if gfx.dock(-1)&1 == 0 then
    script.win_id = reaper.JS_Window_FindTop(script.title, 1)
    -- custom.14: on Linux (SWELL), an empty style or plain WS_BORDER removes the
    -- resizable frame, so keep WS_THICKFRAME (and a real caption in title-bar mode).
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
-- custom.126: display settings and dock are the user's, valid for every project (REAPER ExtState).
-- The tags and rules stay in each project. Stored hex-encoded: the ini file cannot hold line breaks.
local TT_GLOBAL_SECTION, TT_GLOBAL_KEY = "lolo_TrackTags", "script state"
-- custom.141: new section in the project (the old "spk77 Track Tags" data is no longer read)
TT_PROJ_SECTION = "lolo Track Tags"

-- custom.141: the same data always gives the same text (keys sorted), so "has it changed?" can be
-- answered reliably (pickle follows the table's internal order, which can differ for equal data)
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

-- true when the pickled text `old` holds the same data as `new_data`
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
  -- custom.140: the console is no longer cleared here (it also wiped other scripts' messages and,
  -- after a project was closed, left an empty console window open)
  GUI.elements.buttons = {folder_type = {}, selection_type = {}}
  initial_track_visibility_states = Tracks:get_visibility_states()
  local dock, x, y, w, h = 0, 0, 0, 0, 0

  local ok, state = reaper.GetProjExtState(0, TT_PROJ_SECTION, "script state")
  -- custom.126: the global settings win; the project's own copy is only used if there are none yet
  -- (first run of this version: the settings of the project opened then become the global ones).
  -- ALL (paused or not) stays a per-project state.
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
      main_menu.button_ordering = state.main_menu.button_ordering or 1 -- 1=by track index, 2=alphabetically
      main_menu.show_closest_parent = state.main_menu.show_closest_parent or false
      -- custom.13: legacy Auto-create state is intentionally ignored.
      main_menu.auto_create_folder_tags = false
      main_menu.show_titlebar = state.main_menu.show_titlebar or false
      main_menu.show_all_button = state.main_menu.show_all_button ~= false -- custom.76 (default on)
      main_menu.all_paused = proj_paused or false -- custom.76; custom.126: from the project
      main_menu.show_search_box = state.main_menu.show_search_box or false
      main_menu.show_folder_buttons = state.main_menu.show_folder_buttons or false -- custom.40
      main_menu.show_master_button = state.main_menu.show_master_button or false -- custom.42
      main_menu.show_track_count = state.main_menu.show_track_count or false -- custom.52
      main_menu.show_type_icons = state.main_menu.show_type_icons ~= false -- custom.133 (default on)
      main_menu.show_plus_button = state.main_menu.show_plus_button ~= false -- custom.137 (default on)
      main_menu.bar_bg_custom = state.main_menu.bar_bg_custom == true -- custom.150
      main_menu.bar_bg_color = tonumber(state.main_menu.bar_bg_color) or 0x202020
      main_menu.keep_pinned_visible = state.main_menu.keep_pinned_visible ~= false -- custom.71 (default on)
    end

    if state.properties ~= nil then
      local sp = state.properties
      local d = default_values.buttons
      for d_key, d_val in pairs(d) do
        properties.buttons[d_key] = state.properties.buttons[d_key] or d_val
      end
    else
      properties.buttons = shallow_copy(default_values.buttons)
    end
  else
    properties.buttons = shallow_copy(default_values.buttons)
    main_menu.show_titlebar = true -- custom.36: first run -> a real window, easy to see and move
    local left, top, right, bottom = reaper.my_getViewport(0, 0, 0, 0, 0, 0, 0, 0, 0)
    w = 0.1*(right-left)
    h = w -- 0.1*(bottom-top)
    x = 0.5*(right-left) - 0.5*w
    y = 0.5*(bottom-top) - 0.5*h
  end

  -- custom.144: the background follows the REAPER theme (main window background)
  tt_apply_bar_bg() -- custom.150: or the user's own colour

  gfx.init(script.title, w, h, dock, x, y) -- Start undocked to get window/client size
  script.win_id = reaper.JS_Window_FindTop(script.title, 1)
  GUI.dock = dock
  GUI.x = x
  GUI.y = y
  GUI.w = w
  GUI.h = h
  GUI.bg_col_r, GUI.bg_col_g, GUI.bg_col_b = color_int_to_rgb(GUI.bg_col_int)
  gfx.setfont(1, tt_font(properties.buttons.font), properties.buttons.font_size)
  update_small_font() -- custom.48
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
  create_folder_action_buttons() -- custom.40
  create_master_button() -- custom.42
  create_all_button() -- custom.76

  -- Restore buttons
  local button_count = restore_button_states()
  if main_menu.show_titlebar then
    set_window_style("", true)
  else
    set_window_style("WS_BORDER", true)
    _, GUI.win_x, GUI.win_y, GUI.win_w, GUI.win_h = gfx.dock(-1,0,0,0,0)
  end
  update_button_positions() -- custom.140: also without any tag (the top row stayed piled up)
end

------------------------------------------------------------
function on_lmb_down()
  local act_elem = GUI.active_element
  if mouse.last_cap&1 == 0 then
    local curr_time = os.clock()
    mouse.lmb_down_time = curr_time
    mouse.ox, mouse.oy = mouse.x, mouse.y -- click position on script window
    mouse.ox_screen, mouse.oy_screen = mouse.x_screen, mouse.y_screen -- click position on screen
    _, GUI.win_x, GUI.win_y, GUI.win_w, GUI.win_h = gfx.dock(-1,0,0,0,0)
    if curr_time - mouse.lmb_up_time < 0.25 then
      on_lmb_double_click()
    end
  -- custom.44: only the empty background moves / undocks the window, never the search box
  elseif act_elem and act_elem.type == "main frame" and mouse.moved and (mouse.x_screen ~= mouse.ox_screen or mouse.y_screen ~= mouse.oy_screen) then
    if not GUI.drag and(abs(mouse.x_screen - mouse.ox_screen) > GUI.drag_start_offset or
                        abs(mouse.y_screen - mouse.oy_screen) > GUI.drag_start_offset) then
      GUI.drag = true
      -- update mouse click positions (to prevent the window from jumping by "GUI.drag_start_offset" pixels)
      mouse.ox_screen = mouse.x_screen
      mouse.oy_screen = mouse.y_screen
    end
    if GUI.drag then
      if gfx.dock(-1)&1 == 1 then
      gfx.dock(0) -- ...undock it
        -- move the undocked window to mouse position (centered to mouse cursor)
        GUI.win_x, GUI.win_y = floor(mouse.x_screen-0.5*GUI.win_w + 0.5), floor(mouse.y_screen-0.5*GUI.win_h + 0.5)
        if not main_menu.show_titlebar then
          set_window_style("WS_BORDER", true)
        else
-- Fix this: docked default style -window doesn't move without this...
          set_window_style("", true)
        end
      elseif gfx.dock(-1)&1 == 0 then
        -- calculate new window position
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

    -- custom.2-exp: determine which physical monitor contains the script window.
    -- Quick-dock actions manipulate REAPER's main docker, so they are only allowed
    -- when the floating script is on the same monitor as REAPER's main window.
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
        reaper.Main_OnCommand(41599, 0) -- Docker: Show in left of main window
      elseif wy1 <= top + edge then
        gfx.dock(2*256+1)
        reaper.Main_OnCommand(41600, 0) -- Docker: Show in top of main window
      elseif wx2 >= right - edge and wx1 <= right and wy1 > top + edge then
        gfx.dock(3*256+1)
        reaper.Main_OnCommand(41601, 0) -- Docker: Show in right of main window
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
    -- custom.152: no element under the press (outside every element) = nil; don't index it
    local ae = GUI.active_element
    if not search_box.is_focused and not GUI.edit_box_has_focus and not (ae and ae.type == "edit box") then
      setCursorContext()
    end
  end
end

------------------------------------------------------------
function on_lmb_double_click()
  -- Toggle "Show all tracks" when left clicking on empty area
  if GUI.active_element and GUI.active_element.type == "main frame" then -- custom.152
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
  if GUI.active_element and GUI.active_element.type == "main frame" then -- custom.152
    show_main_menu(x, y)
   -- GUI.active_element = nil
  end
  -- custom.29: don't take the focus away from the rule editor that was just opened
  if GUI.focus_arrange_view and not RuleEditor.just_opened then
    local ae = GUI.active_element -- custom.152
    if not search_box.is_focused and not GUI.edit_box_has_focus and not (ae and ae.type == "edit box") then
      if script.is_linux then
        -- custom.17 (Linux): giving focus to the arrange view BEFORE the tag's
        -- context menu opens makes that menu close immediately. Defer it until
        -- the menu has been handled (see end of mouse handling in mainloop).
        GUI.pending_focus_arrange = true
      else
        setCursorContext()
      end
    end
  end
end

------------------------------------------------------------
-- custom.138: one place to change the font size (Ctrl+wheel and the Settings slider)
function tt_set_font_size(n)
  local p = properties.buttons
  p.font_size = math.max(13, math.min(40, floor(n + 0.5))) -- custom.139: min 13
  gfx.setfont(1, tt_font(p.font), p.font_size)
  update_small_font()
  update_all_buttons_w()
  local sb = GUI.elements.edit_boxes[1]
  if sb then sb.fnt_sz = p.font_size; sb:set_h_by_font_size() end
  update_button_positions()
  store_state()
end

function on_mouse_wheel_up()
  local p = properties.buttons
  p.font_size = p.font_size + 1
  if p.font_size > 40 then
    p.font_size = 40
  end
  gfx.setfont(1, tt_font(p.font), p.font_size)
  update_small_font() -- custom.48
  update_all_buttons_w()
  search_box.fnt_sz = p.font_size
  search_box:set_h_by_font_size()
  update_button_positions()
  store_state()
end

------------------------------------------------------------
function on_mouse_wheel_down()
  local p = properties.buttons
  p.font_size = p.font_size - 1
  if p.font_size < 13 then -- custom.139: min 13
    p.font_size = 13
  end
  gfx.setfont(1, tt_font(p.font), p.font_size)
  update_small_font() -- custom.48
  update_all_buttons_w()
  search_box.fnt_sz = p.font_size
  search_box:set_h_by_font_size()
  update_button_positions()
  store_state()
end

------------------------------------------------------------
function get_mod_keys()
  mouse.ctrl = mouse.cap&4==4
  mouse.shift = mouse.cap&8==8
  mouse.alt = mouse.cap&16==16
end

------------------------------------------------------------
function get_mouse_btn_states()
  get_mod_keys()
  --     left btn down   right btn down  middle btn down
  return mouse.cap&1==1, mouse.cap&2==2, mouse.cap&64==64
end

------------------------------------------------------------
function get_mouse_cursor_context()
  if GUI.active_element then
  end
  local mb = GUI.elements.master_button -- custom.42
  if mb and main_menu.show_master_button and mb:mouseIN() then
    return mb, 1
  end
  local allb = GUI.elements.all_button -- custom.76
  if allb and main_menu.show_all_button and allb:mouseIN() then return allb, 1 end
  if main_menu.show_folder_buttons then -- custom.40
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
  do -- custom.102: was "if not hide_and_disable_all_buttons"

    local ft = GUI.elements.buttons.folder_type
    local st = GUI.elements.buttons.selection_type
    local btn_add_new = GUI.elements.extra_buttons[1]

    for i=1, #ft do
      local btn = ft[i]
      if btn:mouseIN() then
        return btn, i
      end
    end

    for i=1, #st do
      local btn = st[i]
      if not btn.hidden and btn:mouseIN() then -- custom.25: hidden separators can't be clicked
        return btn, i
      end
    end
    if main_menu.show_plus_button ~= false and btn_add_new:mouseIN() and reaper.GetSelectedTrack(0, 0) then -- custom.45 / custom.137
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
  -- custom.142: the mouse BUTTONS come from the window itself (always right for its own clicks);
  -- the keys (Ctrl 4, Shift 8, Alt 16, Win 32) count if the system OR the window sees them.
  -- Before, any difference between the system state and the window state wiped the whole frame as
  -- "a click outside": the system often sees the button released a frame earlier, so the release
  -- was lost and the click did nothing (often with Ctrl / Shift). A click outside the window now
  -- only takes the focus away from the search box. (Also replaces the Linux fix of custom.15.)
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
  -- custom.143: a NEW press = no mouse button down at the previous frame. The keys must not count:
  -- since custom.137 / 142, Shift or Ctrl held before the click made last_cap non-zero, so the
  -- tag under the mouse was never picked and Shift+click, Ctrl+Shift+click, Exclude did nothing.
  -- custom.152: done here, before on_lmb_down, so a double click checks the element under THIS
  -- press (it used the element of the previous press, nil if that press hit no element).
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
      -- custom.114: Ctrl+wheel = font size (was the plain wheel)
      if mouse.wheel > 0 then on_mouse_wheel_up() else on_mouse_wheel_down() end
    else
      -- custom.114: wheel = scroll the tag list
      local step = (gfx.texth + properties.buttons.pad_y) * 3
      tag_scroll_by(mouse.wheel > 0 and -step or step)
    end
  end
end

------------------------------------------------------------
-- custom.14: resize grip for the floating window on Linux.
local function resize_grip_enabled()
  return script.is_linux and gfx.dock(-1)&1 == 0 and reaper.JS_Window_Resize ~= nil
end

local function mouse_in_resize_grip()
  local s = resize_grip.size
  return gfx.mouse_x >= gfx.w - s and gfx.mouse_x <= gfx.w
     and gfx.mouse_y >= gfx.h - s and gfx.mouse_y <= gfx.h
end

-- Returns true while the grip owns the mouse (other mouse handling is skipped).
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
      -- custom.152: the system sees the release a frame or more before the window does
      -- (custom.142). Without this, the window still reported the button down on the next
      -- frame, which looked like a NEW press, often with the mouse outside every element
      -- (active element = nil), and its release crashed in on_lmb_up.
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
-- custom.29: RULE TAGS (contains / glob / regex)
--
-- A rule tag holds a rule instead of a fixed track list:
--   pattern, match mode (contains / glob / regex), Aa (ignore case),
--   filter (folder, inside a folder, instrument, MIDI input, receives, no name),
--   and an option to include the children of matched folder tracks.
-- Its tracks are recomputed whenever the project changes.
--
-- The matching engine (lib/regex.lua + lib/matcher.lua, unmodified) comes from
-- AutoColor by Michal Bartak (MaXyM): https://michal-bartak.github.io/Reaper-AutoColor/
--
--   MIT License
--
--   Copyright (c) 2026 Michal Bartak
--
--   Permission is hereby granted, free of charge, to any person obtaining a copy
--   of this software and associated documentation files (the "Software"), to deal
--   in the Software without restriction, including without limitation the rights
--   to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
--   copies of the Software, and to permit persons to whom the Software is
--   furnished to do so, subject to the following conditions:
--
--   The above copyright notice and this permission notice shall be included in all
--   copies or substantial portions of the Software.
--
--   THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
--   IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
--   FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
--   AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
--   LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
--   OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
--   SOFTWARE.
------------------------------------------------------------

local Matcher = require "matcher" -- lib/matcher.lua (uses lib/regex.lua)

RuleTags = {}
RuleTags.MODE_KEYS     = { "substring", "glob", "regex" }   -- matcher.lua names
RuleTags.MODE_LABELS   = { "contains", "glob", "regex" }    -- shown to the user
RuleTags.FILTERS       = { "", "folder", "children", "instrument", "midi_in", "midi_items", "audio_items",
                           "bus", "unnamed" } -- custom.36: midi_items, audio_items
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

-- Plain copy with only known fields and values (used for saved data too).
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
  out.parent = r.parent and true or false -- custom.30: Fl column
  out.invert = r.invert and true or false -- custom.35: Not column
  if math.type(r.color) == "integer" or type(r.color) == "number" then -- custom.35: Colour column (0xRRGGBB)
    out.color = math.floor(r.color) & 0xFFFFFF
  end
  return out
end

-- Returns a matcher, or true (empty pattern = every name), or nil, err, pos.
function RuleTags.compile(r)
  if r.pattern == "" then return true end
  return Matcher.compile(r.mode, r.pattern, r.ci)
end

-- custom.125: does the track hold an instrument plugin? Any instrument counts, even bypassed,
-- offline, or inside a container (nested containers too).
-- custom.47 / custom.109: fx_type, then the original name, then the shown name ("VSTi: ...").
-- If REAPER says nothing about a plugin (offline), the track chunk is read as a last resort.
-- custom.126: also for any offline plugin or container, and for a container that looks empty.
local function fx_is_instrument(tr, fx)
  local ok, typ = reaper.TrackFX_GetNamedConfigParm(tr, fx, "fx_type") -- VSTi, VST3i, CLAPi, AUi, LV2i, DXi...
  if ok and typ:match("i$") then return true end
  local ok2, orig = reaper.TrackFX_GetNamedConfigParm(tr, fx, "original_name")
  if ok2 and orig:match("^%w+i:") then return true end
  local _, name = reaper.TrackFX_GetFXName(tr, fx, "")
  if name:match("^%w+i:") then return true end
  return false, not (ok and typ ~= "") -- second value: nothing known about this plugin
end

function track_has_instrument(tr)
  if reaper.TrackFX_GetInstrument(tr) > -1 then return true end
  local unknown = false
  local function scan(fx, depth)
    local yes, unk = fx_is_instrument(tr, fx)
    if yes then return true end
    -- custom.126: an offline plugin or container says little or nothing about itself
    -- (an offline container even reports no plugin inside): read the chunk then
    if reaper.TrackFX_GetOffline(tr, fx) then unknown = true end
    local okt, typ = reaper.TrackFX_GetNamedConfigParm(tr, fx, "fx_type")
    local okc, cnt = reaper.TrackFX_GetNamedConfigParm(tr, fx, "container_count")
    cnt = okc and tonumber(cnt) or 0
    if okt and typ == "Container" and cnt == 0 then unknown = true end -- container that looks empty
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
    -- last resort: the chunk always keeps the plugin type, e.g. <VST "VSTi: Vital (Vital Audio)"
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
  if f == "instrument" then return track_has_instrument(tr) end -- custom.125
  if f == "midi_in" then
    local rec = reaper.GetMediaTrackInfo_Value(tr, "I_RECINPUT")
    return rec >= 0 and (math.floor(rec) & 4096) ~= 0
  end
  if f == "bus" then return reaper.GetTrackNumSends(tr, -1) > 0 end
  if f == "midi_items" or f == "audio_items" then
    -- custom.36: what the track really contains (active take of its items);
    -- stops at the first item of the wanted kind
    local want_midi = f == "midi_items"
    for j = 0, reaper.CountTrackMediaItems(tr) - 1 do
      local take = reaper.GetActiveTake(reaper.GetTrackMediaItem(tr, j))
      if take then
        if reaper.TakeIsMIDI(take) then
          if want_midi then
            -- custom.37: an empty MIDI item (no note, CC or sysex) does not count
            local _, notes, ccs, sysex = reaper.MIDI_CountEvts(take)
            if (notes or 0) + (ccs or 0) + (sysex or 0) > 0 then return true end
          end
        elseif not want_midi then
          -- custom.37: a take without real audio (empty source, zero length) does not count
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

-- Tracks of the current project that the rule matches, in track order.
-- Returns tracks, guids, timed_out (a pattern was too slow on some name), err, errpos
function RuleTags.match(r)
  local tracks, guids = {}, {}
  local m, err, errpos = RuleTags.compile(r)
  if not m then return tracks, guids, false, err, errpos end
  local timed_out = false
  local depth = 0                 -- folder depth of the current track
  local children_of = nil         -- depth of a folder whose children follow it (included, or excluded with Not)
  for i = 0, reaper.CountTracks(0) - 1 do
    local tr = reaper.GetTrack(0, i)
    if children_of and depth <= children_of then children_of = nil end
    local hit
    if children_of ~= nil then
      hit = not r.invert -- inside a matched folder: included, or excluded with Not
    else
      local _, name = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
      local ok, why = true, nil
      if m ~= true then ok, why = m:test(name) end
      if why == "budget" then timed_out = true; ok = true end -- too slow: never kept (with or without Not)
      if r.invert then
        -- custom.35 Not: keep the tracks whose name does NOT match
        if ok and r.children and reaper.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH") == 1 then
          children_of = depth -- excluded folder: its tracks are excluded too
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

-- Recompute the tracks of one rule tag. Returns true if they changed.
function RuleTags.refresh(btn)
  local tracks, guids = RuleTags.match(btn.rule)
  local old = table.concat(btn.track_guids or {}, ",")
  btn.tracks, btn.track_guids = tracks, guids
  return table.concat(guids, ",") ~= old
end

------------------------------------------------------------
-- custom.36: the rules are kept IN EACH PROJECT (project ext state "rules"),
-- like Stem Manager. Save... writes them to a *.ttrules file (the "presets"
-- folder next to this script by default), Load... copies a file into the
-- current project. Nothing links a project to a file afterwards.
------------------------------------------------------------
RuleStore = {}
RuleStore.DEFAULT_SET = "Home"
RuleStore.dir = script.dir .. "/presets"
RuleStore.EXT = ".ttrules"
-- file of custom.32-34 (one-time copy into the projects that used it; never modified)
RuleStore.old_path = reaper.GetResourcePath() .. "/Data/spk77_TrackTags_rules.txt"

local function rs_norm_rules(t) -- also RuleStore.norm_rules
  local out = {}
  for _, e in ipairs(type(t) == "table" and t or {}) do
    if type(e) == "table" and type(e.id) == "string" then
      out[#out + 1] = { id = e.id,
                        lbl = (type(e.lbl) == "string" and e.lbl ~= "") and e.lbl or "Tag",
                        rule = RuleTags.sanitize(e.rule),
                        visible = e.visible ~= false }
    end
  end
  return out
end

RuleStore.norm_rules = function(t) return rs_norm_rules(t) end

local function rs_read(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local s = f:read("a")
  f:close()
  return s
end

-- Writes a file safely (temporary file, then rename). Returns true on success.
local function rs_write(path, text)
  local tmp = path .. ".tmp"
  local f = io.open(tmp, "w")
  if not f then
    reaper.ShowConsoleMsg("Lolol Track Tags: cannot write " .. tmp .. "\n")
    return false
  end
  f:write(text)
  f:close()
  if not os.rename(tmp, path) then -- Windows: rename does not replace
    os.remove(path)
    if not os.rename(tmp, path) then
      reaper.ShowConsoleMsg("Lolol Track Tags: cannot save " .. path .. "\n")
      return false
    end
  end
  return true
end

-- Rules of a *.ttrules file (custom.35 rule-set files and custom.36 files),
-- or nil, error message.
function RuleStore.read_file(path)
  local s = rs_read(path)
  if not s or s == "" then return nil, "file empty or not found" end
  local ok, t = pcall(unpickle, s)
  if not ok or type(t) ~= "table" then return nil, "file unreadable" end
  if type(t.rules) == "table" then return rs_norm_rules(t.rules) end
  return rs_norm_rules(t) -- plain list
end


-- Kept so that older calls keep working: there are no shared sets any more.
function rules_is_locked() return false end

-- Rule tags in row order (rule_pos, then id: a fixed order).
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

-- The rules of the current buttons, in row order, as plain data.
function rules_list_from_buttons()
  local list = {}
  for i, b in ipairs(rule_buttons_in_order()) do
    b.rule_pos = i
    list[#list + 1] = { id = b.id, lbl = b.lbl, rule = RuleTags.sanitize(b.rule),
                        visible = b.visible ~= false }
  end
  return list
end

-- The rules are part of the project: saving them = saving the buttons.
function rules_save_global()
  store_btns()
  return true
end

-- Save pending edits of the rules window now (quitting).
function rules_flush()
  if RuleEditor and RuleEditor.dirty_at then
    RuleEditor.dirty_at = nil
    store_btns()
  end
end

-- Create rule tag buttons from a list of rules.
--   states: { [rule id] = true } for the rule tags switched on in this project.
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
    btn.excluded = btn.visible and states[e.id] == "ex" or false -- custom.45
    btn.required = btn.visible and states[e.id] == "req" or false -- custom.46
    RuleTags.refresh(btn)
    btn.lbl_w, btn.lbl_h = gfx.measurestr(btn.lbl)
    btn:update_w_by_lbl_w()
  end
  return #list
end


-- Replace the rule tags of the project by `list` (Load...).

------------------------------------------------------------
-- custom.38: Load / Save the WHOLE Track Tags configuration (main menu):
-- every tag (folder, selection, rule), separators, manual order, custom colours,
-- layout and button settings. Not saved: which tags are on, window position.
-- In another project, the tracks of folder / selection tags are found by name.
------------------------------------------------------------
local CONFIG_EXT = ".ttconf"
local CONFIG_FILTER = "Track Tags configuration (*.ttconf)\0*.ttconf\0All files (*.*)\0*.*\0\0"
local CONFIG_MENU_KEYS = { "button_ordering", "show_closest_parent",
                           "show_titlebar", "show_search_box", "show_folder_buttons",
                           "show_master_button", "show_track_count", "keep_pinned_visible", "show_all_button",
                           "show_type_icons", "show_plus_button", "bar_bg_custom", "bar_bg_color" }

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

-- custom.93: the data part of config_save, also used for undo snapshots (for_undo: + on/off states)
function config_build_data(for_undo)
  local data = { kind = "Track Tags configuration", version = 1,
                 main_menu = {}, properties = {}, buttons = {}, manual_order = {} }
  for _, k in ipairs(CONFIG_MENU_KEYS) do data.main_menu[k] = main_menu[k] end
  for k, v in pairs(properties.buttons) do data.properties[k] = v end
  for _, id in ipairs(GUI.manual_order or {}) do data.manual_order[#data.manual_order + 1] = id end
  local function add(btn)
    if btn.removed then return end
    local e = { type = btn.type, id = btn.id, lbl = btn.lbl, custom_color = btn.custom_color,
                anchor_id = btn.anchor_id, before = btn.before }
    if for_undo then e.toggle_state, e.required, e.excluded = btn.toggle_state, btn.required, btn.excluded end
    if btn.type ~= "rule" and btn.type ~= "separator" then e.visible = btn.visible ~= false end -- custom.117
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
    TT_LAST_CONFIG = path:match("[^/\\]+$") -- custom.111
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
  tt_undo_push("load configuration") -- custom.93
  TT_LAST_CONFIG = path:match("[^/\\]+$") -- custom.111
  local created, missing = config_apply_data(data, false)
  local msg_txt = "Configuration loaded: " .. created .. " tags."
  if #missing > 0 then
    msg_txt = msg_txt .. "\n\n" .. #missing .. " tag(s) not created (no matching track in this project):\n"
              .. table.concat(missing, ", ")
  end
  reaper.ShowMessageBox(msg_txt, "Lolol Track Tags", 0)
end

-- custom.93: rebuild every tag from config data (a .ttconf file, or an undo snapshot when for_undo:
-- then the on/off states come back too and the settings are left as they are)
function config_apply_data(data, for_undo)
  -- tracks of this project, by name (for files saved from another project)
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
        btn.lbl = type(e.lbl) == "string" and e.lbl or "" -- custom.48: separator title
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
        if for_undo then btn.required, btn.excluded = e.required, e.excluded end
        created = created + 1
      elseif e.type == "folder parent" or e.type == "selection" then
        local tracks, seen = {}, {}
        for _, ref in ipairs(type(e.tracks) == "table" and e.tracks or {}) do
          for _, tr in ipairs(find_tracks(ref, e.type == "folder parent")) do
            if not seen[tr] then seen[tr] = true; tracks[#tracks + 1] = tr end
          end
          if e.type == "folder parent" and #tracks > 0 then break end -- one parent track
        end
        if #tracks == 0 then
          missing[#missing + 1] = lbl
        else
          local btn = Buttons:create_new(e.type)
          btn.id = e.id or btn.id
          btn.lbl = lbl
          btn.custom_color = color
          btn.toggle_state = (for_undo and e.toggle_state) or false
          if for_undo then btn.required, btn.excluded = e.required, e.excluded end
          btn.visible = e.visible ~= false -- custom.117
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

  -- settings
  if not for_undo then
  for _, k in ipairs(CONFIG_MENU_KEYS) do
    if type(data.main_menu) == "table" and data.main_menu[k] ~= nil then main_menu[k] = data.main_menu[k] end
  end
  if type(data.properties) == "table" then
    for k in pairs(default_values.buttons) do
      if data.properties[k] ~= nil then properties.buttons[k] = data.properties[k] end
    end
  end
  gfx.setfont(1, tt_font(properties.buttons.font), properties.buttons.font_size)
  update_small_font() -- custom.48
  search_box.fnt_sz = properties.buttons.font_size
  search_box:set_h_by_font_size()
  if main_menu.show_titlebar then set_window_style("", true) else set_window_style("WS_BORDER", true) end
  if RuleEditor then RuleEditor.undo, RuleEditor.sel_id, RuleEditor.edit_gen = {}, nil, (RuleEditor.edit_gen or 0) + 1 end
  end -- custom.93: not for_undo
  if for_undo and RuleEditor then RuleEditor.edit_gen = (RuleEditor.edit_gen or 0) + 1 end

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
-- custom.93: undo / redo of the tag edits (create, remove, move, rename, separators).
-- REAPER's own undo does not see the tags, so the script keeps its own snapshots.
-- Switching tags on/off is not recorded. One history per project, 30 steps.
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

-- Recompute every rule tag; update the display only if something changed.
function rule_tags_on_project_change()
  local changed, active_changed = false, false
  for _, b in ipairs(GUI.elements.buttons.selection_type or {}) do
    if b.type == "rule" and b.rule and not b.removed then
      if RuleTags.refresh(b) then
        changed = true
        if b.toggle_state then active_changed = true end
      end
    end
  end
  if not changed then return end
  sort_buttons()
  update_button_positions()
  update_buttons_color()
  if active_changed then update_visibility() end
end

------------------------------------------------------------
-- custom.30: RULES WINDOW (ReaImGui 0.10), same layout and look as AutoColor's
-- configuration window, without tabs (tracks only).
-- lib/theme.lua is AutoColor's own theme, unmodified (MIT, see lib/LICENSE-AutoColor.txt).
------------------------------------------------------------

RuleEditor = { open = false, undo = {}, tester = { mode = "substring", pattern = "", subject = "" } }

local ImGui = nil -- nil = not loaded yet, false = ReaImGui 0.10+ not available
local theme = nil
local RT_FONT_SIZE = 13 -- custom.153: same text size as Lolol_Startup Actions and Lolol Launcher (was 14)
local RT_EXT = "lolo_TrackTags" -- ExtState section of the tags window (last tab, position and size)
local RT_TITLE = "Lolol Track Tags" -- custom.153: title of the tags window (was "Track Tags - tags")

-- custom.153: lower table rows and sliders, like Lolol_Startup Actions (less vertical padding
-- inside the controls of a table row)
local RT_ROW_PAD_Y = 0.18
local function rt_push_rows(ctx, FS)
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_FramePadding,
                     math.floor(FS * theme.PAD_X + 0.5), math.floor(FS * RT_ROW_PAD_Y + 0.5))
end
local function rt_pop_rows(ctx) ImGui.PopStyleVar(ctx) end

-- custom.153: minimum window size, like Lolol_Startup Actions. Each row of buttons records how
-- wide it needs to be, each tab how high; the sizes measured in one frame are the limits of the
-- next frame, so buttons can no longer be hidden by making the window smaller.
local function rt_need(w, h)
  local E = RuleEditor
  if w then E.need_w = math.max(E.need_w or 0, w) end
  if h then E.need_h = math.max(E.need_h or 0, h) end
end
-- after the last item of a row (extra: room taken on the right, e.g. a scrollbar)
local function rt_need_row(ctx, extra)
  local x2 = ImGui.GetItemRectMax(ctx)
  local padx = ImGui.GetStyleVar(ctx, ImGui.StyleVar_WindowPadding)
  rt_need(x2 - (RuleEditor.win_x or 0) + padx + (extra or 0), nil)
end
-- the content of a tab needs min_h pixels from the cursor down
local function rt_need_height(ctx, min_h)
  local _, y = ImGui.GetCursorScreenPos(ctx)
  local _, pady = ImGui.GetStyleVar(ctx, ImGui.StyleVar_WindowPadding)
  rt_need(nil, y - (RuleEditor.win_y or 0) + min_h + pady)
end
local RT_SAVE_DELAY = 0.5
local RT_PREVIEW_MAX = 500
local RT_COL_DIM, RT_COL_OK, RT_COL_ERR, RT_COL_WARN = 0x9A9A9A, 0x5FB36A, 0xC2413B, 0xD9A441
local function rt_rgba(rgb, a) return ((rgb & 0xFFFFFF) << 8) | (a or 0xFF) end

-- custom.144: the tags window takes the background of the REAPER theme (like the bar) and neutral
-- shades of it for frames, buttons, tabs and headers, instead of ImGui's own blue palette.
-- Pushed before theme.push (which derives its own colours from these). Returns how many were pushed.
function rt_push_reaper_palette(ctx)
  local r, g, b = reaper.ColorFromNative(tt_theme_bg_native())
  -- custom.145: the window (not the bar) is much darker: the theme background at 35 %
  r, g, b = r * 0.35, g * 0.35, b * 0.35
  local function shade(k) -- k > 0: towards white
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
    { "Col_TextSelectedBg", shade(0.30) },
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

local function rt_load_imgui()
  if ImGui == nil then
    ImGui = false
    if reaper.ImGui_GetBuiltinPath then
      package.path = reaper.ImGui_GetBuiltinPath() .. "/?.lua;" .. package.path
      local ok, api = pcall(function() return require "imgui" "0.10" end)
      if ok and api then
        ImGui = api
        theme = require "theme" -- lib/theme.lua
      end
    end
  end
  return ImGui
end

------------------------------------------------------------ rule list helpers
-- Rule tags in row order (rule_pos).
local function rt_rules()
  return rule_buttons_in_order() -- custom.32
end

local function rt_renumber(list)
  for i, b in ipairs(list) do b.rule_pos = i end
end

-- Manual sorting: the rule tags keep their slots in the button order, but the
-- slots are filled in row order, so reordering rows reorders the buttons.
local function rt_sync_manual_slots()
  sync_manual_order()
  local rules = rt_rules()
  local is_rule = {}
  for _, b in ipairs(rules) do is_rule[b.id] = true end
  local order, k = GUI.manual_order, 0
  for i = 1, #order do
    if is_rule[order[i]] then
      k = k + 1
      order[i] = rules[k].id
    end
  end
end

------------------------------------------------------------ undo
local function rt_snapshot_state()
  local s = {}
  for _, b in ipairs(rt_rules()) do
    s[#s + 1] = { id = b.id, lbl = b.lbl, rule = RuleTags.sanitize(b.rule),
                  visible = b.visible ~= false, pos = b.rule_pos }
  end
  return s
end

-- One undo step per edit; a burst of typing in the same field is one step.
local function rt_push_undo(coalesce_key)
  local E = RuleEditor
  if coalesce_key and E.coalesce == coalesce_key then return end
  E.coalesce = coalesce_key
  E.undo[#E.undo + 1] = rt_snapshot_state()
  if #E.undo > 100 then table.remove(E.undo, 1) end
end

-- Apply the changes to Track Tags (buttons, layout, track visibility) and
-- schedule a save.
local function rt_after_change(visibility_changed)
  local need_vis = visibility_changed or false
  remove_obsolete_buttons()
  for _, b in ipairs(rt_rules()) do
    if b.visible == false and b.toggle_state then
      b.toggle_state = false
      need_vis = true
    end
    if b.toggle_state then need_vis = true end
    RuleTags.refresh(b)
    b:update_lbl_size()
    b:update_w_by_lbl_w()
  end
  if main_menu.button_ordering == 3 then rt_sync_manual_slots() end
  update_all_buttons_w()
  sort_buttons()
  update_button_positions()
  update_buttons_color()
  if need_vis then update_visibility() end
  RuleEditor.dirty_at = reaper.time_precise()
  RuleEditor.edit_gen = (RuleEditor.edit_gen or 0) + 1 -- custom.36: window cache
end

local function rt_undo()
  local E = RuleEditor
  local s = table.remove(E.undo)
  if not s then return end
  local by_id, keep = {}, {}
  for _, b in ipairs(rt_rules()) do by_id[b.id] = b end
  for _, e in ipairs(s) do
    local b = by_id[e.id]
    if not b then -- it was deleted: bring it back with the same id
      b = Buttons:create_new("rule")
      b.id = e.id
      b.toggle_state = false
    end
    b.lbl, b.rule, b.visible, b.rule_pos = e.lbl, RuleTags.sanitize(e.rule), e.visible, e.pos
    keep[e.id] = true
  end
  for id, b in pairs(by_id) do
    if not keep[id] then
      b.removed = true
      b.toggle_state = false
    end
  end
  E.coalesce = nil
  rt_after_change(true)
end

------------------------------------------------------------ row operations
local function rt_new_rule_button(lbl, rule, pos)
  local b = Buttons:create_new("rule")
  b.lbl = tt_unique_name(lbl, b) -- custom.150
  b.rule = RuleTags.sanitize(rule)
  b.visible = true
  b.toggle_state = false
  b.rule_pos = pos
  return b
end

local function rt_add_rule()
  rt_push_undo()
  local rules = rt_rules()
  local b = rt_new_rule_button("Tag " .. tostring(#rules + 1), RuleTags.new_rule(), #rules + 1)
  RuleEditor.sel_id = b.id
  RuleEditor.scroll_to = b.id
  rt_after_change(false)
end

local function rt_apply_pending(p)
  if not p then return end
  local rules = rt_rules()
  rt_push_undo()
  if p.op == "move" then
    local b = table.remove(rules, p.from)
    table.insert(rules, p.to, b)
    rt_renumber(rules)
    rt_after_change(false)
  elseif p.op == "dup" then
    local src = rules[p.i]
    local b = rt_new_rule_button(src.lbl .. " copy", src.rule, 0)
    b.visible = src.visible ~= false
    table.insert(rules, p.i + 1, b)
    rt_renumber(rules)
    RuleEditor.sel_id = b.id
    rt_after_change(false)
  elseif p.op == "del" then
    local b = rules[p.i]
    b.removed = true
    b.toggle_state = false
    table.remove(rules, p.i)
    rt_renumber(rules)
    rt_after_change(true)
  end
end

local function rt_save_now()
  local E = RuleEditor
  if not E.dirty_at then return end
  E.dirty_at = nil
  store_btns()
  if rules_save_global() then -- custom.32: common rules file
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
  -- custom.147: the images of the old context died with it; a new context can get the same
  -- address, so the cache must be emptied here (else: "expected a valid ImGui_Image")
  E.type_imgs, E.type_img_ctx = nil, nil
  E.font = ImGui.CreateFont("sans-serif")
  ImGui.Attach(E.ctx, E.font)
  theme.init(ImGui, E.ctx)
  E.geom_applied, E.geom_frames = false, 0 -- custom.153: kept position and size, at the first frame
end

function rule_editor_close()
  local E = RuleEditor
  rt_save_now()
  E.open = false
  E.help_open = false -- custom.153
  E.ctx, E.font = nil, nil -- an unused ReaImGui context is freed automatically
end

-- Called when a tag is removed from the Track Tags window.
function rule_editor_forget(btn)
  if RuleEditor.sel_id == btn.id then RuleEditor.sel_id = nil end
end

-- btn = nil: just open (adds a first rule when there is none); btn = rule tag: show its row.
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
  E.geom_applied, E.geom_frames = false, 0 -- custom.153
  E.settings_grown = false -- custom.125
  E.just_opened = true -- Linux: don't send the focus back to the arrange view now
  GUI.pending_focus_arrange = false
  E.proj = reaper.EnumProjects(-1, "")
  if btn then
    E.sel_id, E.scroll_to = btn.id, btn.id
    E.tab_request = "rules" -- custom.111
  end
end

-- custom.111: open the tags window on a given tab ("rules" or "settings")
function rule_editor_open_tab(tab)
  rule_editor_open(nil)
  if RuleEditor.open then RuleEditor.tab_request = tab end
end

-- custom.123: gear button: open the tags window on the last tab used, or close it
function rule_editor_toggle_last_tab()
  local E = RuleEditor
  if E.open then E.close_requested = true; return end
  local last = reaper.GetExtState(RT_EXT, "last_tab")
  if last ~= "rules" and last ~= "selection" and last ~= "folder" and last ~= "settings" and last ~= "syntax"
     and last ~= "overview" then
    last = "rules"
  end
  rule_editor_open_tab(last)
end

local function rt_remember_tab(key)
  if key ~= "settings" then RuleEditor.settings_grown = false end -- custom.125: grow again next visit
  if RuleEditor.last_tab ~= key then
    RuleEditor.last_tab = key
    reaper.SetExtState(RT_EXT, "last_tab", key, true)
  end
end

-- custom.51: main menu > Create new tag(s) from > Rules...: opens the window on a new rule
function rule_editor_new_rule()
  rule_editor_open_tab("rules")
  if not RuleEditor.open then return end -- ReaImGui missing
  if not rules_is_locked() then rt_add_rule() end -- custom.111: the window no longer adds one by itself
end

------------------------------------------------------------ table cells
local RT_MODE_HELP = "contains  -- plain text, nothing is interpreted\n" ..
                     "glob      -- * ? [abc], matches the WHOLE name\n" ..
                     "regex     -- full regular expression"

local function rt_mode_combo(ctx, b)
  local r = b.rule
  local cur = RuleTags.MODE_LABELS[rt_index_of(RuleTags.MODE_KEYS, r.mode)]
  ImGui.SetNextItemWidth(ctx, -1)
  if ImGui.BeginCombo(ctx, "##mode", cur) then
    for i, m in ipairs(RuleTags.MODE_KEYS) do
      if ImGui.Selectable(ctx, RuleTags.MODE_LABELS[i], m == r.mode) and m ~= r.mode then
        rt_push_undo(); r.mode = m; rt_after_change(false)
      end
    end
    ImGui.EndCombo(ctx)
  end
  if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, RT_MODE_HELP) end
end

local function rt_filter_combo(ctx, b)
  local r = b.rule
  local fi = rt_index_of(RuleTags.FILTERS, r.filter)
  local preview = r.filter ~= "" and RuleTags.FILTER_LABELS[fi] or "--"
  ImGui.SetNextItemWidth(ctx, -1)
  if ImGui.BeginCombo(ctx, "##only", preview) then
    if ImGui.Selectable(ctx, "-- no filter --", r.filter == "") and r.filter ~= "" then
      rt_push_undo(); r.filter = ""; rt_after_change(false)
    end
    for i = 2, #RuleTags.FILTERS do
      local k = RuleTags.FILTERS[i]
      if ImGui.Selectable(ctx, RuleTags.FILTER_LABELS[i], r.filter == k) and r.filter ~= k then
        rt_push_undo(); r.filter = k; rt_after_change(false)
      end
    end
    ImGui.EndCombo(ctx)
  end
  if ImGui.IsItemHovered(ctx) then
    ImGui.SetTooltip(ctx, "An extra condition, on top of the pattern.\n" ..
                          "Leave the pattern empty to match on this alone.")
  end
end

local function rt_children_combo(ctx, b)
  local r = b.rule
  ImGui.SetNextItemWidth(ctx, -1)
  if ImGui.BeginCombo(ctx, "##children", r.children and "include" or "--") then
    if ImGui.Selectable(ctx, "--", not r.children) and r.children then
      rt_push_undo(); r.children = false; rt_after_change(false)
    end
    ImGui.SetItemTooltip(ctx, "Only the tracks that the rule matches")
    if ImGui.Selectable(ctx, "include", r.children) and not r.children then
      rt_push_undo(); r.children = true; rt_after_change(false)
    end
    ImGui.SetItemTooltip(ctx, "A matched folder track brings all the tracks inside it")
    ImGui.EndCombo(ctx)
  end
  if ImGui.IsItemHovered(ctx) then
    ImGui.SetTooltip(ctx, "Children: when the rule matches a folder track,\n" ..
                          "include the tracks inside that folder too.")
  end
end

------------------------------------------------------------ rule table
------------------------------------------------------------ custom.122: header row with a "show / hide all" box
-- Same as theme.headers_row, but column vis_col gets a checkbox before its title.
-- state: true = all visible, false = none, "mixed" (a dash in the box). Returns true/false when clicked, nil otherwise.
local function rt_headers_row_vis(ctx, ncolumns, centred, vis_col, state)
  local clicked
  if theme.HEADER_FOLLOWS_TAB then ImGui.PushStyleColor(ctx, ImGui.Col_TableHeaderBg, theme.tab_selected_color()) end
  ImGui.TableNextRow(ctx, ImGui.TableRowFlags_Headers)
  for c = 0, ncolumns - 1 do
    if ImGui.TableSetColumnIndex(ctx, c) then
      local name = ImGui.TableGetColumnName(ctx, c) or ""
      if c == vis_col then
        -- custom.154: small tick box, like the rows, so the header row is no higher than its text
        local ghost = theme.GHOST_CHECK_ALPHA
        if state == "mixed" then theme.GHOST_CHECK_ALPHA = 0 end -- only the dash below
        local rv = theme.checkbox("##visall", state == true)
        theme.GHOST_CHECK_ALPHA = ghost
        if rv then clicked = (state ~= true) end
        if state == "mixed" then
          -- custom.123: "some shown" dash drawn by hand (ReaImGui has no mixed-state checkbox)
          local x1, y1 = ImGui.GetItemRectMin(ctx)
          local _, y2 = ImGui.GetItemRectMax(ctx)
          local bs = y2 - y1 -- the box is square, as high as the item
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
    end
  end
  if theme.HEADER_FOLLOWS_TAB then ImGui.PopStyleColor(ctx) end
  return clicked
end

local function rt_vis_state(list)
  local on, off = 0, 0
  for _, b in ipairs(list) do if b.visible ~= false then on = on + 1 else off = off + 1 end end
  if off == 0 then return true elseif on == 0 then return false else return "mixed" end
end

local function rt_draw_table(ctx, FS, height, rules, results)
  local E = RuleEditor
  local pending = nil
  local flags = theme.table_border_flags()
              | ImGui.TableFlags_RowBg | ImGui.TableFlags_ScrollY
              | ImGui.TableFlags_SizingStretchProp
  if not ImGui.BeginTable(ctx, "rules_track", 13, flags, 0, height) then return end
  rt_push_rows(ctx, FS) -- custom.153

  local FIX, STRETCH = ImGui.TableColumnFlags_WidthFixed, ImGui.TableColumnFlags_WidthStretch
  local ICON = theme.icon_size()
  local cpx = ImGui.GetStyleVar(ctx, ImGui.StyleVar_CellPadding)
  local MENU_W = ICON + 2 * cpx + 4
  ImGui.TableSetupColumn(ctx, "##drag",   FIX, FS * 1.4)
  ImGui.TableSetupColumn(ctx, "Visible",  FIX, FS * 5.2)
  ImGui.TableSetupColumn(ctx, "Name",     STRETCH, 1.0)
  ImGui.TableSetupColumn(ctx, "Match",    FIX, FS * 6 + 6)
  ImGui.TableSetupColumn(ctx, "Not",      FIX, FS * 2.4)           -- custom.35
  ImGui.TableSetupColumn(ctx, "Pattern",  STRETCH, 2.0)
  ImGui.TableSetupColumn(ctx, "Aa",       FIX, FS * 2.2)
  ImGui.TableSetupColumn(ctx, "Filter",   FIX, FS * 10.5 + 4)
  ImGui.TableSetupColumn(ctx, "Colour",   FIX, FS * 5.5)            -- custom.35
  ImGui.TableSetupColumn(ctx, "Children", FIX, FS * 5)
  ImGui.TableSetupColumn(ctx, "Fl",       FIX, FS * 2.2)
  ImGui.TableSetupColumn(ctx, "Hits",     FIX, FS * 4)
  ImGui.TableSetupColumn(ctx, "##menu",   FIX, MENU_W)
  ImGui.TableSetupScrollFreeze(ctx, 0, 1)
  -- custom.153: the window can't be made so narrow that the fixed columns (and the menu
  -- button of the last one) are cut: fixed widths + room for the two stretched columns
  do
    local padx = ImGui.GetStyleVar(ctx, ImGui.StyleVar_WindowPadding)
    local fixed = FS * (1.4 + 5.2 + 6 + 2.4 + 2.2 + 10.5 + 5.5 + 5 + 2.2 + 4) + 10 + MENU_W
    rt_need(fixed + FS * 10 + 13 * 2 * cpx + 2 * padx
            + ImGui.GetStyleVar(ctx, ImGui.StyleVar_ScrollbarSize), nil)
  end
  local allv = rt_headers_row_vis(ctx, 13, { [4] = true, [6] = true, [10] = true, [11] = true }, 1, rt_vis_state(rules))
  if allv ~= nil and #rules > 0 then -- custom.122: show / hide every rule tag
    rt_push_undo()
    for _, b in ipairs(rules) do b.visible = allv end
    rt_after_change(true)
  end

  for i, b in ipairs(rules) do
    local r = b.rule
    local res = results[b]
    ImGui.PushID(ctx, b.id)
    ImGui.TableNextRow(ctx)
    if E.sel_id == b.id then
      ImGui.TableSetBgColor(ctx, ImGui.TableBgTarget_RowBg1,
        (theme.tab_selected_color() & ~0xFF) | 0x38)
    end

    -- reorder handle (drag and drop)
    ImGui.TableSetColumnIndex(ctx, 0)
    theme.reorder_handle(b.id, E.sel_id == b.id, tostring(i)) -- custom.111: row number, no dragging
    if E.scroll_to == b.id then
      ImGui.SetScrollHereY(ctx, 0.5)
      E.scroll_to = nil
    end
    if ImGui.IsItemClicked(ctx) then E.sel_id = b.id end
    if ImGui.IsItemHovered(ctx) then
      ImGui.SetTooltip(ctx, "Rule " .. i .. " of " .. #rules .. "\nThe order is set in the tag bar (Ctrl+Alt+drag).")
    end

    -- Visible: the button is shown in the Track Tags window
    ImGui.TableSetColumnIndex(ctx, 1)
    local rvv, vis = theme.checkbox("##on", b.visible ~= false, true)
    if rvv then
      rt_push_undo(); b.visible = vis; rt_after_change(true)
    end
    if ImGui.IsItemHovered(ctx) then
      ImGui.SetTooltip(ctx, "Show this tag's button in the Track Tags window.\n" ..
                            "Unticked: the button is hidden (and switched off), the rule is kept.")
    end

    -- Name = button label
    ImGui.TableSetColumnIndex(ctx, 2)
    ImGui.SetNextItemWidth(ctx, -1)
    local rvl, lbl = ImGui.InputTextWithHint(ctx, "##label", "(name)", b.lbl)
    if rvl then
      rt_push_undo(b.id .. "lbl"); b.lbl = lbl; rt_after_change(false)
    end
    if ImGui.IsItemActivated(ctx) then E.sel_id = b.id; E.name_before = b.lbl end
    if ImGui.IsItemDeactivated(ctx) then
      E.coalesce = nil
      if b.lbl:match("^%s*$") then
        b.lbl = r.pattern ~= "" and r.pattern or "Tag"
        rt_after_change(false)
      end
      if tt_name_taken(b.lbl, b) then -- custom.150: duplicate name refused
        E.name_warn = { txt = "\"" .. b.lbl .. "\" is already the name of another tag.", t0 = reaper.time_precise() }
        b.lbl = tt_unique_name(E.name_before or "Tag", b)
        rt_after_change(false)
      end
    end

    -- Match
    ImGui.TableSetColumnIndex(ctx, 3)
    rt_mode_combo(ctx, b)

    -- Not (custom.35): keep the tracks whose name does NOT match
    ImGui.TableSetColumnIndex(ctx, 4)
    local rvn, inv = theme.checkbox("##not", r.invert, true)
    if rvn then rt_push_undo(); r.invert = inv; rt_after_change(false) end
    if ImGui.IsItemHovered(ctx) then
      ImGui.SetTooltip(ctx, "Not: the tag takes every track whose name does NOT match.\n" ..
                            "With Children = include, an excluded folder excludes its tracks too.")
    end

    -- Pattern
    ImGui.TableSetColumnIndex(ctx, 5)
    local perr, ppos = res.err, res.errpos
    if perr then ImGui.PushStyleColor(ctx, ImGui.Col_FrameBg, rt_rgba(0x5A2320)) end
    ImGui.SetNextItemWidth(ctx, -1)
    local rvp, pat = ImGui.InputText(ctx, "##pat", r.pattern)
    if perr then ImGui.PopStyleColor(ctx) end
    if rvp then
      rt_push_undo(b.id .. "pat"); r.pattern = pat; rt_after_change(false)
    end
    if ImGui.IsItemActivated(ctx) then E.sel_id = b.id end
    if ImGui.IsItemDeactivated(ctx) then E.coalesce = nil end
    if perr and ImGui.IsItemHovered(ctx) then
      ImGui.SetTooltip(ctx, "Invalid pattern: " .. tostring(perr) ..
                            (ppos and ("\nat character " .. ppos) or "") ..
                            "\n\nThis rule matches nothing until it is fixed.")
    end

    -- Aa
    ImGui.TableSetColumnIndex(ctx, 6)
    local rvc, ci = theme.checkbox("##ci", r.ci, true)
    if rvc then rt_push_undo(); r.ci = ci; rt_after_change(false) end
    if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, "Ignore case (ASCII only)") end

    -- Filter
    ImGui.TableSetColumnIndex(ctx, 7)
    rt_filter_combo(ctx, b)

    -- Colour (custom.35): track colour, or a colour of its own
    ImGui.TableSetColumnIndex(ctx, 8)
    if r.color then
      local rvcol, rgb = theme.color_swatch("##col", r.color)
      if rvcol then rt_push_undo(b.id .. "col"); r.color = rgb & 0xFFFFFF; rt_after_change(false) end
      if ImGui.IsItemDeactivated(ctx) then E.coalesce = nil end
      theme.same_line_tight()
      if theme.icon_button("x") then rt_push_undo(); r.color = nil; rt_after_change(false) end
      if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, "Back to the colour of the tracks") end
    else
      local fh = ImGui.GetFrameHeight(ctx)
      ImGui.AlignTextToFramePadding(ctx)
      ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), "track")
      if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, "The button takes the colour of its tracks") end
      ImGui.SameLine(ctx, 0, theme.SWATCH_GAP)
      if theme.icon_button("+") then
        rt_push_undo()
        r.color = math.floor((b.r or 0.5) * 255 + 0.5) << 16 | math.floor((b.g or 0.5) * 255 + 0.5) << 8
                  | math.floor((b.b or 0.5) * 255 + 0.5)
        rt_after_change(false)
      end
      if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, "Give this button a colour of its own") end
    end

    -- Children
    ImGui.TableSetColumnIndex(ctx, 9)
    rt_children_combo(ctx, b)

    -- Fl: also show the parent folder of the matched tracks
    ImGui.TableSetColumnIndex(ctx, 10)
    local rvf, fl = theme.checkbox("##fl", r.parent, true)
    if rvf then rt_push_undo(); r.parent = fl; rt_after_change(b.toggle_state) end
    if ImGui.IsItemHovered(ctx) then
      ImGui.SetTooltip(ctx, "Folder: when this tag is on, also show the parent\n" ..
                            "folder track of each matched track.")
    end

    -- Hits
    ImGui.TableSetColumnIndex(ctx, 11)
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
      ImGui.Text(ctx, main)
    end

    -- row menu
    ImGui.TableSetColumnIndex(ctx, 12)
    if theme.icon_button("...", true) then ImGui.OpenPopup(ctx, "rowmenu") end
    if ImGui.BeginPopup(ctx, "rowmenu") then
      if ImGui.MenuItem(ctx, "Select its tracks", nil, false, #res.tracks > 0) then -- custom.118
        tag_select_tracks({ tracks = res.tracks })
      end
      ImGui.Separator(ctx)
      if ImGui.MenuItem(ctx, "Duplicate") then pending = { op = "dup", i = i } end
      if ImGui.MenuItem(ctx, "Delete") then pending = { op = "del", i = i } end
      ImGui.EndPopup(ctx)
    end
    ImGui.PopID(ctx)
  end
  rt_pop_rows(ctx) -- custom.153
  ImGui.EndTable(ctx)
  rt_apply_pending(pending)
end

------------------------------------------------------------ action bar
local function rt_action_bar(ctx, FS)
  local E = RuleEditor
  local startx = ImGui.GetCursorPosX(ctx)
  local availw = ImGui.GetContentRegionAvail(ctx)
  local locked = rules_is_locked() -- custom.34
  ImGui.BeginDisabled(ctx, locked)
  if theme.button("+ tag rule", FS * 8) then rt_add_rule() end
  ImGui.EndDisabled(ctx)
  if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, "Add a rule tag.") end
  ImGui.SameLine(ctx)
  ImGui.BeginDisabled(ctx, #E.undo == 0 or locked)
  if theme.button("Undo", FS * 4) then rt_undo() end
  ImGui.EndDisabled(ctx)
  if ImGui.IsItemHovered(ctx) then
    ImGui.SetTooltip(ctx, "Undo a change to the RULES (Ctrl+Z in this window).")
  end
  if E.dirty_at then
    ImGui.SameLine(ctx)
    ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), "saving...")
  end
  rt_footer_close(ctx, FS, startx, availw) -- custom.111: "?" and Close
end

-- custom.111: "?" and Close (custom.122: "?" opens the README), at the right end of the current line, in every tab
-- custom.153: "Help" instead of "?", like Lolol_Startup Actions: opens the Help window.
-- extra: room taken on the right (scrollbar of the Settings tab)
function rt_footer_close(ctx, FS, startx, availw, extra)
  local E = RuleEditor
  local wclose, whelp, gap = FS * 6.5, FS * 4.5, FS * 0.4
  -- custom.153: the line needs what is on its left, a gap, Help and Close
  local x2 = ImGui.GetItemRectMax(ctx)
  local padx = ImGui.GetStyleVar(ctx, ImGui.StyleVar_WindowPadding)
  rt_need(x2 - (E.win_x or 0) + FS + whelp + gap + wclose + padx + (extra or 0), nil)
  ImGui.SameLine(ctx, startx + availw - wclose - gap - whelp)
  if theme.button("Help", whelp) then E.help_open = true end
  ImGui.SameLine(ctx, 0, gap)
  if theme.button("Close", wclose) then E.close_requested = true end
end

------------------------------------------------------------ tracks preview
local function rt_draw_preview(ctx, FS, w, h, rules, results)
  if not ImGui.BeginChild(ctx, "preview", w, h, ImGui.ChildFlags_Borders) then return end
  theme.section("Tracks preview")
  local total = reaper.CountTracks(0)
  if total == 0 then
    ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), "This project has no tracks.")
    ImGui.EndChild(ctx)
    return
  end
  -- which rule tags contain each track
  local member = {}
  for _, b in ipairs(rules) do
    for _, tr in ipairs(results[b].tracks) do
      local t = member[tr]
      if not t then t = {}; member[tr] = t end
      t[#t + 1] = b.visible == false and ("(" .. b.lbl .. ")") or b.lbl
    end
  end
  local rows = {}
  for i = 0, total - 1 do
    local tr = reaper.GetTrack(0, i)
    if member[tr] then rows[#rows + 1] = tr end
  end
  if #rows == 0 then
    ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), string.format(
      "None of your rules match any of the %d tracks here.", total))
    ImGui.EndChild(ctx)
    return
  end
  ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), string.format(
    "%d of %d tracks are in a rule tag%s -- click one to select it in the project",
    #rows, total, #rows > RT_PREVIEW_MAX and (" (first " .. RT_PREVIEW_MAX .. " shown)") or ""))
  ImGui.Spacing(ctx)
  local flags = ImGui.TableFlags_RowBg | ImGui.TableFlags_ScrollY | ImGui.TableFlags_SizingStretchProp
  if ImGui.BeginTable(ctx, "previewtbl_track", 3, flags) then
    rt_push_rows(ctx, FS) -- custom.153
    ImGui.TableSetupColumn(ctx, "##c", ImGui.TableColumnFlags_WidthFixed, FS * 1.6)
    ImGui.TableSetupColumn(ctx, "Name", ImGui.TableColumnFlags_WidthStretch, 2.0)
    ImGui.TableSetupColumn(ctx, "Rule", ImGui.TableColumnFlags_WidthStretch, 1.0)
    for i = 1, math.min(#rows, RT_PREVIEW_MAX) do
      local tr = rows[i]
      ImGui.PushID(ctx, i)
      ImGui.TableNextRow(ctx)
      ImGui.TableSetColumnIndex(ctx, 0)
      local native = reaper.GetTrackColor(tr)
      local col = 0x555555
      if native ~= 0 then
        local cr, cg, cb = reaper.ColorFromNative(native)
        col = (cr << 16) | (cg << 8) | cb
      end
      ImGui.ColorButton(ctx, "##sw", rt_rgba(col),
                        ImGui.ColorEditFlags_NoTooltip | ImGui.ColorEditFlags_NoDragDrop, FS, FS)
      ImGui.TableSetColumnIndex(ctx, 1)
      local _, name = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
      local shown = name ~= "" and name or "(unnamed)"
      if ImGui.Selectable(ctx, shown, false, ImGui.SelectableFlags_SpanAllColumns) then
        reaper.SetOnlyTrackSelected(tr)
        reaper.Main_OnCommand(40913, 0) -- Track: Vertical scroll selected tracks into view
      end
      ImGui.TableSetColumnIndex(ctx, 2)
      ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), table.concat(member[tr], ", "))
      ImGui.PopID(ctx)
    end
    rt_pop_rows(ctx) -- custom.153
    ImGui.EndTable(ctx)
  end
  ImGui.EndChild(ctx)
end

------------------------------------------------------------ pattern tester
local RT_TESTER_MODES = {
  { value = "substring", label = "contains" },
  { value = "glob",      label = "glob" },
  { value = "regex",     label = "regex" },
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

------------------------------------------------------------ whole window
local function rt_draw_rules_tab(ctx, FS)
  local E = RuleEditor
  local rules = rt_rules()
  -- custom.36: recompute only when the project or a rule has changed
  local key = tostring(reaper.EnumProjects(-1, "")) .. ":" .. reaper.GetProjectStateChangeCount(0)
              .. ":" .. (E.edit_gen or 0) .. ":" .. #rules
  if E.cache_key ~= key or not E.cache then E.cache, E.cache_key = {}, key end
  local results = E.cache
  for _, b in ipairs(rules) do
    if not results[b] then
      local tracks, _, timed_out, err, errpos = RuleTags.match(b.rule)
      results[b] = { tracks = tracks, timed_out = timed_out, err = err, errpos = errpos }
    end
  end

  local availw, availh = ImGui.GetContentRegionAvail(ctx)
  local statush = ImGui.GetTextLineHeightWithSpacing(ctx)
  local statusy = ImGui.GetCursorPosY(ctx) + availh - statush
  availh = availh - statush
  local bottom = math.min(math.max(FS * 13, availh * 0.35), availh * 0.6)
  local barh = ImGui.GetFrameHeight(ctx) + FS * 0.9
  local locked = rules_is_locked() -- custom.34
  local noteh = (#rules == 0 or locked) and ImGui.GetTextLineHeightWithSpacing(ctx) or 0
  local tableh = availh - bottom - barh - FS * 0.6 - noteh
  -- custom.153: table (6 lines), button line, preview / tester (13 lines) and status line
  rt_need_height(ctx, math.max(FS * 13 / 0.6, FS * 6 + FS * 13 + barh + FS * 0.6 + noteh) + statush)

  ImGui.BeginDisabled(ctx, locked)
  rt_draw_table(ctx, FS, math.max(tableh, FS * 6), rules, results)
  ImGui.EndDisabled(ctx)
  if locked then
    ImGui.TextColored(ctx, rt_rgba(RT_COL_WARN), "This rule set is locked -- untick Locked to edit it.")
  elseif #rules == 0 then
    ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), "No rule tag yet -- click + tag rule.")
  end
  ImGui.Spacing(ctx)
  rt_action_bar(ctx, FS)
  ImGui.Spacing(ctx)
  local spacing = ImGui.GetStyleVar(ctx, ImGui.StyleVar_ItemSpacing)
  local leftw = math.floor(availw * 0.58)
  rt_draw_preview(ctx, FS, leftw, bottom, rules, results)
  ImGui.SameLine(ctx)
  rt_draw_tester(ctx, FS, availw - leftw - spacing, bottom)

  -- status line
  if ImGui.GetCursorPosY(ctx) < statusy then ImGui.SetCursorPosY(ctx, statusy) end
  if E.toast and reaper.time_precise() - (E.toast_at or 0) < 2 then
    ImGui.TextColored(ctx, rt_rgba(RT_COL_OK), E.toast)
  else
    ImGui.Text(ctx, "")
  end
end

------------------------------------------------------------ settings tab (custom.111)
-- custom.154: small tick box, the size of the ones in the tables (same padding as the table rows)
local function rt_small_checkbox(ctx, FS, label, value)
  rt_push_rows(ctx, FS)
  local rv, v = theme.checkbox(label, value)
  rt_pop_rows(ctx)
  return rv, v
end

-- custom.154: radio button as small as the tick boxes (no vertical padding: the circle is as
-- high as the text)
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

-- custom.137: "Width" removed (the tags always take the window's width), "Inner margin" removed
-- (same job as Height), "Spacing" renamed. Height goes up to 3 to make up for Inner margin.
local ST_SLIDERS = { -- key, label, min, max, float
  { "start_x", "Side margins", 0, 50 },
  { "start_y", "Top margin", 0, 50 },
  { "h", "Height (x font)", 1, 3, true },
  { "pad_y", "Space between buttons", 0, 20 }, -- custom.113: also used between buttons sharing a row
  { "edge_radius", "Edge radius", 0, 100 },
  { "edge_thickness", "Edge thickness", 1, 5 },
}

local function st_buttons_changed()
  update_all_buttons_w()
  update_button_positions()
  store_state()
end

local function rt_draw_settings_tab(ctx, FS)
  local m = main_menu
  local E = RuleEditor
  local availw = ImGui.GetContentRegionAvail(ctx)
  local footh = ImGui.GetFrameHeightWithSpacing(ctx) + FS * 0.5
  local _, availh = ImGui.GetContentRegionAvail(ctx)
  -- custom.154: Help and Close are under the scrolling part again (they scrolled out of sight
  -- when the window was made lower)
  local childh = math.max(FS * 10, availh - footh)
  rt_need_height(ctx, FS * 10 + footh) -- custom.153
  if ImGui.BeginChild(ctx, "settings_body", 0, childh) then

    -- Configuration
    theme.section("Configuration")
    if theme.button("Load configuration...") then config_load() end
    ImGui.SameLine(ctx)
    if theme.button("Save configuration...") then config_save() end
    rt_need_row(ctx, ImGui.GetStyleVar(ctx, ImGui.StyleVar_ScrollbarSize)) -- custom.153
    ImGui.SameLine(ctx)
    ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), TT_LAST_CONFIG and ("Last: " .. TT_LAST_CONFIG) or "")
    ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), "Presets folder: " .. RuleStore.dir)
    ImGui.SameLine(ctx)
    if theme.button("Open folder") then
      reaper.RecursiveCreateDirectory(RuleStore.dir, 0)
      if reaper.CF_ShellExecute then reaper.CF_ShellExecute(RuleStore.dir) end
    end

    if ImGui.BeginTable(ctx, "settings_cols", 2, ImGui.TableFlags_SizingStretchSame) then
      ImGui.TableNextRow(ctx)
      -- left column: Display, Behaviour
      ImGui.TableSetColumnIndex(ctx, 0)
      theme.section("Display", true)
      -- custom.127: "Show title bar" moved to the main menu, next to Dock / Undock
      st_check(ctx, "Show master button", "show_master_button", update_button_positions)
      st_check(ctx, "Show ALL button", "show_all_button", function()
        if not m.show_all_button and m.all_paused then m.all_paused = false; update_visibility() end
        update_button_positions() end)
      st_check(ctx, "Show icon buttons (uncollapse, collapse, minimize, settings)", "show_folder_buttons", update_button_positions)
      st_check(ctx, "Show search box", "show_search_box", function()
        update_button_positions(); update_visibility() end)
      st_check(ctx, "Show track count on tags", "show_track_count")
      -- custom.150: own background colour for the bar (the tags window keeps its colours)
      st_check(ctx, "Own bar background colour", "bar_bg_custom", tt_apply_bar_bg)
      if m.bar_bg_custom then
        ImGui.SameLine(ctx)
        local rvc, nc = ImGui.ColorEdit3(ctx, "##barbg", tonumber(m.bar_bg_color) or 0x202020,
                                         ImGui.ColorEditFlags_NoInputs)
        if rvc then m.bar_bg_color = nc; tt_apply_bar_bg(); store_state() end
      end
      st_check(ctx, "Show tag type icons", "show_type_icons", update_button_positions) -- custom.133
      st_check(ctx, "Show \"+ track\" button (new tag from the selected track)", "show_plus_button",
        update_button_positions) -- custom.137

      theme.section("Behaviour", true)
      ImGui.Text(ctx, "Sort buttons")
      ImGui.Indent(ctx)
      for i, lbl in ipairs({ "by track index (separators hidden)", "alphabetically (separators hidden)",
                             "manually (Ctrl+Alt+drag)" }) do
        if rt_small_radio(ctx, FS, lbl, m.button_ordering == i) and m.button_ordering ~= i then -- custom.154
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

      -- right column: Buttons
      ImGui.TableSetColumnIndex(ctx, 1)
      theme.section("Buttons", true)
      -- custom.137: "Use fixed-sized buttons" removed (always on: the bar is vertical)
      local p = properties.buttons
      -- custom.138: room for the longest label ("Space between buttons" was cut)
      local lblw = ImGui.CalcTextSize(ctx, "Font size (Ctrl+wheel)")
      for _, sd in ipairs(ST_SLIDERS) do lblw = math.max(lblw, (ImGui.CalcTextSize(ctx, sd[2]))) end
      -- custom.138: font size, same as Ctrl+wheel on the bar (both stay in step)
      rt_push_rows(ctx, FS) -- custom.153: sliders as high as the table rows
      ImGui.SetNextItemWidth(ctx, -(lblw + FS))
      local rvf, vf = ImGui.SliderInt(ctx, "Font size (Ctrl+wheel)", floor(tonumber(p.font_size) or 14), 13, 40)
      if rvf then tt_set_font_size(vf) end
      for _, sd in ipairs(ST_SLIDERS) do
        local key, lbl, mn, mx, isf = sd[1], sd[2], sd[3], sd[4], sd[5]
        ImGui.SetNextItemWidth(ctx, -(lblw + FS))
        local off = false
        ImGui.BeginDisabled(ctx, off)
        local rv, v
        if isf then
          rv, v = ImGui.SliderDouble(ctx, lbl, tonumber(p[key]) or mn, mn, mx, "%.2f")
        else
          rv, v = ImGui.SliderInt(ctx, lbl, floor(tonumber(p[key]) or mn), mn, mx)
        end
        ImGui.EndDisabled(ctx)
        if off and ImGui.IsItemHovered(ctx, ImGui.HoveredFlags_AllowWhenDisabled) then
          ImGui.SetTooltip(ctx, "With fixed-sized buttons, the tags take the width of the window.")
        end
        if rv then p[key] = v; st_buttons_changed() end
      end
      rt_pop_rows(ctx) -- custom.153
      if theme.button("Reset to defaults") then
        for _, sd in ipairs(ST_SLIDERS) do p[sd[1]] = default_values.buttons[sd[1]] end
        st_buttons_changed()
        tt_set_font_size(default_values.buttons.font_size or 14) -- custom.138
      end
      ImGui.EndTable(ctx)
    end

    -- custom.137: "Danger zone / Remove all tags" removed: several tags can be removed at once
    -- from the bar, and Undo tags brings them back.
    -- custom.153: the "Help" heading and the "Documentation (README)" button are gone: the Help
    -- button (next to Close) is the only way to the help, as in the other tabs.
    -- custom.125: the window grows once (height only) so that everything shows without scrolling
    local extra = ImGui.GetCursorPosY(ctx) + FS * 0.6 - childh
    if extra > 1 and not E.settings_grown and not E.docked and E.win_w then
      E.settings_grown = true
      local target = E.win_h + extra
      local okv, vp = pcall(ImGui.GetMainViewport, ctx)
      if okv and vp then
        local _, vy = ImGui.Viewport_GetWorkPos(vp)
        local _, vh = ImGui.Viewport_GetWorkSize(vp)
        target = math.min(target, vy + vh - (E.win_y or vy) - FS)
      end
      if target > E.win_h + 1 then E.grow_to = { E.win_w, target } end
    end
    ImGui.EndChild(ctx) -- only when BeginChild returned true (as rt_draw_preview)
  end
  ImGui.Spacing(ctx) -- custom.154: Help and Close, as in the other tabs
  local hx = ImGui.GetCursorPosX(ctx)
  ImGui.Dummy(ctx, 1, 1)
  rt_footer_close(ctx, FS, hx, availw)
end

------------------------------------------------------------ Select / Update (custom.118)
-- Select: the tag's tracks become the track selection of the project (nothing else selected)
function tag_select_tracks(b)
  local first = true
  for _, tr in ipairs(b.tracks or {}) do
    if reaper.ValidatePtr(tr, "MediaTrack*") then
      if first then reaper.SetOnlyTrackSelected(tr); first = false
      else reaper.SetTrackSelected(tr, true) end
    end
  end
  if first then -- no track: just unselect everything
    for i = reaper.CountSelectedTracks(0) - 1, 0, -1 do
      reaper.SetTrackSelected(reaper.GetSelectedTrack(0, i), false)
    end
  end
  reaper.UpdateArrange()
  tag_scroll_to_first_track(b) -- custom.120: bring the first selected track to the top
end

-- Update (selection tags): the selected tracks become the tag's tracks
function tag_update_from_selection(b)
  local n = reaper.CountSelectedTracks(0)
  if n == 0 then return end
  tt_undo_push("update tag " .. (b.lbl or ""))
  b.tracks, b.track_guids, b.tooltip_text = {}, {}, ""
  for i = 0, n - 1 do
    local tr = reaper.GetSelectedTrack(0, i)
    b.tracks[#b.tracks + 1] = tr
    b.track_guids[#b.track_guids + 1] = reaper.GetTrackGUID(tr)
    local _, nm = reaper.GetTrackName(tr)
    b.tooltip_text = b.tooltip_text .. nm .. "\n"
  end
  b:set_color_to_track_color()
  update_visibility()
  store_btns()
end

------------------------------------------------------------ selection / folder tags tabs (custom.117)
local function tt_tags_of_kind(kind)
  local list = {}
  for _, b in ipairs(GUI.visual_order or {}) do
    if b.type == kind and not b.removed then list[#list + 1] = b end
  end
  -- hidden tags are not in the bar's display list: add them at the end
  local src = kind == "folder parent" and GUI.elements.buttons.folder_type or GUI.elements.buttons.selection_type
  local seen = {}
  for _, b in ipairs(list) do seen[b] = true end
  for _, b in ipairs(src or {}) do
    if b.type == kind and not b.removed and not seen[b] then list[#list + 1] = b end
  end
  return list
end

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

local function tt_tag_changed(b, relabel)
  if relabel then
    b.lbl_w, b.lbl_h = gfx.measurestr(b.lbl)
    b:update_lbl_size()
    b:update_w_by_lbl_w()
  end
  b:set_color_to_track_color()
  update_button_positions()
  store_btns()
end

local function rt_draw_kind_tab(ctx, FS, kind)
  local E = RuleEditor
  local list = tt_tags_of_kind(kind)
  local availw, availh = ImGui.GetContentRegionAvail(ctx)
  local footh = ImGui.GetFrameHeightWithSpacing(ctx) + FS * 0.5
  if #list == 0 then footh = footh + ImGui.GetTextLineHeightWithSpacing(ctx) end -- custom.122: the "No ... tag yet." line
  local flags = theme.table_border_flags() | ImGui.TableFlags_RowBg | ImGui.TableFlags_ScrollY
              | ImGui.TableFlags_SizingStretchProp
  local FIX, STRETCH = ImGui.TableColumnFlags_WidthFixed, ImGui.TableColumnFlags_WidthStretch
  rt_need_height(ctx, FS * 8 + footh) -- custom.153
  if ImGui.BeginTable(ctx, "tags_" .. kind, 7, flags, 0, math.max(FS * 8, availh - footh)) then
    rt_push_rows(ctx, FS) -- custom.153
    ImGui.TableSetupColumn(ctx, "#", FIX, FS * 1.8)
    ImGui.TableSetupColumn(ctx, "Visible", FIX, FS * 5.2)
    ImGui.TableSetupColumn(ctx, "Name", STRETCH, 1.0)
    ImGui.TableSetupColumn(ctx, "Colour", FIX, FS * 5.5)
    ImGui.TableSetupColumn(ctx, kind == "folder parent" and "Folder track and tracks" or "Tracks", STRETCH, 2.2)
    ImGui.TableSetupColumn(ctx, "Hits", FIX, FS * 3.5)
    ImGui.TableSetupColumn(ctx, "##actions", FIX, kind == "selection" and FS * 8.5 or FS * 4.2) -- custom.118
    ImGui.TableSetupScrollFreeze(ctx, 0, 1)
    local allv = rt_headers_row_vis(ctx, 7, { [0] = true, [3] = true, [5] = true }, 1, rt_vis_state(list))
    if allv ~= nil and #list > 0 then -- custom.122: show / hide every tag of this tab
      tt_undo_push(allv and "show all tags" or "hide all tags")
      for _, b in ipairs(list) do
        b.visible = allv
        if not allv then b.toggle_state, b.excluded, b.required = false, false, false end
        b:set_color_to_track_color()
      end
      update_button_positions()
      store_btns()
      update_visibility()
    end
    for i, b in ipairs(list) do
      ImGui.PushID(ctx, b.id or tostring(i))
      ImGui.TableNextRow(ctx)
      ImGui.TableSetColumnIndex(ctx, 0)
      theme.center_text(tostring(i))
      ImGui.Text(ctx, tostring(i))
      if ImGui.IsItemHovered(ctx) then
        ImGui.SetTooltip(ctx, "The order is set in the tag bar (Ctrl+Alt+drag).")
      end
      -- Visible
      ImGui.TableSetColumnIndex(ctx, 1)
      local rvv, vis = theme.checkbox("##vis", b.visible ~= false, true)
      if rvv then
        tt_undo_push(vis and "show tag" or "hide tag")
        b.visible = vis
        if not vis then b.toggle_state, b.excluded, b.required = false, false, false end
        tt_tag_changed(b)
        update_visibility()
      end
      if ImGui.IsItemHovered(ctx) then
        ImGui.SetTooltip(ctx, "Show this tag in the bar.\nUnticked: hidden (and switched off), not removed.")
      end
      -- Name
      ImGui.TableSetColumnIndex(ctx, 2)
      ImGui.SetNextItemWidth(ctx, -1)
      local rvn, name = ImGui.InputText(ctx, "##name", b.lbl or "")
      if ImGui.IsItemActivated(ctx) then tt_undo_push("rename tag"); RuleEditor.name_before = b.lbl end
      if rvn and name ~= "" then b.lbl = name; tt_tag_changed(b, true) end
      if ImGui.IsItemDeactivated(ctx) and tt_name_taken(b.lbl, b) then -- custom.150: duplicate refused
        RuleEditor.name_warn = { txt = "\"" .. b.lbl .. "\" is already the name of another tag.",
                                 t0 = reaper.time_precise() }
        b.lbl = tt_unique_name(RuleEditor.name_before or "Tag", b)
        tt_tag_changed(b, true)
      end
      -- Colour
      ImGui.TableSetColumnIndex(ctx, 3)
      local col = b.custom_color or (((floor((b.r or 0.5) * 255)) << 16) | ((floor((b.g or 0.5) * 255)) << 8)
                                      | floor((b.b or 0.5) * 255))
      local rvc, ncol = ImGui.ColorEdit3(ctx, "##col", col,
                          ImGui.ColorEditFlags_NoInputs | ImGui.ColorEditFlags_NoLabel)
      if ImGui.IsItemActivated(ctx) then tt_undo_push("tag colour") end
      if rvc then b.custom_color = ncol & 0xFFFFFF; tt_tag_changed(b) end
      ImGui.SameLine(ctx)
      if b.custom_color then
        if ImGui.SmallButton(ctx, "x") then
          tt_undo_push("tag colour")
          b.custom_color = nil
          tt_tag_changed(b)
        end
        if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, "Back to the track colour") end
      else
        ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), "track")
      end
      -- Tracks
      ImGui.TableSetColumnIndex(ctx, 4)
      local names = tt_track_names(b, 12)
      ImGui.Text(ctx, names)
      if ImGui.IsItemHovered(ctx) and names ~= "" then ImGui.SetTooltip(ctx, tt_track_names(b, 60)) end
      -- Hits
      ImGui.TableSetColumnIndex(ctx, 5)
      local n = 0
      for _, tr in ipairs(b.tracks or {}) do if reaper.ValidatePtr(tr, "MediaTrack*") then n = n + 1 end end
      theme.center_text(tostring(n))
      ImGui.Text(ctx, tostring(n))
      -- custom.118: Select (and Update for selection tags)
      ImGui.TableSetColumnIndex(ctx, 6)
      if ImGui.SmallButton(ctx, "Select") then tag_select_tracks(b) end
      if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, "Select this tag's tracks in the project") end
      if kind == "selection" then
        ImGui.SameLine(ctx)
        ImGui.BeginDisabled(ctx, reaper.CountSelectedTracks(0) == 0)
        if ImGui.SmallButton(ctx, "Update") then tag_update_from_selection(b) end
        ImGui.EndDisabled(ctx)
        if ImGui.IsItemHovered(ctx, ImGui.HoveredFlags_AllowWhenDisabled) then
          ImGui.SetTooltip(ctx, "Replace this tag's tracks by the tracks selected in the project")
        end
      end
      ImGui.PopID(ctx)
    end
    rt_pop_rows(ctx) -- custom.153
    ImGui.EndTable(ctx)
  end
  if #list == 0 then
    ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), kind == "folder parent"
      and "No folder tag yet."
      or "No selection tag yet -- select tracks first.")
  end
  ImGui.Spacing(ctx)
  local startx = ImGui.GetCursorPosX(ctx)
  if kind == "selection" then
    ImGui.BeginDisabled(ctx, reaper.CountSelectedTracks(0) == 0)
    if theme.button("+ from track selection") then create_button_from_selection() end
    ImGui.EndDisabled(ctx)
  else
    if theme.button("+ from folder tracks") then
      local nmiss = count_missing_folder_tags()
      if nmiss == 0 then
        reaper.ShowMessageBox("Every folder track already has its tag: nothing to create.", "Lolol Track Tags", 0)
      elseif reaper.ShowMessageBox(("Warning: %d tag%s will be created (one per folder track without a tag).\n\nContinue?")
               :format(nmiss, nmiss > 1 and "s" or ""), "Lolol Track Tags", 1) == 1 then
        tt_undo_push(("create %d folder tag%s"):format(nmiss, nmiss > 1 and "s" or ""))
        create_buttons_from_folder_parents(false)
      end
    end
  end
  rt_footer_close(ctx, FS, startx, availw)
end

------------------------------------------------------------ syntax tab (custom.125)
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
  rt_need_height(ctx, FS * 10 + footh) -- custom.153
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
          ImGui.Text(ctx, row[1]) -- custom.144: normal text colour (was the warning gold)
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

------------------------------------------------------------ overview tab (custom.151)
-- Every track of the project and the tags it belongs to; untagged tracks shown in orange.
-- The list is rebuilt at most twice a second (or at once when the filter changes).
local RT_COL_UNTAGGED = 0xE68C5A
local function rt_overview_rows()
  local E = RuleEditor
  local now = reaper.time_precise()
  if E.ov_rows and now - (E.ov_time or 0) < 0.5 then return E.ov_rows, E.ov_ntag end
  local member = {}
  for _, list in pairs(GUI.elements.buttons) do
    for _, b in ipairs(list) do
      if b.type ~= "separator" and not b.removed then
        for _, tr in ipairs(b.tracks or {}) do
          local t = member[tr]
          if not t then t = {}; member[tr] = t end
          t[#t + 1] = b.lbl or ""
        end
      end
    end
  end
  local rows, ntag = {}, 0
  for i = 0, reaper.CountTracks(0) - 1 do
    local tr = reaper.GetTrack(0, i)
    local _, name = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
    local tags = member[tr] or {}
    if #tags > 0 then ntag = ntag + 1 end
    local c = reaper.GetTrackColor(tr)
    local rgb
    if c ~= 0 then
      local r, g, b = reaper.ColorFromNative(c)
      rgb = (r << 16) | (g << 8) | b
    end
    rows[#rows + 1] = { tr = tr, n = i + 1, name = name, rgb = rgb, tags = table.concat(tags, ", "), ntags = #tags }
  end
  E.ov_rows, E.ov_ntag, E.ov_time = rows, ntag, now
  return rows, ntag
end

local function rt_draw_overview_tab(ctx, FS)
  local E = RuleEditor
  local availw = ImGui.GetContentRegionAvail(ctx)
  local rows, ntag = rt_overview_rows()
  local total = #rows
  ImGui.Text(ctx, string.format("%d tracks:  %d tagged,", total, ntag))
  ImGui.SameLine(ctx)
  ImGui.TextColored(ctx, rt_rgba(RT_COL_UNTAGGED), string.format("%d untagged", total - ntag))
  ImGui.SameLine(ctx, 0, FS * 2)
  local rv, v = rt_small_checkbox(ctx, FS, "Untagged only", E.ov_untagged == true) -- custom.154
  if rv then E.ov_untagged = v end
  ImGui.SameLine(ctx, 0, FS * 2)
  ImGui.SetNextItemWidth(ctx, FS * 14)
  local rvf, f = ImGui.InputTextWithHint(ctx, "##ovfilter", "filter by name...", E.ov_filter or "")
  if rvf then E.ov_filter = f end
  rt_need_row(ctx) -- custom.153
  local flt = (E.ov_filter or ""):lower()

  local footh = ImGui.GetFrameHeightWithSpacing(ctx) + FS * 0.5
  local _, availh = ImGui.GetContentRegionAvail(ctx)
  local flags = theme.table_border_flags() | ImGui.TableFlags_RowBg | ImGui.TableFlags_ScrollY
  rt_need_height(ctx, FS * 6 + footh) -- custom.153
  if ImGui.BeginTable(ctx, "overview", 4, flags, 0, math.max(FS * 6, availh - footh)) then
    rt_push_rows(ctx, FS) -- custom.153
    local FIX = ImGui.TableColumnFlags_WidthFixed
    ImGui.TableSetupScrollFreeze(ctx, 0, 1)
    ImGui.TableSetupColumn(ctx, "#", FIX, FS * 3)
    ImGui.TableSetupColumn(ctx, "Track", FIX, FS * 14)
    ImGui.TableSetupColumn(ctx, "Colour", FIX, FS * 4)
    ImGui.TableSetupColumn(ctx, "Tags", ImGui.TableColumnFlags_WidthStretch, 1.0)
    theme.headers_row(4, { [0] = true, [2] = true })
    for _, r in ipairs(rows) do
      if (not E.ov_untagged or r.ntags == 0) and (flt == "" or r.name:lower():find(flt, 1, true)) then
        ImGui.TableNextRow(ctx)
        ImGui.TableSetColumnIndex(ctx, 0)
        local sel = reaper.IsTrackSelected(r.tr)
        if ImGui.Selectable(ctx, tostring(r.n) .. "##ov" .. r.n, sel, ImGui.SelectableFlags_SpanAllColumns) then
          -- select this track only and bring it into view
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
        ImGui.TableSetColumnIndex(ctx, 3)
        if r.ntags > 0 then
          ImGui.Text(ctx, r.tags)
        else
          ImGui.TextColored(ctx, rt_rgba(RT_COL_UNTAGGED), "(no tag)")
        end
      end
    end
    rt_pop_rows(ctx) -- custom.153
    ImGui.EndTable(ctx)
  end
  ImGui.Spacing(ctx)
  local startx = ImGui.GetCursorPosX(ctx)
  ImGui.Dummy(ctx, 1, 1)
  rt_footer_close(ctx, FS, startx, availw)
end

------------------------------------------------------------ tabs (custom.111)
-- custom.121: one line under the tabs that says what this kind of tag is
local RT_TAB_INFO = {
  rules     = "Rule tags find their tracks automatically from rules (name, FX, instrument...) and stay up to date.",
  selection = "Selection tags keep the tracks you chose. Update replaces them with the current selection.",
  overview  = "Every track of the project and the tags it belongs to. Click a row to select the track.",
  syntax    = "How to write a search (search box of the tag bar) and a rule pattern (Rule tags tab).",
  folder    = "Folder tags are built automatically from your folder tracks (+ from folder tracks finds them all) and follow what goes in or out of each folder.",
}
local RT_TAB_KIND = { rules = "rule", selection = "selection", folder = "folder parent" }

local RT_TAB_PNG = { rules = "tt_type_rule.png", selection = "tt_type_selection.png", folder = "tt_type_folder.png" }

-- custom.130: smooth PNG icons (resources) in the tags window; loaded once per window context
local function rt_type_image(ctx, key)
  local E = RuleEditor
  if E.type_img_ctx ~= ctx then E.type_imgs, E.type_img_ctx = {}, ctx end
  local img = E.type_imgs[key]
  if img and not ImGui.ValidatePtr(img, "ImGui_Image*") then img = nil end -- custom.147: freed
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
  -- custom.129: the icon of this kind of tag before the line (custom.130: PNG when available)
  local img = rt_type_image(ctx, key)
  local shapes = TAG_TYPE_ICONS[RT_TAB_KIND[key] or ""]
  if img then
    local sz = ImGui.GetTextLineHeight(ctx)
    ImGui.Image(ctx, img, sz, sz)
    ImGui.SameLine(ctx)
  elseif shapes then
    local sz = ImGui.GetTextLineHeight(ctx)
    local x, y = ImGui.GetCursorScreenPos(ctx)
    local dl, u, cy = ImGui.GetWindowDrawList(ctx), sz / 10, y + sz * 0.5
    local col = rt_rgba(RT_COL_DIM)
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
    ImGui.Dummy(ctx, sz, sz)
    ImGui.SameLine(ctx)
  end
  ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), RT_TAB_INFO[key])
  local w = RuleEditor.name_warn -- custom.150
  if w then
    if reaper.time_precise() - w.t0 < 4 then
      ImGui.SameLine(ctx)
      ImGui.TextColored(ctx, rt_rgba(RT_COL_ERR), "  " .. w.txt)
    else
      RuleEditor.name_warn = nil
    end
  end
end

local function rt_draw(ctx, FS)
  local E = RuleEditor
  local req = E.tab_request
  E.tab_request = nil
  -- custom.153: the window is at least as wide as the tab names (they were cut when narrower)
  do
    local labels = { "Rule tags (" .. #rt_rules() .. ")", "Selection tags (" .. #tt_tags_of_kind("selection") .. ")",
                     "Folder tags (" .. #tt_tags_of_kind("folder parent") .. ")", "Overview", "Settings", "Syntax" }
    local fpx = ImGui.GetStyleVar(ctx, ImGui.StyleVar_FramePadding)
    local isx = ImGui.GetStyleVar(ctx, ImGui.StyleVar_ItemInnerSpacing)
    local padx = ImGui.GetStyleVar(ctx, ImGui.StyleVar_WindowPadding)
    local w = 2 * padx + (#labels - 1) * isx
    for _, l in ipairs(labels) do w = w + ImGui.CalcTextSize(ctx, l) + 2 * fpx end
    rt_need(w, nil)
  end
  if ImGui.BeginTabBar(ctx, "tt_tabs") then
    local fl = (req == "rules") and ImGui.TabItemFlags_SetSelected or ImGui.TabItemFlags_None
    if ImGui.BeginTabItem(ctx, "Rule tags (" .. #rt_rules() .. ")###rules", nil, fl) then
      rt_remember_tab("rules")
      rt_tab_info(ctx, "rules")
      rt_draw_rules_tab(ctx, FS)
      ImGui.EndTabItem(ctx)
    end
    -- custom.117: selection and folder tags
    local nsel, nfold = #tt_tags_of_kind("selection"), #tt_tags_of_kind("folder parent")
    fl = (req == "selection") and ImGui.TabItemFlags_SetSelected or ImGui.TabItemFlags_None
    if ImGui.BeginTabItem(ctx, "Selection tags (" .. nsel .. ")###selection", nil, fl) then
      rt_remember_tab("selection")
      rt_tab_info(ctx, "selection")
      rt_draw_kind_tab(ctx, FS, "selection")
      ImGui.EndTabItem(ctx)
    end
    fl = (req == "folder") and ImGui.TabItemFlags_SetSelected or ImGui.TabItemFlags_None
    if ImGui.BeginTabItem(ctx, "Folder tags (" .. nfold .. ")###folder", nil, fl) then
      rt_remember_tab("folder")
      rt_tab_info(ctx, "folder")
      rt_draw_kind_tab(ctx, FS, "folder parent")
      ImGui.EndTabItem(ctx)
    end
    fl = (req == "overview") and ImGui.TabItemFlags_SetSelected or ImGui.TabItemFlags_None
    if ImGui.BeginTabItem(ctx, "Overview###overview", nil, fl) then -- custom.151
      rt_remember_tab("overview")
      rt_tab_info(ctx, "overview")
      rt_draw_overview_tab(ctx, FS)
      ImGui.EndTabItem(ctx)
    end
    fl = (req == "settings") and ImGui.TabItemFlags_SetSelected or ImGui.TabItemFlags_None
    if ImGui.BeginTabItem(ctx, "Settings###settings", nil, fl) then
      rt_remember_tab("settings")
      rt_draw_settings_tab(ctx, FS)
      ImGui.EndTabItem(ctx)
    end
    fl = (req == "syntax") and ImGui.TabItemFlags_SetSelected or ImGui.TabItemFlags_None
    if ImGui.BeginTabItem(ctx, "Syntax###syntax", nil, fl) then -- custom.125
      rt_remember_tab("syntax")
      rt_tab_info(ctx, "syntax")
      rt_draw_syntax_tab(ctx, FS)
      ImGui.EndTabItem(ctx)
    end
    ImGui.EndTabBar(ctx)
  end
end

------------------------------------------------------------ help window (custom.153)
-- Its own window, like the help of Lolol_Startup Actions: an Open PDF button, then the text of
-- docs/Lolol_Track Tags help.md shown with titled sections, bullets and tables (custom.155).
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
      elseif line:match("^%s*>") then -- custom.155: quoted note
        ImGui.Indent(ctx, indent)
        ImGui.PushStyleColor(ctx, ImGui.Col_Text, rt_rgba(RT_COL_DIM))
        ImGui.TextWrapped(ctx, rt_md_plain((line:gsub("^%s*>%s?", ""))))
        ImGui.PopStyleColor(ctx)
        ImGui.Unindent(ctx, indent)
      elseif line:match("^%s*|") then
        if not line:match("^%s*|[%s%-:|]+|%s*$") then -- not the |---| line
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

-- custom.155: version shown in the Help window, read once from the "@version" line of this file
-- (so the help files never need a version number)
local tt_header_version = nil
local function rt_header_version()
  if tt_header_version then return tt_header_version end
  tt_header_version = script.version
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

local function rt_draw_help_window(ctx, FS)
  local E = RuleEditor
  if not E.help_open then return end
  ImGui.SetNextWindowSize(ctx, FS * 38, FS * 42, ImGui.Cond_Appearing)
  ImGui.SetNextWindowSizeConstraints(ctx, FS * 24, FS * 16, 1e6, 1e6)
  local visible, open = ImGui.Begin(ctx, "Help##tt_help", true, ImGui.WindowFlags_NoCollapse)
  if visible then
    local ok, err = xpcall(function()
      local pdf = script.dir .. TT_HELP_BASE .. ".pdf"
      ImGui.BeginDisabled(ctx, not reaper.file_exists(pdf))
      if theme.button("Open PDF") then open_documentation() end
      ImGui.EndDisabled(ctx)
      ImGui.SameLine(ctx, 0, FS) -- custom.155
      ImGui.AlignTextToFramePadding(ctx)
      ImGui.TextColored(ctx, rt_rgba(RT_COL_DIM), "Lolol Track Tags " .. rt_header_version())
      if ImGui.BeginChild(ctx, "help_text", 0, 0, ImGui.ChildFlags_Borders) then
        local ok2, err2 = xpcall(rt_draw_help_content, debug.traceback, ctx, FS)
        ImGui.EndChild(ctx)
        if not ok2 then error(err2, 0) end
      end
    end, debug.traceback)
    ImGui.End(ctx)
    if not ok then
      reaper.ShowConsoleMsg("Lolol Track Tags: help window error\n" .. tostring(err) .. "\n\n")
      open = false
    end
  end
  if not open then E.help_open = false end
end

-- custom.153: position and size of the tags window kept by the script itself (ExtState), like
-- Lolol_Startup Actions, so they come back at every opening. Saved as soon as the mouse button is
-- released. When the window was docked, nothing is applied: ReaImGui puts it back in its docker.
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
  if E.geom_frames < 3 then return end -- position and docking are settled after the first frames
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

-- Called once per Track Tags loop.
function rule_editor_frame()
  local E = RuleEditor
  E.just_opened = false
  if not E.open or not E.ctx then return end
  rt_ensure_ctx() -- recreated if it was freed (a loop was skipped)
  local proj = reaper.EnumProjects(-1, "")
  if proj ~= E.proj then -- other project: its own rules, a fresh undo history
    E.proj, E.undo, E.sel_id, E.dirty_at, E.coalesce = proj, {}, nil, nil, nil
  end

  local ctx = E.ctx
  ImGui.PushFont(ctx, E.font, RT_FONT_SIZE)
  local FS = ImGui.GetFontSize(ctx)
  local n_pal = rt_push_reaper_palette(ctx) -- custom.144: colours of the REAPER theme
  theme.push(FS)
  -- custom.69: fully opaque window (ImGui's default background is slightly see-through)
  local n_opaque = 0
  for _, idx in ipairs({ ImGui.Col_WindowBg, ImGui.Col_ChildBg, ImGui.Col_PopupBg }) do
    local col = ImGui.GetStyleColor(ctx, idx)
    if idx == ImGui.Col_ChildBg and (col & 0xFF) == 0 then col = ImGui.GetStyleColor(ctx, ImGui.Col_WindowBg) end
    ImGui.PushStyleColor(ctx, idx, (col & ~0xFF) | 0xFF)
    n_opaque = n_opaque + 1
  end
  ImGui.SetNextWindowBgAlpha(ctx, 1.0)
  rt_geometry_before_begin(ctx, FS) -- custom.153: kept position and size, first frame only
  if E.grow_to then -- custom.125: Settings tab taller than the window
    ImGui.SetNextWindowSize(ctx, E.grow_to[1], E.grow_to[2], ImGui.Cond_Always)
    E.grow_to = nil
  end
  -- custom.153: minimum size = what the rows of the previous frame needed (see rt_need)
  ImGui.SetNextWindowSizeConstraints(ctx, math.max(FS * 30, E.need_last_w or 0),
                                     math.max(FS * 18, E.need_last_h or 0), 1e6, 1e6)
  local visible, open = ImGui.Begin(ctx, RT_TITLE, true, ImGui.WindowFlags_NoCollapse) -- custom.111 / 153
  if visible then
    E.win_w, E.win_h = ImGui.GetWindowSize(ctx) -- custom.125
    E.win_x, E.win_y = ImGui.GetWindowPos(ctx)
    E.docked = ImGui.IsWindowDocked(ctx)
    E.need_w, E.need_h = 0, 0 -- custom.153
    rt_geometry_after_begin(ctx) -- custom.153
    if ImGui.IsKeyChordPressed(ctx, ImGui.Mod_Ctrl | ImGui.Key_Z) and not rules_is_locked() then rt_undo() end
    local ok, err = pcall(rt_draw, ctx, FS)
    if not ok then
      if not E.draw_error_shown then
        reaper.ShowConsoleMsg("Lolol Track Tags: tags window drawing error: " .. tostring(err) .. "\n")
        E.draw_error_shown = true
      end
      ImGui.TextColored(ctx, 0xC2413BFF, "Drawing error: " .. tostring(err))
    end
    E.need_last_w, E.need_last_h = E.need_w, E.need_h -- custom.153
    ImGui.End(ctx) -- ONLY when Begin returned true
  end
  rt_draw_help_window(ctx, FS) -- custom.153
  ImGui.PopStyleColor(ctx, n_opaque) -- custom.69
  theme.pop()
  ImGui.PopStyleColor(ctx, n_pal) -- custom.144
  ImGui.PopFont(ctx)

  if E.dirty_at and reaper.time_precise() - E.dirty_at > RT_SAVE_DELAY then rt_save_now() end
  if not open or E.close_requested then
    E.close_requested = false
    rule_editor_close()
  end
end

------------------------------------------------------------
-- custom.27: if anything in the script fails, stop ONLY the script, cleanly:
-- unfreeze REAPER's display, restore track visibility as it was when the script
-- started, close the script window, and write the error to the console
-- (no blocking dialog). Transport and audio are never touched.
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
  process_pending_scroll() -- custom.63
  if handle_resize_grip() then
    -- custom.14: the grip owns the mouse; don't move the window or open menus.
    mouse.cap = 0
  else
  get_mouse_state() -- custom.152: picks GUI.active_element on a new press (custom.143)
  if GUI.active_element then
    if GUI.active_element.type ~= "edit box" and GUI.active_element.type ~= "main frame" and GUI.edit_box_has_focus then
      GUI.edit_box_has_focus = false
      Edit_boxes:set_toggle_state(false)
      Edit_boxes:remove_focus() -- custom.22: fully leave the search box (it stayed "focused" and broke Shift+click)
    end
    GUI.active_element:handle_mouse_events(GUI.active_element_index)
  end
  -- custom.17 (Linux): deferred focus return, after any context menu has closed.
  if GUI.pending_focus_arrange then
    GUI.pending_focus_arrange = false
    setCursorContext()
  end
  end -- custom.14

  local f_btns = GUI.elements.buttons.folder_type
  local s_btns = GUI.elements.buttons.selection_type

  curr_proj_id, curr_proj_file_name = EnumProjects(-1, "")
  proj_change_count = GetProjectStateChangeCount(curr_proj_id)

  -- if project tab has changed...
  if curr_proj_id ~= script.project_id then
    -- call "init" to create buttons from stored state for current project (if state exists)
    -- (last_last_proj_change_count is set to proj_change_count in "init" -function)
    exit()
    init()
    on_track_list_change(last_action)
  -- If project tab hasn't changed but RPP-file has changed...
  elseif curr_proj_id == script.project_id and curr_proj_file_name ~= script.project_filename then
    -- custom.28: a project was opened in the same tab (REAPER startup, File > Open,
    -- Save As...). Before, the script quit here, so it never survived REAPER's startup.
    -- Now it reloads the tags of the newly opened project and keeps running.
    -- (Buttons are NOT stored here, so the new project's tags are never overwritten.)
    Tracks:restore_initial_visibility_states()
    gfx.quit()
    init()
    reaper.defer(mainloop)
    return
  end

  if proj_change_count ~= last_proj_change_count then
    if reaper.CountTracks(0) == 0 then -- New empty project probably created
      -- custom.29: rule tags are kept (they will catch the tracks created later)
      local keep = {}
      for _, b in ipairs(GUI.elements.buttons.selection_type or {}) do
        if b.type == "rule" and not b.removed then keep[#keep+1] = b end
      end
      GUI.elements.buttons = {folder_type = {}, selection_type = keep}
    end

    local last_action = reaper.Undo_CanUndo2(0)
    -- try to catch changes in track list
    if last_action ~= nil then
      if last_action:lower():find("color") then
        update_buttons_color()
      elseif (last_action:lower():find("track") or
        last_action:lower():find("tracks")) and not last_action:lower():find("select") then
        on_track_list_change(last_action)
      end
    else
    end
    last_proj_change_count = proj_change_count
    -- custom.146: tags replaced behind the script's back (project template opened in the same
    -- untitled tab, Revert...): reload them instead of writing the old ones over them
    local _, now_tags = reaper.GetProjExtState(0, TT_PROJ_SECTION, "tags")
    if TT_LAST_TAGS ~= nil and now_tags ~= TT_LAST_TAGS then
      restore_button_states(EnumProjects(-1, ""))
      update_button_positions()
    end
    -- custom.29: rule tags follow every project change (new / renamed / moved
    -- tracks), whatever the language of the undo point name.
    -- custom.142: at most 4 times a second (custom.150: 2 times) (moving a fader changes the project at every frame,
    -- and each refresh checks every track against every rule)
    GUI.rules_pending = true
  end
  if GUI.rules_pending and reaper.time_precise() - (GUI.rules_last or 0) >= 0.5 then -- custom.150: 2 / s
    GUI.rules_pending, GUI.rules_last = false, reaper.time_precise()
    rule_tags_on_project_change()
  end

  if GUI.drag then
    _, GUI.x, GUI.y, GUI.w, GUI.h = gfx.dock(-1,0,0,0,0)
    local x, y, w, h = GUI.x, GUI.y, GUI.w, GUI.h
    if script.os == "OSX32" or script.os == "OSX64" then
      y = screen_bottom-h-y-GUI.reaper_titlebar_h -- reaper's title bar height on macOS is 22 pixels?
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

  if not main_menu.show_only_tagged_tracks then -- if bypassed
    gfx.set(0.1,0.1,0.1,0.4)
    gfx.rect(0,0,gfx.w, gfx.h)
  end
  draw_resize_grip() -- custom.14

  char = gfx.getchar()
  -- Searchbox
  if char > 0 then
    local sb = GUI.elements.edit_boxes[1]
    if sb.toggle_state and sb.is_focused then
      GUI.elements.edit_boxes[1]:onchar(char)
    end
  end

  -- GUI is resized?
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

  if char == 32 and not GUI.edit_box_has_focus then reaper.Main_OnCommand(40044, 0) end -- play/stop
  -- custom.94: no Ctrl+Z / Ctrl+Shift+Z: they are REAPER's own undo keys (and REAPER catches them
  -- when docked). Undo / Redo of the tags are in the main menu only.
  rule_editor_frame() -- custom.29: rule editor window (only when open)
  if char == -1 or main_menu.quit then rules_flush() end -- custom.32
  if char~=-1 and not main_menu.quit then reaper.defer(mainloop) end
  gfx.update()
end

------------------------------------------------------------
function remove_obsolete_buttons()
  local removed_btns_count = 0
  -- Remove "empty" folder_type buttons
  local t = GUI.elements.buttons.folder_type
  local j, n = 1, #t
  for index=1, n do
    local btn = t[index]
    if #btn.tracks > 0 or btn.type == "separator" then
      -- Move i's kept value to j's position, if it's not already there.
      if index ~= j then
        t[j] = t[index]
        t[index] = nil
      end
      j = j + 1; -- Increment position of where we'll place the next kept value.
    else
      t[index] = nil
      removed_btns_count = removed_btns_count + 1
    end
  end

  -- Remove "empty" selection_type buttons
  -- custom.29: a rule tag stays even with no matching track (until removed by the user)
  local t = GUI.elements.buttons.selection_type
  local j, n = 1, #t
  for index=1, n do
    local btn = t[index]
    if (#btn.tracks > 0 or btn.type == "separator" or btn.type == "rule") and not btn.removed then
      -- Move i's kept value to j's position, if it's not already there.
      if (index ~= j) then
        t[j] = t[index]
        t[index] = nil
      end
      j = j + 1; -- Increment position of where we'll place the next kept value.
    else
      t[index] = nil
      removed_btns_count = removed_btns_count + 1
    end
  end
  -- custom.36: no tag left -> the separators left over are removed too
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
  -- custom.140: display settings are the user's (global): saving them no longer marks the project
  -- as modified ("*" in its tab, "save changes?" when closing). The project only keeps the ALL
  -- state, without a dirty flag. A project that was just closed is skipped silently.
  local pk = pickle(script_state)
  tt_store_global_state(pk) -- custom.126
  if reaper.ValidatePtr(script.project_id, "ReaProject*") then
    local _, old = reaper.GetProjExtState(script.project_id, TT_PROJ_SECTION, "script state")
    if not tt_same_data(old, script_state) then
      reaper.SetProjExtState(script.project_id, TT_PROJ_SECTION, "script state", pk)
    end
  end
  gfx.quit()
  Tracks:restore_initial_visibility_states()
end

------------------------------------------------------------
function store_state(proj_id)
  proj_id = proj_id or EnumProjects(-1, "")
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
  -- custom.140: display settings are the user's (global): saving them no longer marks the project
  -- as modified ("*" in its tab, "save changes?" when closing). The project only keeps the ALL
  -- state, without a dirty flag. A project that was just closed is skipped silently.
  local pk = pickle(script_state)
  tt_store_global_state(pk) -- custom.126
  if reaper.ValidatePtr(script.project_id, "ReaProject*") then
    local _, old = reaper.GetProjExtState(script.project_id, TT_PROJ_SECTION, "script state")
    if not tt_same_data(old, script_state) then
      reaper.SetProjExtState(script.project_id, TT_PROJ_SECTION, "script state", pk)
    end
  end
end

------------------------------------------------------------
function store_btns(proj_id)
  -- custom.141: the project keeps its tags in ONE record, in the same format as the configuration
  -- files and the undo steps (config_build_data): one entry per tag, whatever its kind (rule,
  -- selection, folder, separator), with its state. The display settings are not in it (global).
  -- Written, and the project marked as modified, only when the tags really changed.
  proj_id = proj_id or EnumProjects(-1, "")
  if not reaper.ValidatePtr(proj_id, "ReaProject*") then return end
  local data = config_build_data(true)
  data.main_menu, data.properties = nil, nil
  data.kind = "Track Tags project"
  local _, old = reaper.GetProjExtState(proj_id, TT_PROJ_SECTION, "tags")
  if not tt_same_data(old, data) then
    local pk = pickle(data)
    reaper.SetProjExtState(proj_id, TT_PROJ_SECTION, "tags", pk)
    reaper.MarkProjectDirty(proj_id)
    TT_LAST_TAGS = pk -- custom.146
  else
    TT_LAST_TAGS = old
  end
end

------------------------------------------------------------
function restore_button_states(proj_id)
  -- custom.141: one record per tag (see store_btns), read back with config_apply_data.
  -- Data of the versions before custom.141 is not read (decided: start again from scratch).
  proj_id = proj_id or EnumProjects(-1, "")
  GUI.elements.buttons = { folder_type = {}, selection_type = {} }
  GUI.manual_order = {}
  local _, pk = reaper.GetProjExtState(proj_id, TT_PROJ_SECTION, "tags")
  TT_LAST_TAGS = pk -- custom.146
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
  return n
end

------------------------------------------------------------

-- custom.144: every extension the script needs is checked first, with a clear message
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
  -- custom.27: init is protected too.
  local ok, err = xpcall(init, debug.traceback)
  if ok then
    mainloop()
  else
    on_script_error(err)
  end
end
