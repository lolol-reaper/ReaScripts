-- @noindex
----------------------------------------------------------------------------- modals
local function open_modal(m) S.modal = m end

local HELP_PDF = SCRIPT_DIR .. "/docs/Lolol_Startup Actions help.pdf"

local function name_is_valid(name, except)
  -- the name is also the file name in presets/
  if name:match("^%s*$") or name:find('[%[%]\r\n\\/:%*%?"<>|]') or name:match("^%.") or name:match("[%. ]$") then
    return false, 'Empty name, or one of these in the name: [ ] \\ / : * ? " < > |'
  end
  for _, p in ipairs(S.D.profiles) do
    if p.name:lower() == name:lower() and p.name ~= except then return false, "This name already exists" end
  end
  return true
end

local function draw_modal(FS)
  local m = S.modal
  if not m then return end
  local title = ({ new = "New preset", rename = "Rename preset", duplicate = "Duplicate preset",
                   delete = "Delete preset", info = "Lolol Startup Actions", import_done = "Import",
                   remove = "Remove from __startup.lua", clear_sws = "Clear SWS global startup action" })[m.kind]
  local id = title .. "##modal"
  if not ImGui.IsPopupOpen(ctx, id) then ImGui.OpenPopup(ctx, id) end
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowPadding, FS * 1.2, FS * 1.2)
  local visible = ImGui.BeginPopupModal(ctx, id, nil, ImGui.WindowFlags_AlwaysAutoResize)
  ImGui.PopStyleVar(ctx)
  if not visible then return end
  local done = false
  local BW = FS * 7

  if m.kind == "new" or m.kind == "rename" or m.kind == "duplicate" then
    if m.buf == nil then
      m.buf = (m.kind == "rename") and S.cur or (m.kind == "duplicate" and (S.cur .. " copy") or "")
      m.focus = true
    end
    ImGui.Text(ctx, "Preset name:")
    if m.focus then ImGui.SetKeyboardFocusHere(ctx) m.focus = nil end
    ImGui.SetNextItemWidth(ctx, FS * 20)
    _, m.buf = ImGui.InputText(ctx, "##pname", m.buf)
    local enter = ImGui.IsItemDeactivatedAfterEdit(ctx) and ImGui.IsKeyPressed(ctx, ImGui.Key_Enter)
    local ok, why = name_is_valid(m.buf, m.kind == "rename" and S.cur or nil)
    if not ok and m.buf ~= "" then ImGui.TextColored(ctx, rgba(COL_WARN), why) end
    ImGui.Spacing(ctx)
    ImGui.BeginDisabled(ctx, not ok)
    if ImGui.Button(ctx, "OK##pn", BW, 0) or (enter and ok) then
      push_undo()
      if m.kind == "new" then
        S.D.profiles[#S.D.profiles + 1] = { name = m.buf, arrange = {}, midi = {} }
      elseif m.kind == "duplicate" then
        local c = deep_copy(cur_profile())
        c.name = m.buf
        for _, key in ipairs({ "arrange", "midi" }) do
          for _, e in ipairs(c[key]) do e.uid = new_uid() end
        end
        S.D.profiles[#S.D.profiles + 1] = c
      else
        local p = cur_profile()
        if startup_profile_name() == p.name then set_startup_profile_name(m.buf) end
        p.name = m.buf
      end
      S.cur = m.buf
      commit()
      done = true
    end
    ImGui.EndDisabled(ctx)
    ImGui.SameLine(ctx)
    if ImGui.Button(ctx, "Cancel##pn", BW, 0) then done = true end

  elseif m.kind == "delete" then
    ImGui.Text(ctx, 'Delete the preset "' .. S.cur .. '" and its lists?')
    if startup_profile_name() == S.cur then
      ImGui.TextColored(ctx, rgba(COL_WARN), "It is the startup preset of this computer: nothing will run at startup.")
    end
    ImGui.TextColored(ctx, rgba(COL_DIM), "Undo can bring it back.")
    ImGui.Spacing(ctx)
    if ImGui.Button(ctx, "Delete##pd", BW, 0) then
      push_undo()
      local _, i = cur_profile()
      if startup_profile_name() == S.cur then set_startup_profile_name("") end
      table.remove(S.D.profiles, i)
      S.cur = S.D.profiles[math.max(1, i - 1)].name
      commit()
      done = true
    end
    ImGui.SameLine(ctx)
    if ImGui.Button(ctx, "Cancel##pd", BW, 0) then done = true end

  elseif m.kind == "info" then
    -- short message after Add to / Remove from __startup.lua
    ImGui.Text(ctx, m.text)
    ImGui.Spacing(ctx)
    if ImGui.Button(ctx, "OK##info", BW, 0) then done = true end

  elseif m.kind == "remove" then
    -- one-line confirmation: presets no longer run at startup afterwards
    ImGui.Text(ctx, "Remove from __startup.lua? Your presets will no longer run when REAPER starts.")
    ImGui.Spacing(ctx)
    if ImGui.Button(ctx, "Remove##rm", BW, 0) then
      local ok, why = remove_startup_block()
      refresh_status()
      m.next = { kind = "info", text = ok and "Removed." or why }
      done = true
    end
    ImGui.SameLine(ctx)
    if ImGui.Button(ctx, "Cancel##rm", BW, 0) then done = true end

  elseif m.kind == "import_done" then
    -- names of the actions added by an import, one per line
    if m.total == 0 then
      ImGui.Text(ctx, "Nothing added: every action was already in the list.")
    else
      ImGui.Text(ctx, ("%d action(s) added to the preset \"%s\":"):format(m.total, m.profile))
      local lines = 0
      for _, g in ipairs(m.groups) do lines = lines + #g.names + 1 end
      local h = math.min(lines, 16) * ImGui.GetTextLineHeightWithSpacing(ctx) + FS * 0.8
      if ImGui.BeginChild(ctx, "import_names", FS * 34, h, ImGui.ChildFlags_Borders) then
        for _, g in ipairs(m.groups) do
          if #g.names > 0 then
            ImGui.TextColored(ctx, rgba(COL_DIM), g.title .. " tab")
            for _, name in ipairs(g.names) do ImGui.Text(ctx, name) end
          end
        end
        ImGui.EndChild(ctx)
      end
      ImGui.TextColored(ctx, rgba(COL_DIM), 'Their comment is "' .. IMPORT_COMMENT .. '".')
    end
    if m.skipped > 0 then
      ImGui.TextColored(ctx, rgba(COL_DIM), m.skipped .. " already in the list (not added again).")
    end
    ImGui.Spacing(ctx)
    if ImGui.Button(ctx, "OK##imd", BW, 0) then done = true end

  elseif m.kind == "clear_sws" then
    local sws = S.status.sws
    ImGui.Text(ctx, "Run the action \"" .. SWS_CLEAR_NAME .. "\"?")
    if sws then ImGui.TextColored(ctx, rgba(COL_DIM), "Current SWS global startup action: " .. sws.name) end
    ImGui.TextColored(ctx, rgba(COL_DIM), "SWS will no longer run anything when REAPER starts. Your presets are not affected.")
    ImGui.TextColored(ctx, rgba(COL_DIM), "The current action is kept: the Restore button in Settings can set it back.")
    ImGui.Spacing(ctx)
    if ImGui.Button(ctx, "Clear##cs", BW, 0) then
      local cmd = sws_clear_cmd()
      if cmd then
        if sws then -- kept, so it can be restored
          reaper.SetExtState(EXT, "sws_prev_id", sws.id, true)
          reaper.SetExtState(EXT, "sws_prev_name", sws.name, true)
        end
        reaper.Main_OnCommandEx(cmd, 0, 0)
        toast("SWS global startup action cleared (kept for Restore)")
      end
      refresh_status()
      done = true
    end
    ImGui.SameLine(ctx)
    if ImGui.Button(ctx, "Cancel##cs", BW, 0) then done = true end

  end

  if done then
    ImGui.CloseCurrentPopup(ctx)
    S.modal = m.next -- a modal can open a short message after it (nil: none)
  end
  ImGui.EndPopup(ctx)
end

----------------------------------------------------------------------------- window parts
local function draw_profile_bar(FS)
  UI.section("Preset")
  ImGui.SetNextItemWidth(ctx, FS * 14)
  if ImGui.BeginCombo(ctx, "##profile", S.cur or "") then
    for _, p in ipairs(S.D.profiles) do
      local label = p.name
      if p.name == startup_profile_name() then label = label .. "   (startup)" end
      if ImGui.Selectable(ctx, label .. "##p" .. p.name, p.name == S.cur) then S.cur = p.name end
    end
    ImGui.EndCombo(ctx)
  end
  ImGui.SameLine(ctx)
  if UI.plus_button("newpreset", "Preset", FS * 6) then open_modal({ kind = "new" }) end
  ImGui.SameLine(ctx)
  if ImGui.Button(ctx, "Duplicate", FS * 6, 0) then open_modal({ kind = "duplicate" }) end
  ImGui.SameLine(ctx)
  if ImGui.Button(ctx, "Rename", FS * 6, 0) then open_modal({ kind = "rename" }) end
  ImGui.SameLine(ctx)
  ImGui.BeginDisabled(ctx, #S.D.profiles <= 1)
  if ImGui.Button(ctx, "Delete##profile", FS * 6, 0) then open_modal({ kind = "delete" }) end
  NEED.row()
  ImGui.EndDisabled(ctx)

  local is_startup = startup_profile_name() == S.cur
  local rv, v = UI.checkbox("##startup", is_startup, "Run this preset when REAPER starts on this computer")
  if rv then set_startup_profile_name(v and S.cur or "") end
  ImGui.Spacing(ctx)
end

local function draw_tab_selector(FS)
  local picked = UI.segmented("tab", {
    { value = "arrange", label = "Arrange", tip = "Run when REAPER starts" },
    { value = "midi",    label = "Midi",    tip = "Run when a MIDI editor first opens" },
    { value = "startup", label = "Reaper native startup", tip = "What REAPER's own startup file (__startup.lua) runs" },
    { value = "settings", label = "Settings", tip = "Add to / remove from __startup.lua, SWS startup action" },
  }, S.tab)
  NEED.row()
  if picked and picked ~= S.tab then S.tab, S.picked = picked, nil end
end

local function draw_add_bar(FS)
  local icon = ImGui.GetFrameHeight(ctx)
  local sx = ImGui.GetStyleVar(ctx, ImGui.StyleVar_ItemSpacing)
  local fw = ImGui.GetContentRegionAvail(ctx) - icon - sx
  local x0 = ImGui.GetCursorPosX(ctx)
  local can_overlap = has("SetNextItemAllowOverlap") ~= nil
  if can_overlap then ImGui.SetNextItemAllowOverlap(ctx) end
  ImGui.SetNextItemWidth(ctx, can_overlap and fw or (fw - icon - sx))
  local hint = S.tab == "midi" and "Search a MIDI editor action, or paste an ID" or "Search an action, or paste an ID"
  _, S.search = ImGui.InputTextWithHint(ctx, "##search", hint, S.search)
  local enter = (ImGui.IsItemFocused(ctx) or ImGui.IsItemDeactivated(ctx)) and (ImGui.IsKeyPressed(ctx, ImGui.Key_Enter) or ImGui.IsKeyPressed(ctx, ImGui.Key_KeypadEnter))
  if ImGui.IsItemDeactivated(ctx) and ImGui.IsKeyPressed(ctx, ImGui.Key_Escape) then S.search = "" end

  -- clear button, inside the end of the field
  if S.search ~= "" then
    if can_overlap then
      ImGui.SameLine(ctx, x0 + fw - icon, 0)
      ImGui.PushStyleColor(ctx, ImGui.Col_Button, 0)
    else
      ImGui.SameLine(ctx, 0, sx)
    end
    if ImGui.Button(ctx, "\u{2715}##clear", icon, icon) then S.search = "" end
    if can_overlap then ImGui.PopStyleColor(ctx) end
    tooltip("Clear")
  end

  ImGui.SameLine(ctx, x0 + fw + sx, 0)
  -- what + (or Enter) adds: the action picked in the list (its name fills the field), or a pasted ID
  local picked = S.picked and S.picked.name == S.search and S.picked or nil
  local raw = S.search:match("^%s*(_[%w_&%.%-]+)%s*$") or S.search:match("^%s*(%d+)%s*$")
  if raw and cmd_of(raw) == 0 then raw = nil end
  local can_add = picked ~= nil or raw ~= nil
  ImGui.BeginDisabled(ctx, not can_add)
  local plus = UI.icon_button("+##addid", 1.5)
  ImGui.EndDisabled(ctx)
  tooltip("Add the action (or press Enter)")
  if (plus or enter) and can_add then
    if picked then add_action(picked.id, picked.name) else add_action(raw) end
    S.search, S.picked = "", nil
  end

  if S.search:match("%S") and not picked then
    local res = search_results()
    local lines = math.min(8, math.max(1, #res))
    local h = lines * ImGui.GetTextLineHeightWithSpacing(ctx) + FS * 0.6
    if ImGui.BeginChild(ctx, "results", 0, h, ImGui.ChildFlags_Borders) then
      if #res == 0 then ImGui.TextColored(ctx, rgba(COL_DIM), "No action found") end
      for i, a in ipairs(res) do
        if ImGui.Selectable(ctx, a.name .. "##r" .. i, false) then
          S.search, S.picked = a.name, a -- fills the field; + or Enter adds it
        end
        tooltip(a.id .. "\nClick: put it in the field, then + or Enter to add")
      end
      ImGui.EndChild(ctx)
    end
  end
end

-- Text cell for a comment: typed text is kept aside while editing, then saved (with undo)
-- when the field is left. Returns a function to run after the table, or nil.
local function comment_cell(key, current, store)
  ImGui.SetNextItemWidth(ctx, -1)
  local buf = S.cbuf[key] or current or ""
  _, buf = ImGui.InputText(ctx, "##comment", buf)
  local job
  if ImGui.IsItemDeactivatedAfterEdit(ctx) then
    local text = buf
    job = function() push_undo() store(text) commit() end
    S.cbuf[key] = nil
  elseif ImGui.IsItemActive(ctx) then
    S.cbuf[key] = buf
  else
    S.cbuf[key] = nil
  end
  return job
end

-- Unticked rows are greyed: the whole line is drawn with this opacity (Settings > Interface)
local function push_greyed(on)
  if on then return false end
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_Alpha, S.grey_alpha)
  return true
end

local function draw_table(FS, height)
  local list = cur_list()
  UI.push_table_rows(FS)
  if not ImGui.BeginTable(ctx, "actions", 5, table_flags(), 0, height) then UI.pop_table_rows() return end
  local FIX, STRETCH = ImGui.TableColumnFlags_WidthFixed, ImGui.TableColumnFlags_WidthStretch
  local numw = ImGui.CalcTextSize(ctx, tostring(math.max(99, #list)))
  LAYOUT.setup_columns("actions", FS, {
    { "#", FIX, FS * 1.2 + numw + 6 }, { "On", FIX, FS * 2.4 }, { "Action", STRETCH, 1.6 },
    { "ID", STRETCH, 0.7 }, { "Comment", STRETCH, 1.0 },
  })
  ImGui.TableSetupScrollFreeze(ctx, 0, 1)
  UI.headers_row("actions", { "#", "On", "Action", "ID", "Comment" })
  local _, body_top = ImGui.GetCursorScreenPos(ctx)

  local pending
  for i, e in ipairs(list) do
    ImGui.PushID(ctx, e.uid)
    ImGui.TableNextRow(ctx)
    local greyed = push_greyed(e.on)

    -- right-click anywhere on the row opens its menu (the row joins the selection)
    local function row_menu_trigger()
      if ImGui.IsItemHovered(ctx) and ImGui.IsMouseClicked(ctx, ImGui.MouseButton_Right) then
        touch_row(e.uid)
        ImGui.OpenPopup(ctx, "rowmenu")
      end
    end
    local function drop_target()
      if ImGui.BeginDragDropTarget(ctx) then
        local rv, payload = ImGui.AcceptDragDropPayload(ctx, DND_TYPE)
        if rv then
          local from, to = tonumber(payload), e.uid
          pending = function() move_rows(from, to) end
        end
        ImGui.EndDragDropTarget(ctx)
      end
    end

    -- grip: drag to move (with the other selected rows), click to select
    ImGui.TableSetColumnIndex(ctx, 0)
    local _, top = ImGui.GetCursorScreenPos(ctx)
    if draw_grip("##grip", i, numw) then click_select(ctx, e.uid) end
    if ImGui.BeginDragDropSource(ctx, ImGui.DragDropFlags_None) then
      ImGui.SetDragDropPayload(ctx, DND_TYPE, tostring(e.uid))
      local n = is_selected(e.uid) and #selected_rows() or 1
      ImGui.Text(ctx, n > 1 and (n .. " rows") or (i .. "   " .. (e.name ~= "" and e.name or e.id)))
      ImGui.EndDragDropSource(ctx)
    end
    drop_target()
    row_menu_trigger()
    if ImGui.IsItemHovered(ctx) and not ImGui.IsMouseDragging(ctx, ImGui.MouseButton_Left) then
      ImGui.SetTooltip(ctx, "Drag: move  \u{00B7}  Click: select (Ctrl / Shift: several)  \u{00B7}  Right-click: menu")
    end

    -- on / off (every selected row when this one is selected)
    ImGui.TableSetColumnIndex(ctx, 1)
    local rv, on = UI.checkbox("##on", e.on, nil, true)
    if rv then
      local rows = targets(e.uid)
      pending = function() set_rows_on(rows, on) end
    end
    drop_target()
    row_menu_trigger()

    -- action name
    ImGui.TableSetColumnIndex(ctx, 2)
    local label = e.missing and "Action not found" or (e.name ~= "" and e.name or e.id)
    if e.missing then ImGui.PushStyleColor(ctx, ImGui.Col_Text, rgba(COL_WARN)) end
    if ImGui.Selectable(ctx, label .. "##name", false, ImGui.SelectableFlags_None, 0, ImGui.GetFrameHeight(ctx)) then
      click_select(ctx, e.uid)
    end
    if e.missing then ImGui.PopStyleColor(ctx) end
    drop_target()
    row_menu_trigger()

    -- ID
    ImGui.TableSetColumnIndex(ctx, 3)
    ImGui.PushStyleColor(ctx, ImGui.Col_Text, rgba(COL_DIM))
    if ImGui.Selectable(ctx, e.id .. "##id", false, ImGui.SelectableFlags_None, 0, ImGui.GetFrameHeight(ctx)) then
      click_select(ctx, e.uid)
    end
    ImGui.PopStyleColor(ctx)
    drop_target()
    row_menu_trigger()

    -- comment
    ImGui.TableSetColumnIndex(ctx, 4)
    local job = comment_cell(e.uid, e.comment, function(text) e.comment = text end)
    if ImGui.IsItemActivated(ctx) then touch_row(e.uid) end
    if job then pending = job end
    drop_target()
    row_menu_trigger()

    if greyed then ImGui.PopStyleVar(ctx) end

    if ImGui.BeginPopup(ctx, "rowmenu") then
      local rows = targets(e.uid)
      ImGui.TextColored(ctx, rgba(COL_DIM), #rows > 1 and (#rows .. " rows selected") or label)
      ImGui.Separator(ctx)
      local can_run = #rows == 1 and not e.missing and (S.tab == "arrange" or reaper.MIDIEditor_GetActive() ~= nil)
      if ImGui.MenuItem(ctx, "Run now", nil, false, can_run) then
        if S.tab == "midi" then reaper.MIDIEditor_OnCommand(reaper.MIDIEditor_GetActive(), cmd_of(e.id))
        else reaper.Main_OnCommandEx(cmd_of(e.id), 0, 0) end
      end
      local names, ids = {}, {}
      for _, r in ipairs(rows) do
        if r.name ~= "" then names[#names + 1] = r.name end
        ids[#ids + 1] = r.id
      end
      if ImGui.MenuItem(ctx, "Copy action name", nil, false, #names > 0) then
        ImGui.SetClipboardText(ctx, table.concat(names, "\n")) toast(#names > 1 and "Names copied" or "Name copied")
      end
      if ImGui.MenuItem(ctx, "Copy ID") then
        ImGui.SetClipboardText(ctx, table.concat(ids, "\n")) toast(#ids > 1 and "IDs copied" or "ID copied")
      end
      ImGui.Separator(ctx)
      if ImGui.MenuItem(ctx, #rows > 1 and ("Remove " .. #rows .. " rows") or "Remove", "Del") then
        pending = function() remove_rows(rows) end
      end
      ImGui.EndPopup(ctx)
    end
    if is_selected(e.uid) then draw_row_frame(top, body_top) end
    ImGui.PopID(ctx)
  end
  if #list == 0 then
    ImGui.TableNextRow(ctx)
    ImGui.TableSetColumnIndex(ctx, 2)
    ImGui.TextColored(ctx, rgba(COL_DIM), "No action yet: search one above.")
  end
  ImGui.EndTable(ctx)
  UI.pop_table_rows()
  if pending then pending() end
end

local function draw_startup_table(FS, height)
  local folder = RES .. "/Scripts"
  ImGui.AlignTextToFramePadding(ctx)
  ImGui.Text(ctx, "REAPER's startup file for scripts is __startup.lua, in: " .. native_path(folder))
  ImGui.SameLine(ctx)
  if ImGui.Button(ctx, "Open folder##sf", 0, 0) then open_folder(folder) end
  ImGui.TextColored(ctx, rgba(COL_DIM), "This file contains the actions added by the scripts themselves. Change them with each script's own option.")
  height = height - ImGui.GetFrameHeightWithSpacing(ctx)
  local st = S.status
  if not st.startup_exists then
    ImGui.TextColored(ctx, rgba(COL_DIM), "There is no Scripts/__startup.lua on this computer.")
    return
  end
  local h = height - ImGui.GetTextLineHeightWithSpacing(ctx)
  UI.push_table_rows(FS)
  if not ImGui.BeginTable(ctx, "startup_lua", 4, table_flags(), 0, h) then UI.pop_table_rows() return end
  local FIX, STRETCH = ImGui.TableColumnFlags_WidthFixed, ImGui.TableColumnFlags_WidthStretch
  LAYOUT.setup_columns("startup_lua", FS, {
    { "#", FIX, FS * 3 }, { "Action", STRETCH, 1.6 }, { "ID", STRETCH, 0.7 }, { "Comment", STRETCH, 1.0 },
  })
  ImGui.TableSetupScrollFreeze(ctx, 0, 1)
  UI.headers_row("startup_lua", { "#", "Action", "ID", "Comment" })
  S.D.startup_comments = S.D.startup_comments or {}
  local pending
  for i, e in ipairs(st.entries) do
    ImGui.PushID(ctx, "st" .. i)
    ImGui.TableNextRow(ctx, ImGui.TableRowFlags_None, ImGui.GetFrameHeight(ctx))
    -- right-click on the number or the name: copy menu (read-only list: nothing to change)
    local function menu_trigger()
      if ImGui.IsItemHovered(ctx) and ImGui.IsMouseClicked(ctx, ImGui.MouseButton_Right) then
        ImGui.OpenPopup(ctx, "strowmenu")
      end
    end
    -- this script's own block, registered: the whole row in bright green
    if e.own then ImGui.PushStyleColor(ctx, ImGui.Col_Text, 0x7CE38AFF) end
    ImGui.TableSetColumnIndex(ctx, 0)
    ImGui.AlignTextToFramePadding(ctx)
    ImGui.Text(ctx, tostring(i))
    menu_trigger()
    ImGui.TableSetColumnIndex(ctx, 1)
    local label = e.ok and e.name or "Action not found"
    ImGui.PushStyleColor(ctx, ImGui.Col_Text, e.own and 0x7CE38AFF or (e.ok and rgba(COL_DIM) or rgba(COL_WARN)))
    ImGui.Selectable(ctx, label .. "##stname", false, ImGui.SelectableFlags_None, 0, ImGui.GetFrameHeight(ctx))
    ImGui.PopStyleColor(ctx)
    menu_trigger()
    ImGui.TableSetColumnIndex(ctx, 2)
    ImGui.PushStyleColor(ctx, ImGui.Col_Text, e.own and 0x7CE38AFF or rgba(COL_DIM))
    ImGui.Selectable(ctx, (e.id or e.kind or "") .. "##stid", false, ImGui.SelectableFlags_None, 0, ImGui.GetFrameHeight(ctx))
    ImGui.PopStyleColor(ctx)
    menu_trigger()
    ImGui.TableSetColumnIndex(ctx, 3)
    if e.key then
      local key = e.key
      local job = comment_cell("st:" .. key, S.D.startup_comments[key],
                               function(text) S.D.startup_comments[key] = text end)
      if job then pending = job end
    end
    if e.own then ImGui.PopStyleColor(ctx) end
    if ImGui.BeginPopup(ctx, "strowmenu") then
      ImGui.TextColored(ctx, rgba(COL_DIM), e.name)
      ImGui.Separator(ctx)
      if ImGui.MenuItem(ctx, "Copy action name", nil, false, e.ok) then
        ImGui.SetClipboardText(ctx, e.name) toast("Name copied")
      end
      if ImGui.MenuItem(ctx, "Copy ID", nil, false, e.id ~= nil) then
        ImGui.SetClipboardText(ctx, e.id) toast("ID copied")
      end
      ImGui.EndPopup(ctx)
    end
    ImGui.PopID(ctx)
  end
  ImGui.EndTable(ctx)
  UI.pop_table_rows()
  if pending then pending() end
end

local function draw_action_bar(FS)
  local startx = ImGui.GetCursorPosX(ctx)
  local availw = ImGui.GetContentRegionAvail(ctx)
  ImGui.BeginDisabled(ctx, #S.undo == 0)
  if ImGui.Button(ctx, "Undo", FS * 4, 0) then do_undo() end
  ImGui.EndDisabled(ctx)
  tooltip("Undo the last change (Ctrl+Z)")
  ImGui.SameLine(ctx)
  ImGui.BeginDisabled(ctx, #S.redo == 0)
  if ImGui.Button(ctx, "Redo", FS * 4, 0) then do_redo() end
  ImGui.EndDisabled(ctx)
  tooltip("Redo (Ctrl+Shift+Z or Ctrl+Y)")

  local wclose, whelp, gap = FS * 6.5, FS * 4.5, FS * 0.4
  local pad = ImGui.GetStyleVar(ctx, ImGui.StyleVar_WindowPadding)
  NEED.width(pad * 2 + FS * 8.5 + FS * 1.5 + whelp + gap + wclose)
  if S.toast and reaper.time_precise() - S.toast_at < 3 then
    local tw = ImGui.CalcTextSize(ctx, S.toast)
    ImGui.SameLine(ctx, math.max(FS * 10.5, startx + availw - wclose - gap - whelp - FS - tw))
    ImGui.AlignTextToFramePadding(ctx)
    ImGui.TextColored(ctx, rgba(COL_DIM), S.toast)
  end
  ImGui.SameLine(ctx, startx + availw - wclose - gap - whelp)
  if ImGui.Button(ctx, "Help", whelp, 0) then S.help_open = true end
  ImGui.SameLine(ctx, 0, gap)
  if ImGui.Button(ctx, "Close", wclose, 0) then S.close = true end
end

local draw_settings_startup, draw_settings_sws, draw_settings_import, draw_settings_interface

-- Room taken on the right of a framed part (its padding and the scrollbar of the tab)
local function CARD_PAD(FS) return FS * 0.9 + ImGui.GetStyleVar(ctx, ImGui.StyleVar_ScrollbarSize) end

-- A framed part of the Settings tab; body() draws its content
local CHILD_AUTO_Y = nil
local function card(id, title, FS, body)
  if CHILD_AUTO_Y == nil then CHILD_AUTO_Y = has("ChildFlags_AutoResizeY") or false end
  local flags = ImGui.ChildFlags_Borders | (CHILD_AUTO_Y or 0)
  ImGui.PushStyleColor(ctx, ImGui.Col_ChildBg, ImGui.GetStyleColor(ctx, ImGui.Col_TableRowBgAlt) | 0xFF)
  ImGui.PushStyleColor(ctx, ImGui.Col_Border, with_alpha(ImGui.GetStyleColor(ctx, ImGui.Col_Border), 1.0))
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowPadding, FS * 0.9, FS * 0.7)
  local h = CHILD_AUTO_Y and 0 or FS * 14
  local open = ImGui.BeginChild(ctx, id, 0, h, flags)
  ImGui.PopStyleVar(ctx)
  ImGui.PopStyleColor(ctx, 2)
  if open then
    UI.section(title)
    body()
    ImGui.EndChild(ctx)
  end
  ImGui.Spacing(ctx)
  ImGui.Spacing(ctx)
end

local function draw_settings(FS)
  card("card_startup", "REAPER startup", FS, function() draw_settings_startup(FS) end)
  card("card_sws", "SWS startup", FS, function() draw_settings_sws(FS) end)
  card("card_import", "Import", FS, function() draw_settings_import(FS) end)
  card("card_interface", "Interface", FS, function() draw_settings_interface(FS) end)
end

function draw_settings_startup(FS)
  local st = S.status
  ImGui.TextColored(ctx, rgba(COL_DIM), "Lolol Startup Actions must be registered in REAPER's native __startup.lua file to run automatically at every launch.")
  ImGui.Spacing(ctx)
  if st.block then
    status_mark(true, true)
    ImGui.AlignTextToFramePadding(ctx)
    ImGui.Text(ctx, "Lolol Startup Actions is launched by __startup.lua")
    ImGui.SameLine(ctx, 0, FS * 1.5)
    if ImGui.Button(ctx, "Remove from __startup.lua", 0, 0) then open_modal({ kind = "remove" }) end
    NEED.row(CARD_PAD(FS))
  else
    status_mark(false, true)
    ImGui.AlignTextToFramePadding(ctx)
    ImGui.TextColored(ctx, rgba(COL_WARN), "Not launched at startup: your presets do not run when REAPER starts")
    ImGui.SameLine(ctx, 0, FS * 1.5)
    if ImGui.Button(ctx, "Add to __startup.lua", 0, 0) then
      local ok, why = install_startup_block()
      refresh_status()
      open_modal({ kind = "info", text = ok and "Added." or why })
    end
    NEED.row(CARD_PAD(FS))
  end
end

function draw_settings_sws(FS)
  local st = S.status
  ImGui.TextColored(ctx, rgba(COL_DIM), "SWS can also run an action when REAPER starts. Lolol Startup Actions replaces it:")
  ImGui.TextColored(ctx, rgba(COL_DIM), "clear it, so that nothing runs twice.")
  ImGui.Spacing(ctx)
  local sws = st.sws
  if not sws then
    status_mark(true, true)
    ImGui.AlignTextToFramePadding(ctx)
    ImGui.Text(ctx, "No SWS global startup action")
  else
    status_mark(false, true)
    ImGui.AlignTextToFramePadding(ctx)
    ImGui.TextColored(ctx, rgba(COL_WARN), "SWS global startup action: " .. sws.name)
    if sws.list_path and sws.active == 0 then
      ImGui.TextColored(ctx, rgba(COL_DIM), "Its list has nothing checked, so it runs nothing; it is not needed any more.")
    end
  end
  local cmd = sws_clear_cmd()
  ImGui.BeginDisabled(ctx, not sws or not cmd)
  if ImGui.Button(ctx, "Clear SWS startup action", 0, 0) then open_modal({ kind = "clear_sws" }) end
  ImGui.EndDisabled(ctx)
  if not cmd then tooltip("Action not found: " .. SWS_CLEAR_NAME .. " (SWS not installed?)")
  else tooltip("Runs: " .. SWS_CLEAR_NAME) end
  NEED.row(CARD_PAD(FS))

  local prev_id = reaper.GetExtState(EXT, "sws_prev_id")
  if not sws and prev_id ~= "" then
    local prev_name = reaper.GetExtState(EXT, "sws_prev_name")
    ImGui.SameLine(ctx)
    local set = sws_set_cmd()
    ImGui.BeginDisabled(ctx, not set)
    if ImGui.Button(ctx, "Restore SWS startup action", 0, 0) then
      ImGui.SetClipboardText(ctx, prev_id)
      reaper.Main_OnCommandEx(set, 0, 0)
      toast("ID copied: paste it in the SWS window")
    end
    ImGui.EndDisabled(ctx)
    NEED.row(CARD_PAD(FS))
    tooltip("Previous action: " .. (prev_name ~= "" and prev_name or prev_id) .. "\n"
         .. "Copies its ID and opens " .. SWS_SET_NAME .. ": paste the ID (Ctrl+V) and confirm.")
    ImGui.TextColored(ctx, rgba(COL_DIM), "Previous SWS startup action: " .. (prev_name ~= "" and prev_name or prev_id))
    ImGui.SameLine(ctx)
    if ImGui.SmallButton(ctx, "Forget##swsprev") then
      reaper.DeleteExtState(EXT, "sws_prev_id", true)
      reaper.DeleteExtState(EXT, "sws_prev_name", true)
    end
    tooltip("Forget this action: the Restore button and this line go away")
  end
end

function draw_settings_import(FS)
  S.imp = S.imp or { tab = "arrange" }
  local imp = S.imp
  if not find_profile(S.D, imp.profile) then imp.profile = S.cur end
  ImGui.AlignTextToFramePadding(ctx)
  ImGui.Text(ctx, "Into preset")
  ImGui.SameLine(ctx)
  ImGui.SetNextItemWidth(ctx, FS * 12)
  if ImGui.BeginCombo(ctx, "##impprofile", imp.profile or "") then
    for _, p in ipairs(S.D.profiles) do
      if ImGui.Selectable(ctx, p.name .. "##ip" .. p.name, p.name == imp.profile) then imp.profile = p.name end
    end
    ImGui.EndCombo(ctx)
  end
  ImGui.SameLine(ctx)
  ImGui.Text(ctx, "Tab")
  ImGui.SameLine(ctx)
  local t = UI.segmented("imptab", { { value = "arrange", label = "Arrange" }, { value = "midi", label = "Midi" } }, imp.tab)
  NEED.row(CARD_PAD(FS))
  if t then imp.tab = t end
  ImGui.TextColored(ctx, rgba(COL_DIM), "Lines are always added at the end; nothing is replaced (Undo can take them back).")
  ImGui.Spacing(ctx)

  local target = find_profile(S.D, imp.profile)
  ImGui.Text(ctx, "From the SWS global startup action")
  -- read again only when the status is refreshed (reaper-kb.ini can be large)
  if imp.src_at ~= S.status_at then imp.src, imp.src_at = sws_import_source(), S.status_at end
  local src = imp.src
  if not src then
    ImGui.TextColored(ctx, rgba(COL_DIM), "No SWS global startup action.")
  else
    local n = src.steps and #src.steps or (#src.arrange + #src.midi)
    ImGui.TextColored(ctx, rgba(COL_DIM), src.label .. "   (" .. src.kind .. ": " .. n .. " action(s))")
    if src.kind == "startup list" then
      ImGui.TextColored(ctx, rgba(COL_DIM), "Its Arrange and MIDI lists go to the Arrange and Midi tabs; checked and unchecked are kept.")
    end
    ImGui.BeginDisabled(ctx, not target or n == 0)
    if ImGui.Button(ctx, "Import##sws", FS * 7, 0) then
      push_undo()
      local groups, total, skipped = {}, 0, 0
      local function add(key, entries)
        local a, sk, names = add_entries(target, key, entries)
        groups[#groups + 1] = { title = key == "midi" and "Midi" or "Arrange", names = names }
        total, skipped = total + a, skipped + sk
      end
      if src.steps then
        add(imp.tab, src.steps)
      else
        add("arrange", src.arrange)
        add("midi", src.midi)
      end
      if total == 0 then table.remove(S.undo) end -- nothing changed: no undo step
      commit()
      open_modal({ kind = "import_done", profile = target.name, groups = groups, total = total, skipped = skipped })
    end
    ImGui.EndDisabled(ctx)
  end
end

----------------------------------------------------------------------------- help window
-- Its own window, like the Lolol Launcher help: an Open PDF button, then the help text
-- (kept here, in the script) shown with titled sections, bullets and tables.
local HELP_TEXT = [[
# Lolol Startup Actions — Help

Lolol Startup Actions runs a list of actions when REAPER starts, without SWS. It can also run a second list the first time a MIDI editor opens in the session.

Requires **ReaImGui 0.10 or newer** (Extensions > ReaPack > Browse packages > ReaImGui).

## First start

1. Run the script from the Action list (or a toolbar button). Running it again closes the window.
2. A banner says that startup is not active yet. Open the **Settings** tab and click **Add to \_\_startup.lua**.
3. In the **Arrange** tab, tick **Run this preset when REAPER starts on this computer**.
4. Add your actions (see below). They will run the next time REAPER starts.

## The tabs

| Tab | What it shows |
|---|---|
| **Arrange** | Actions run when REAPER starts, in list order (row 1 first). |
| **Midi** | MIDI editor actions, run the first time a MIDI editor opens in the session. |
| **Reaper native startup** | What `Scripts/__startup.lua` already runs, added by other scripts. Read-only. |
| **Settings** | Add to / remove from `__startup.lua`, SWS startup action, import, interface. |

## Presets

A preset holds one Arrange list and one Midi list (for example *Home* and *Stage*).

- **+ preset**, **Duplicate**, **Rename**, **Delete**: buttons next to the preset list.
- Each computer chooses its own startup preset with the tick box under the preset list. The preset marked *(startup)* in the list is the one this computer runs.
- Each preset is a file of the `presets` folder, next to the script (`presets/Home.ini`). Copy a file to another computer and the preset appears there at the next opening.

## Adding actions

- Type a few words in the search field: matching actions appear below it. Click one to put it in the field, then press **Enter** or click **+** to add it.
- Or paste a command ID (`_RS1234...`, `_SWS_...` or a number such as `40044`) and press **Enter** or click **+**.
- An action that cannot be found (script removed, extension missing) shows *Action not found* in orange; its ID stays in the ID column.

## Working with the list

| To | Do |
|---|---|
| Select rows | Click a row (its grip, name or ID). **Ctrl+click**: add or remove a row. **Shift+click**: a range. **Escape**: none. |
| Turn actions on or off | Click a tick box in the **On** column: every selected row follows. Unticked rows stay in the list but do not run; they are greyed. |
| Move actions | Drag a row by its grip (the six dots and the number). The other selected rows move with it. |
| Write a note | Type in the **Comment** column. |
| Copy names or IDs | Right-click a row: **Copy action name**, **Copy ID** (every selected row, one per line). |
| Run an action now | Right-click the row: **Run now**. |
| Remove actions | Right-click: **Remove**, or press **Delete**: every selected row. |
| Undo / redo | **Undo** and **Redo** buttons, **Ctrl+Z**, **Ctrl+Shift+Z** or **Ctrl+Y**. |

In the **Reaper native startup** tab, the ID column shows the command ID of each action, *Script file* for a script loaded by `loadfile` / `dofile`, or *Custom code* for other lines. Right-click gives **Copy action name** and **Copy ID** only: that list is changed by each script's own option, not here. The comment column can still be used.

## Settings

### REAPER startup

Lolol Startup Actions must be registered in REAPER's native `__startup.lua` file to run automatically at every launch.

- **Add to \_\_startup.lua** adds a short block at the end of the file. A copy of the file is kept first: `__startup (before Lolol_Startup Actions).lua`.
- **Remove from \_\_startup.lua** asks for confirmation, then takes only that block out. A copy is kept first: `__startup (before removing Lolol_Startup Actions).lua`.
- The other lines of the file are never changed.

### SWS startup

SWS can also run an action when REAPER starts. To avoid running things twice, clear it with **Clear SWS startup action**. The previous action is kept: **Restore SWS startup action** copies its ID and opens the SWS window, where you paste it.

### Import

Imports the SWS global startup action into a preset:

- a *startup list script* (a script that holds an Arrange list and a MIDI list): its Arrange and MIDI lists go to the Arrange and Midi tabs, ticked and unticked as they were;
- a custom action: its steps go to the chosen tab;
- a single action: it goes to the chosen tab.

Lines are always added at the end; nothing is replaced, and actions already in the list are skipped. A window then lists the actions added, and their comment is *Added by import*. **Undo** takes the import back.

### Interface

**Greyed line opacity**: how visible the unticked rows of the Arrange and Midi tabs are.

## Window

- Position, size and column widths are kept for the next opening.
- Drag the line between two column titles to resize a column.
- **Ctrl + mouse wheel** changes the text size.
- The window cannot be made smaller than its buttons need.

## Files

| File | Where |
|---|---|
| Presets | `presets/`, next to the script (one `.ini` file per preset) |
| Comments of the Reaper native startup tab | `data/startup_comments.ini`, next to the script |
| Startup block | `Scripts/__startup.lua`, in the REAPER resource folder |
| This help | `docs/`, next to the script |
]]
local help_lines = nil

local function md_plain(t)
  t = t:gsub("%*%*(.-)%*%*", "%1"):gsub("`(.-)`", "%1"):gsub("\\_", "_")
  t = t:gsub("^%*(.-)%*$", "%1"):gsub("([%s%(])%*([^%*]-)%*", "%1%2")
  return t
end

local function help_read()
  if not help_lines then
    help_lines = {}
    for line in (HELP_TEXT .. "\n"):gmatch("([^\r\n]*)\r?\n") do help_lines[#help_lines + 1] = line end
  end
  return help_lines
end

local function draw_help_content(FS)
  local lines = help_read()
  local indent = FS * 0.8
  for _, line in ipairs(lines) do
    local h = line:match("^#+%s+(.*)$")
    local bullet = line:match("^%s*[%-%*]%s+(.*)$")
    local num, ntext = line:match("^%s*(%d+)%.%s+(.*)$")
    if h then
      ImGui.Spacing(ctx)
      ImGui.SeparatorText(ctx, md_plain(h))
    elseif line:match("^%s*|") then
      if not line:match("^%s*|[%s%-:|]+|%s*$") then -- not the |---| line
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
    elseif num then
      ImGui.Indent(ctx, indent)
      ImGui.TextWrapped(ctx, num .. ".  " .. md_plain(ntext))
      ImGui.Unindent(ctx, indent)
    elseif line:match("^%s*$") then
      ImGui.Spacing(ctx)
    else
      ImGui.TextWrapped(ctx, md_plain(line))
    end
  end
end

-- Version shown in the Help window: the @version line of the main file, as in Lolol Track Tags
local header_version = nil
local function script_version()
  if header_version then return header_version end
  header_version = VERSION
  local f = io.open(SCRIPT_PATH, "rb")
  if f then
    for _ = 1, 40 do
      local line = f:read("*l")
      if not line then break end
      local v = line:match("^%-%-%s*@version%s+(%S+)")
      if v then header_version = v break end
    end
    f:close()
  end
  return header_version
end

-- Dot in the colour of the script, left of the window title (the title starts with
-- TITLE_PAD spaces to leave room for it)
local TITLE_PAD = "     "
local function title_dot()
  local dl = ImGui.GetWindowDrawList(ctx)
  local wx, wy = ImGui.GetWindowPos(ctx)
  local ww = ImGui.GetWindowSize(ctx)
  local th = ImGui.GetFrameHeight(ctx)
  local px = ImGui.GetStyleVar(ctx, ImGui.StyleVar_FramePadding)
  local r = math.floor(ImGui.GetFontSize(ctx) * 0.3 + 0.5)
  ImGui.DrawList_PushClipRect(dl, wx, wy, wx + ww, wy + th, false) -- the title bar is outside the content
  ImGui.DrawList_AddCircleFilled(dl, wx + px + r + 1, wy + th * 0.5, r, rgba(UI.ACCENT))
  ImGui.DrawList_PopClipRect(dl)
end

local function draw_help_window(FS)
  if not S.help_open then return end
  ImGui.SetNextWindowSize(ctx, FS * 38, FS * 42, ImGui.Cond_Appearing)
  ImGui.SetNextWindowSizeConstraints(ctx, FS * 24, FS * 16, 1e6, 1e6)
  local visible, open = ImGui.Begin(ctx, TITLE_PAD .. "Lolol Startup Actions Help###lsa_help", true, ImGui.WindowFlags_NoCollapse)
  if visible then
    title_dot()
    local ok, err = xpcall(function()
      ImGui.BeginDisabled(ctx, not file_exists(HELP_PDF))
      if ImGui.Button(ctx, "Open PDF") then open_folder(HELP_PDF) end
      ImGui.EndDisabled(ctx)
      ImGui.SameLine(ctx, 0, FS)
      ImGui.AlignTextToFramePadding(ctx)
      ImGui.TextColored(ctx, rgba(COL_DIM), "Lolol Startup Actions " .. script_version())
      if ImGui.BeginChild(ctx, "help_text", 0, 0, ImGui.ChildFlags_Borders) then
        local ok2, err2 = xpcall(draw_help_content, debug.traceback, FS)
        ImGui.EndChild(ctx)
        if not ok2 then error(err2, 0) end
      end
    end, debug.traceback)
    ImGui.End(ctx)
    if not ok then
      reaper.ShowConsoleMsg("Lolol Startup Actions " .. VERSION .. ": help window error\n" .. tostring(err) .. "\n\n")
      open = false
    end
  end
  if not open then S.help_open = false end
end

function draw_settings_interface(FS)
  ImGui.AlignTextToFramePadding(ctx)
  ImGui.Text(ctx, "Greyed line opacity")
  ImGui.SameLine(ctx)
  ImGui.SetNextItemWidth(ctx, FS * 12)
  local rv, v = ImGui.SliderInt(ctx, "##greyop", math.floor(S.grey_alpha * 100 + 0.5), 10, 100, "%d%%")
  if rv then
    S.grey_alpha = v / 100
    reaper.SetExtState(EXT, "greyed_opacity", tostring(S.grey_alpha), true)
  end
  NEED.row(CARD_PAD(FS))
  ImGui.TextColored(ctx, rgba(COL_DIM), "Unticked rows of the Arrange and Midi tabs are drawn with this opacity.")
end

local function handle_keys()
  if S.modal then return end
  -- in a text field, Ctrl+Z / Ctrl+Y undo the typing only (the field's own undo)
  if not ImGui.IsAnyItemActive(ctx) then
    if ImGui.IsKeyChordPressed(ctx, ImGui.Mod_Ctrl | ImGui.Mod_Shift | ImGui.Key_Z)
       or ImGui.IsKeyChordPressed(ctx, ImGui.Mod_Ctrl | ImGui.Key_Y) then do_redo()
    elseif ImGui.IsKeyChordPressed(ctx, ImGui.Mod_Ctrl | ImGui.Key_Z) then do_undo() end
  end
  -- Delete removes the selected row, unless a text field is being typed in
  if editable_tab() and not ImGui.IsAnyItemActive(ctx)
     and ImGui.IsWindowFocused(ctx, ImGui.FocusedFlags_RootAndChildWindows) then
    if ImGui.IsKeyPressed(ctx, ImGui.Key_Delete, false) then remove_rows(selected_rows()) end
    if ImGui.IsKeyPressed(ctx, ImGui.Key_Escape, false) then select_only(nil) end
  end
end

local function draw(FS)
  draw_tab_selector(FS)
  ImGui.Spacing(ctx)
  if S.status and S.tab ~= "settings" then
    local msgs = {}
    if not S.status.block then
      msgs[#msgs + 1] = "Startup is not active yet: open the Settings tab to activate it."
    end
    if not find_profile(S.D, startup_profile_name()) then
      msgs[#msgs + 1] = "No preset runs at startup on this computer: tick \"Run this preset when REAPER starts\" under the preset list."
    end
    local sws = S.status.sws
    if sws and sws.list_path and sws.active and sws.active > 0 then
      msgs[#msgs + 1] = "SWS startup also runs " .. sws.active .. " action(s): see the Settings tab, so nothing runs twice."
    elseif sws and not sws.list_path then
      msgs[#msgs + 1] = "SWS startup also runs an action: see the Settings tab, so nothing runs twice."
    end
    for _, msg in ipairs(msgs) do
      local x, y = ImGui.GetCursorScreenPos(ctx)
      local w = ImGui.GetContentRegionAvail(ctx)
      local h = ImGui.GetFrameHeight(ctx) + FS * 0.4
      local dl = ImGui.GetWindowDrawList(ctx)
      local round = ImGui.GetStyleVar(ctx, ImGui.StyleVar_FrameRounding)
      ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + h, rgba(COL_WARN, 0x26), round)
      ImGui.DrawList_AddRect(dl, x, y, x + w, y + h, rgba(COL_WARN, 0x90), round)
      ImGui.SetCursorScreenPos(ctx, x + FS * 0.6, y + (h - UI.text_h()) * 0.5)
      status_mark(false)
      ImGui.TextColored(ctx, rgba(COL_WARN), msg)
      ImGui.SetCursorScreenPos(ctx, x, y + h)
      ImGui.Dummy(ctx, w, 0)
      ImGui.Spacing(ctx)
    end
  end
  if editable_tab() then
    draw_profile_bar(FS)
    draw_add_bar(FS)
  end
  ImGui.Spacing(ctx)
  local reserve = ImGui.GetFrameHeightWithSpacing(ctx) + FS * 0.8
  -- the window cannot be lower than the controls above the table, a few rows and the button line
  local min_table = FS * 7
  local _, pad_y = ImGui.GetStyleVar(ctx, ImGui.StyleVar_WindowPadding)
  NEED.height(ImGui.GetCursorPosY(ctx) + min_table + reserve + pad_y)
  local h = math.max(min_table, select(2, ImGui.GetContentRegionAvail(ctx)) - reserve)
  if editable_tab() then draw_table(FS, h)
  elseif S.tab == "startup" then draw_startup_table(FS, h)
  else
    if ImGui.BeginChild(ctx, "settings", 0, h, ImGui.ChildFlags_None) then
      draw_settings(FS)
      ImGui.EndChild(ctx)
    end
  end
  ImGui.Spacing(ctx)
  draw_action_bar(FS)
  draw_modal(FS)
end

----------------------------------------------------------------------------- main loop
local function loop()
  if reaper.time_precise() - S.status_at > 2 then refresh_status() end

  ImGui.PushFont(ctx, font, S.font_size)
  local FS = ImGui.GetFontSize(ctx)
  local n_pal = push_reaper_palette()
  UI.push(FS)
  local n_opaque = 0
  for _, idx in ipairs({ ImGui.Col_WindowBg, ImGui.Col_ChildBg, ImGui.Col_PopupBg }) do
    local col = ImGui.GetStyleColor(ctx, idx)
    if idx == ImGui.Col_ChildBg and (col & 0xFF) == 0 then col = ImGui.GetStyleColor(ctx, ImGui.Col_WindowBg) end
    ImGui.PushStyleColor(ctx, idx, (col & ~0xFF) | 0xFF)
    n_opaque = n_opaque + 1
  end
  ImGui.SetNextWindowBgAlpha(ctx, 1.0)
  LAYOUT.before_begin(FS) -- kept position and size, first frame only
  -- minimum size: what the rows of the previous frame needed (see NEED)
  ImGui.SetNextWindowSizeConstraints(ctx, math.max(FS * 30, NEED.last_w), math.max(FS * 18, NEED.last_h), 1e6, 1e6)
  local visible, open = ImGui.Begin(ctx, TITLE_PAD .. "Lolol Startup Actions###lsa_main", true,
    ImGui.WindowFlags_NoScrollbar | ImGui.WindowFlags_NoScrollWithMouse | ImGui.WindowFlags_NoCollapse)
  if visible then
    NEED.start_frame()
    LAYOUT.after_begin()
    UI.top_band()
    title_dot()
    handle_keys()
    if ImGui.IsWindowHovered(ctx, ImGui.HoveredFlags_ChildWindows) and ImGui.IsKeyDown(ctx, ImGui.Mod_Ctrl) then
      local wheel = ImGui.GetMouseWheel(ctx)
      if wheel ~= 0 then
        S.font_size = math.max(10, math.min(24, S.font_size + (wheel > 0 and 1 or -1)))
        reaper.SetExtState(EXT, "font_size", tostring(S.font_size), true)
      end
    end
    local ok, err = xpcall(draw, debug.traceback, FS)
    if not ok then
      -- the error may have happened inside a table or a framed part: the frame cannot be
      -- closed cleanly, so the script stops and the real error goes to the REAPER console
      reaper.ShowConsoleMsg("Lolol Startup Actions " .. VERSION .. ": drawing error\n" .. tostring(err) .. "\n\n")
      return
    end
    NEED.end_frame()
    ImGui.End(ctx)
  end
  draw_help_window(FS)
  ImGui.PopStyleColor(ctx, n_opaque)
  UI.pop()
  ImGui.PopStyleColor(ctx, n_pal)
  ImGui.PopFont(ctx)

  if open and not S.close then reaper.defer(loop) end
end

reaper.atexit(function()
  if reaper.set_action_options then reaper.set_action_options(8) end
end)

init_data()
refresh_status()
reaper.defer(loop)
