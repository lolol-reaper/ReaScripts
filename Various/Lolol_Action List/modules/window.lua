-- @noindex
local App = ...
local r, ImGui = reaper, App.ImGui
local core, act, search, imp = App.core, App.actions, App.search, App.importer
local details, usage = App.details, App.usage
local M = {}

local TITLE = "Lolol_Action List"
local C, theme_now = {}, nil
local function apply_theme()
  local id = core.store.settings.theme
  if theme_now == id then return end
  theme_now = id
  for k, v in pairs(App.themes.get(id)) do
    if type(v) == "number" then C[k] = v << 8 | 0xFF end
  end
end

local ctx, fonts
local ui = { sel = nil, multi = {}, later = {}, status = nil, open = true }
local modal, modal_opening

local function new_context()
  ctx, fonts = ImGui.CreateContext("Lolol_Action List", ImGui.ConfigFlags_DockingEnable), {}
  -- Moving the window must not dock it: hold Shift for that, or use the menu.
  ImGui.SetConfigVar(ctx, ImGui.ConfigVar_DockingWithShift, 1)
end
new_context()

local function font()
  local n = core.store.settings.font
  if not fonts[n] then
    fonts[n] = ImGui.CreateFont("sans-serif", n)
    ImGui.Attach(ctx, fonts[n])
  end
  return fonts[n]
end

---------------------------------------------------------------- helpers
local function say(s, warn) ui.status, ui.status_at, ui.status_warn = s, r.time_precise(), warn end
local function later(f) ui.later[#ui.later + 1] = f end
local function show(name, data) modal, modal_opening = { name = name, d = data or {} }, true end
local function ask(d) show("Confirm", d) end
local function em(n) return core.store.settings.font * n end

local function group()
  local s = core.store
  for _, g in ipairs(s.groups) do if g.id == s.group then return g end end
  s.group = s.groups[1].id
  return s.groups[1]
end

local function tab()
  local g = group()
  for i, t in ipairs(g.tabs) do if t.id == g.sel then return t, i, g end end
  g.sel = g.tabs[1].id
  return g.tabs[1], 1, g
end

local function select_tab(t)
  group().sel, ui.want_tab = t.id, t.id
  core.dirty()
end

-- A locked tab only cannot be closed. In a locked group, the tabs cannot be changed either.
local function frozen(t, g) return not t.fixed and g.locked or false end
local function no_close(t, g) return not t.fixed and (t.locked or g.locked) or false end

local FILTERS = { "kind", "usage", "contains", "short", "state", "tag", "commented" }

local VIEWS = { { "all", "All actions" }, { "fav", "Favorites" }, { "recent", "Already run here" }, { "orphan", "Orphan scripts" },
  { "broken", "Custom actions with missing steps" }, { "trash", "Hidden here" } }
local KINDS = { { nil, "All types" }, { "native", "Native" }, { "script", "Scripts" }, { "custom", "Custom actions" },
  { "cycle", "Cycle actions" }, { "ext", "Extensions" } }
local USAGE = { { nil, "Any use" }, { "none", "No use found" }, { "used", "Used" } }
local CONTAINS = { { nil, "Contains: anything" }, { "script", "Contains scripts" }, { "cycle", "Contains cycle actions" },
  { "custom", "Contains custom actions" }, { "ext", "Contains extension actions" }, { "missing", "Contains missing actions" } }
local SHORTS = { { nil, "Any shortcut" }, { "with", "With shortcut" }, { "without", "Without shortcut" } }
local STATES = { { nil, "Any state" }, { "toggle", "On/off actions" }, { "on", "On" }, { "off", "Off" } }

-- Back to the All tab, without any filter. It always works.
local function show_all(section)
  local t = group().tabs[1]
  t.q, t.section, t.scroll = "", section or 0, 0
  for _, k in ipairs(FILTERS) do t[k] = nil end
  ui.keyfilter, ui.capture, ui.scroll_tab = nil, nil, nil
  select_tab(t)
end

-- Everything that changes REAPER itself goes through here.
local function change_reaper(what, f)
  if core.store.settings.safe then
    show("Read-only mode", { what = what, f = f })
    return
  end
  local ok, err = core.backup()
  if not ok then return say("Nothing was done: the backup of reaper-kb.ini failed (" .. err .. ").", true) end
  f()
end

local function cur() return act.section(tab().section) end
local function selected() return ui.sel and act.section(ui.sel.sec).bykey[ui.sel.key] end
local function pick(a)
  ui.sel = a and { sec = a.sec, key = a.key } or nil
  ui.multi = a and { [a.key] = true } or {}
  ui.anchor = a and a.key
end

-- The selected rows that are visible in the list now. Hidden rows are never touched.
local function chosen()
  local out = {}
  for _, a in ipairs(ui.list or {}) do if ui.multi[a.key] then out[#out + 1] = a end end
  return out
end

local function toggle_row(a)
  ui.multi[a.key] = not ui.multi[a.key] or nil
  ui.sel, ui.anchor = { sec = a.sec, key = a.key }, a.key
end

local function range_to(a)
  local from, to
  for i, x in ipairs(ui.list or {}) do
    if x.key == ui.anchor then from = i end
    if x.key == a.key then to = i end
  end
  if not from or not to then return pick(a) end
  ui.multi = {}
  for i = math.min(from, to), math.max(from, to) do ui.multi[ui.list[i].key] = true end
  ui.sel = { sec = a.sec, key = a.key }
end

local function hint(s)
  if ImGui.IsItemHovered(ctx, ImGui.HoveredFlags_DelayNormal) then ImGui.SetTooltip(ctx, s) end
end

-- Marks what is done by REAPER or SWS in their own windows.
local function native_tag()
  ImGui.SameLine(ctx)
  ImGui.TextColored(ctx, C.dim, "native")
end

-- Button or menu item for what this script changes in REAPER by itself.
local function warn_item(widget, label, ...)
  ImGui.PushStyleColor(ctx, ImGui.Col_Text, C.warn)
  local hit = widget(ctx, "! " .. label, ...)
  ImGui.PopStyleColor(ctx)
  return hit
end

local function dim(s) ImGui.TextColored(ctx, C.dim, s) end

local function escape() return ImGui.IsKeyPressed(ctx, ImGui.Key_Escape, false) end

-- Goes around every BeginPopup, BeginCombo and BeginMenu: Escape closes the last one that was opened.
local function closes(visible)
  if visible and escape() and not ImGui.IsPopupOpen(ctx, "", ImGui.PopupFlags_AnyPopupId) then ImGui.CloseCurrentPopup(ctx) end
  return visible
end

-- Shown while usage.work() reads the files. It never writes.
local function scanning(s)
  dim(s .. " " .. usage.files .. " files read")
  dim("Nothing is changed: files are only read")
end

-- Fine tick box, as in Lolol_Track Tags. Returns changed, value.
local function tick_box(label, on)
  local text = label:gsub("##.*$", "")
  local fh = ImGui.GetFrameHeight(ctx)
  local s = math.floor(math.max(fh * 0.62, ImGui.GetTextLineHeight(ctx)) + 0.5)
  local gap = ImGui.GetStyleVar(ctx, ImGui.StyleVar_ItemInnerSpacing)
  local w = text ~= "" and gap + ImGui.CalcTextSize(ctx, text) or 0
  local x, y = ImGui.GetCursorScreenPos(ctx)
  local hit = ImGui.InvisibleButton(ctx, label, s + w, fh)
  if hit then on = not on end
  local dl, by = ImGui.GetWindowDrawList(ctx), y + (fh - s) / 2
  ImGui.DrawList_AddRectFilled(dl, x, by, x + s, by + s, ImGui.GetColor(ctx, ImGui.Col_ButtonHovered, ImGui.IsItemHovered(ctx) and 1 or 0.7), 3)
  -- faint tick when off; fainter on light themes (dark text), where it would look ticked
  local ghost = (ImGui.GetColor(ctx, ImGui.Col_Text) >> 24 & 255) < 128 and 0x0000001A or 0x0000004D
  local col, t = on and ImGui.GetColor(ctx, ImGui.Col_CheckMark) or ghost, math.max(1, s * 0.15)
  ImGui.DrawList_AddLine(dl, x + s * 0.24, by + s * 0.54, x + s * 0.42, by + s * 0.76, col, t)
  ImGui.DrawList_AddLine(dl, x + s * 0.42, by + s * 0.76, x + s * 0.76, by + s * 0.24, col, t)
  if text ~= "" then
    ImGui.DrawList_AddText(dl, x + s + gap, y + (fh - ImGui.GetTextLineHeight(ctx)) / 2, ImGui.GetColor(ctx, ImGui.Col_Text), text)
  end
  return hit, on
end

local function active_button(label, on, w)
  if on then
    ImGui.PushStyleColor(ctx, ImGui.Col_Button, C.accent_bg)
    ImGui.PushStyleColor(ctx, ImGui.Col_Border, C.accent)
  end
  local hit = ImGui.Button(ctx, label, w or 0)
  if on then ImGui.PopStyleColor(ctx, 2) end
  return hit
end

local function copy_text(text)
  if r.CF_SetClipboard then r.CF_SetClipboard(text) else ImGui.SetClipboardText(ctx, text) end
end

-- In every window, Close is at the right.
local function close_button()
  local w = ImGui.CalcTextSize(ctx, "Close") + 16
  ImGui.SetCursorPosX(ctx, ImGui.GetCursorPosX(ctx) + math.max(0, ImGui.GetContentRegionAvail(ctx) - w))
  if ImGui.Button(ctx, "Close", w) then ImGui.CloseCurrentPopup(ctx) modal = nil end
end

---------------------------------------------------------------- commands
local function run(a)
  later(function()
    local _, _, _, me = r.get_action_context()
    if a.id == me and a.sec == 0 then return say("This is the window you are using.") end
    -- REAPER would stop on its own message: look at the disk first.
    if act.missing(a) then return say("The file of this script no longer exists: nothing was run.", true) end
    local ok, err = act.run(a)
    say(ok and "Run: " .. a.name or err, not ok)
  end)
end

local function star(a)
  local m = core.meta(a.key, true)
  m.f = not m.f or nil
  core.tidy_meta(a.key)
  act.touch(a)
end

-- s: tags separated by commas
local function set_tags(a, s)
  local m, list, seen = core.meta(a.key, true), {}, {}
  for w in s:gmatch("[^,]+") do
    w = core.trim(w)
    if w ~= "" and not seen[w] then seen[w] = true list[#list + 1] = w end
  end
  m.t = #list > 0 and list or nil
  core.tidy_meta(a.key)
  act.touch(a)
end

local function set_comment(a, s)
  local m = core.meta(a.key, true)
  m.c = s ~= "" and s or nil
  core.tidy_meta(a.key)
  act.touch(a)
end

local function shortcut_dialog(a, idx)
  change_reaper("Add or edit a shortcut", function()
    later(function()
      r.DoActionShortcutDialog(r.GetMainHwnd(), r.SectionFromUniqueID(a.sec), a.id, idx)
      act.reread_shortcuts(act.section(a.sec))
      act.read_shortcuts(a)
    end)
  end)
end

local function shortcut_delete(a, idx)
  change_reaper("Delete a shortcut", function()
    ask { text = "Delete the shortcut " .. a.shorts[idx + 1] .. " of this action?\n\n" .. a.name, yes = "Delete", f = function()
      -- The list may have changed in the native window: check that it is still the same key.
      local sec = r.SectionFromUniqueID(a.sec)
      local ok, now = r.GetActionShortcutDesc(sec, a.id, idx)
      if ok and now == a.shorts[idx + 1] and r.DeleteActionShortcut(sec, a.id, idx) then say("Shortcut deleted")
      else say("The shortcut was not deleted.", true) end
      act.reread_shortcuts(act.section(a.sec))
      act.read_shortcuts(a)
    end }
  end)
end

local function native_list(a)
  later(function()
    local sec = a and a.sec or tab().section
    if a then copy_text((a.name:gsub("^Custom: ", ""))) end
    if sec == 0 or not r.ShowActionList then r.Main_OnCommandEx(40605, 0, 0)
    else r.ShowActionList(r.SectionFromUniqueID(sec), r.GetMainHwnd()) end
    if a then say("Name copied: paste it in the filter of the native list (Ctrl+V).") end
  end)
end

local function edit_native(a)
  if a.kind == "cycle" then
    local id = r.NamedCommandLookup("_S&M_CREATE_CYCLACTION")
    if id > 0 then return later(function() r.Main_OnCommandEx(id, 0, 0) end) end
    return say("The SWS cycle action editor was not found.", true)
  end
  native_list(a)
end

local function open_folder(a)
  local p = a.script.abs
  if act.missing(a) then
    p = p:match("^(.*)[/\\]")
    if not (r.EnumerateFiles(p, 0) or r.EnumerateSubdirectories(p, 0)) then return say("The folder no longer exists.", true) end
    if r.CF_ShellExecute then return later(function() r.CF_ShellExecute(p) end) end
  elseif r.CF_LocateInExplorer then
    return later(function() r.CF_LocateInExplorer(p) end)
  end
  say("The SWS extension is needed to open folders.", true)
end

local function open_editor(a)
  if act.missing(a) then return say("The file is missing.", true) end
  if not r.CF_ShellExecute then return say("The SWS extension is needed to open files.", true) end
  later(function() r.CF_ShellExecute(a.script.abs) end)
end

local function trash_record(a)
  local used = {}
  for _, u in ipairs(act.used_in(a)) do used[#used + 1] = u.name end
  return { name = a.name, at = os.time(), path = a.path, keys = a.short_txt or "", used = table.concat(used, ", ") }
end

local function hide(a)
  core.meta(a.key, true).trash = trash_record(a)
  act.touch(a)
  say("Hidden here: see the Hidden tab. Nothing was changed in REAPER.")
end

local function hide_many(list)
  for _, a in ipairs(list) do core.meta(a.key, true).trash = trash_record(a) end
  act.touch()
  say(#list .. " actions hidden here. Nothing was changed in REAPER.")
end

local function show_again(a)
  local m = core.meta(a.key, true)
  m.trash = nil
  core.tidy_meta(a.key)
  act.touch(a)
end

-- Takes scripts out of the action list of REAPER. delete: the file goes to the trash of the system too.
local function ask_remove(all, delete)
  local list, other = {}, 0
  for _, a in ipairs(all) do if a.script then list[#list + 1] = a else other = other + 1 end end
  if #list == 0 then return say("Only scripts can be removed from here. Use the native list for the others.", true) end
  change_reaper(delete and "Remove a script and delete its file" or "Remove from the action list", function()
    if not delete then return show("Remove from action list", { list = list, other = other, ok = false }) end
    later(function()
      -- The answer must be true now: read the actions, toolbars and scripts again.
      act.reload()
      act.section(list[1].sec)
      show("Remove and delete file", { list = list, other = other, ok = false })
    end)
  end)
end

-- Moves a file to the trash of the system. Never deletes it for good: returns false when it did not work.
local function to_system_trash(path)
  if path:find('["\r\n]') then return false end
  local os_name = r.GetOS()
  local cmd
  if os_name:find("^Win") then
    if path:find("'", 1, true) then path = path:gsub("'", "''") end
    cmd = 'powershell.exe -NoProfile -NonInteractive -Command "Add-Type -AssemblyName Microsoft.VisualBasic; '
      .. "[Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile('" .. path .. "', 'OnlyErrorDialogs', 'SendToRecycleBin')\""
  elseif os_name:find("^OSX") or os_name:find("^mac") then
    cmd = '/usr/bin/osascript -e "on run argv" -e "tell application \\"Finder\\" to delete (POSIX file (item 1 of argv))" -e "end run" "' .. path .. '"'
  else cmd = '/usr/bin/gio trash "' .. path .. '"' end
  r.ExecProcess(cmd, 15000)
  local f = io.open(path, "rb")
  if f then f:close() return false end
  return true
end

local function remove_now(list, deleted)
  local log, n, bad = {}, 0, 0
  for _, a in ipairs(list) do
    if r.AddRemoveReaScript(false, a.sec, a.script.abs, true) > 0 then
      n = n + 1
      log[#log + 1] = table.concat({ os.date("%Y-%m-%d %H:%M"), a.name, a.cmd, a.script.rel, a.short_txt or "", a.comment }, "\t")
      core.store.meta[a.key] = nil
      ui.multi[a.key] = nil
    else bad = bad + 1 end
  end
  -- A file that is gone may also be loaded in other sections.
  for _, a in ipairs(deleted and list or {}) do
    for _, sec in ipairs { 0, 100, 32060, 32061, 32062, 32063 } do
      if sec ~= a.sec then r.AddRemoveReaScript(false, sec, a.script.abs, true) end
    end
  end
  if n > 0 then
    local path = core.join(core.data_dir, "removed_actions.txt")
    core.write(path, (core.read(path) or "") .. table.concat(log, "\n") .. "\n")
  end
  core.dirty()
  act.reload()
  if deleted then return say(bad == 0 and "Removed. The file is in the trash of the system."
    or "The file is in the trash of the system, but REAPER refused to remove the action: use the native list.", bad > 0) end
  say(n .. " removed from the action list. The files stay on the disk." .. (bad > 0 and " " .. bad .. " refused by REAPER (remove them in the native list)" or ""), bad > 0)
end

local function delete_script(a)
  later(function()
    if not to_system_trash(a.script.abs) then
      return say("The file could not be moved to the trash of the system: nothing was changed.", true)
    end
    remove_now({ a }, true)
  end)
end

local function remove_scripts(list)
  later(function() remove_now(list) end)
end

---------------------------------------------------------------- tabs and groups
local function add_tab(t, after)
  local g = group()
  if g.locked then return say("This group is locked.", true) end
  table.insert(g.tabs, after or #g.tabs + 1, t)
  ui.tab_rev = (ui.tab_rev or 0) + 1
  select_tab(t)
end

local function duplicate(t, i)
  local n = core.copy(t)
  n.locked, n.fixed, n.name = false, nil, t.name .. " copy"
  core.keep_search(n)
  add_tab(core.new_tab(n), math.max(i, core.fixed_count) + 1)
end

-- Name of a tab after its search text, or after its first filter.
local function search_name(t)
  local q = t.q:gsub("#+", "#"):gsub("^%s+", ""):gsub("%s+$", "")
  if q ~= "" then
    local cut = utf8.len(q) and utf8.offset(q, 31)
    return cut and q:sub(1, cut - 1) .. "..." or q
  end
  for _, f in ipairs { { "usage", USAGE }, { "kind", KINDS }, { "contains", CONTAINS }, { "short", SHORTS }, { "state", STATES } } do
    for _, x in ipairs(f[2]) do if t[f[1]] and x[1] == t[f[1]] then return x[2] end end
  end
  return t.tag or t.commented and "With a comment" or core.default_tab
end

local function save_search(t)
  if t.name == core.default_tab then t.name = search_name(t) end
  core.keep_search(t)
end

local function reset_search(t)
  core.recall_search(t)
  ui.keyfilter = nil
end

-- "+": the search on screen becomes a tab. Without a search of its own to keep, the new tab is empty.
local function tab_from_search()
  local t, i, g = tab()
  if g.locked then return say("This group is locked.", true) end
  local own
  if t.fixed then
    own = t.q ~= ""
    for _, k in ipairs(FILTERS) do own = own or t[k] ~= nil end
  else own = t.saved and core.search_changed(t) end
  if not own then return add_tab(core.new_tab { section = t.section }) end
  local n = core.copy(t)
  n.locked, n.fixed, n.color, n.saved, n.scroll = false, nil, nil, nil, nil
  n.name = search_name(n)
  core.keep_search(n)
  add_tab(core.new_tab(n))
end

-- Called when another tab is shown: the one that is left goes back to its saved search.
local function leave_tab(t)
  if t.fixed then t.q = "" core.dirty()
  elseif t.saved then core.recall_search(t)
  elseif not core.tab_blank(t) then save_search(t) end
end

local function close_tab(i)
  local g = group()
  local t = g.tabs[i]
  if t.fixed then return end
  if no_close(t, g) then return say(g.locked and "This group is locked." or "The closing of this tab is locked.", true) end
  table.remove(g.tabs, i)
  local closed = core.store.closed
  closed[#closed + 1] = { tab = t, group = g.id, at = i }
  if #closed > 20 then table.remove(closed, 1) end
  if g.sel == t.id then select_tab(g.tabs[math.min(i, #g.tabs)]) end
  core.dirty()
end

local function reopen()
  local s = core.store
  local c = s.closed[#s.closed]
  if not c then return say("No closed tab to reopen.", true) end
  local home = group()
  for _, g in ipairs(s.groups) do if g.id == c.group then home = g end end
  if home.locked then return say("The group \"" .. home.name .. "\" is locked.", true) end
  table.remove(s.closed)
  s.group = home.id
  add_tab(c.tab, math.max(core.fixed_count + 1, math.min(c.at or math.huge, #home.tabs + 1)))
end

local function add_group(g)
  table.insert(core.store.groups, g)
  core.store.group, ui.want_tab = g.id, g.sel or g.tabs[1].id
  core.dirty()
end

local function renew(g)
  g.id, g.sel, g.locked = core.new_id(), nil, false
  for _, t in ipairs(g.tabs) do t.id = core.new_id() end
  g.sel = g.tabs[1].id
  return g
end

local function export_group(g)
  local dir = core.join(core.data_dir, "exports")
  r.RecursiveCreateDirectory(dir, 0)
  local name, n = g.name:gsub('[/\\:%*%?"<>|%c]', "_"), 1
  local path = core.join(dir, name .. ".json")
  while r.file_exists(path) do n = n + 1 path = core.join(dir, name .. " " .. n .. ".json") end
  local ok, err = core.write(path, core.encode { lolol_tab_group = 1, group = g })
  if not ok then return say("Export failed: " .. tostring(err), true) end
  say("Exported: data/exports/" .. imp.base(path))
  if r.CF_LocateInExplorer then later(function() r.CF_LocateInExplorer(path) end) end
end

local function import_group()
  later(function()
    local ok, path = r.GetUserFileNameForRead(core.join(core.data_dir, "exports", ""), "Import a tab group", "json")
    if not ok then return end
    local good, v = pcall(core.decode, core.read(path) or "")
    local g = good and type(v) == "table" and v.lolol_tab_group and core.clean_group(v.group)
    if not g then return say("This is not a tab group file.", true) end
    add_group(renew(g))
    say("Group imported: " .. g.name)
  end)
end

local function rename(title, value, f) show("Rename", { title = title, value = value, f = f }) end

local function group_menu()
  local s, g = core.store, group()
  if ImGui.MenuItem(ctx, "New group...") then
    rename("Name of the new group", "New group", function(n) add_group(core.default_group(n)) end)
  end
  if ImGui.MenuItem(ctx, "Rename...", nil, false, not g.locked) then rename("Group name", g.name, function(n) g.name = n core.dirty() end) end
  if ImGui.MenuItem(ctx, "Duplicate") then
    local n = core.copy(g)
    n.name = g.name .. " copy"
    add_group(renew(n))
  end
  if ImGui.MenuItem(ctx, "Locked", nil, g.locked) then
    g.locked = not g.locked
    local t = tab()
    if g.locked and not t.fixed then save_search(t) end
    core.dirty()
  end
  ImGui.Separator(ctx)
  if ImGui.MenuItem(ctx, "Export group") then export_group(g) end
  if ImGui.MenuItem(ctx, "Import group...") then import_group() end
  ImGui.Separator(ctx)
  if ImGui.MenuItem(ctx, "Delete...", nil, false, not g.locked and #s.groups > 1) then
    ask { text = "Delete the group \"" .. g.name .. "\" and its " .. #g.tabs - core.fixed_count .. " own tabs?\nFavorites, comments and tags are kept.", yes = "Delete", f = function()
      for i, x in ipairs(s.groups) do if x == g then table.remove(s.groups, i) break end end
      s.group = s.groups[1].id
      ui.want_tab = group().sel
      core.dirty()
    end }
  end
end

-- Dragging is done by ImGui: read the tabs from left to right to know the new order.
local function read_order(g, xs)
  local first = core.fixed_count + 1
  for i = first + 1, #g.tabs do if not xs[i] or not xs[i - 1] or xs[i] == xs[i - 1] then return end end
  local order, moved = {}, false
  for i = first, #g.tabs do order[#order + 1] = { t = g.tabs[i], x = xs[i] } end
  table.sort(order, function(a, b) return a.x < b.x end)
  for k, o in ipairs(order) do
    if g.tabs[first + k - 1] ~= o.t then moved = true end
  end
  if not moved then return end
  for k, o in ipairs(order) do g.tabs[first + k - 1] = o.t end
  core.dirty()
end

local function tab_menu(t, i, g)
  local fixed = frozen(t, g)
  if not t.fixed then
    if ImGui.MenuItem(ctx, "Rename...", nil, false, not fixed) then rename("Tab name", t.name, function(n)
      t.name = n
      if not t.saved then core.keep_search(t) end
      core.dirty()
    end) end
  end
  if not t.fixed then
    local changed = core.search_changed(t)
    if ImGui.MenuItem(ctx, "Update tab", nil, false, changed and not fixed) then save_search(t) end
    if ImGui.MenuItem(ctx, "Reset tab", nil, false, changed and t.saved ~= nil) then reset_search(t) end
    ImGui.Separator(ctx)
  end
  if ImGui.MenuItem(ctx, "Duplicate", nil, false, not g.locked) then ui.tab_todo = function() duplicate(t, i) end end
  if not t.fixed then
    if ImGui.MenuItem(ctx, t.locked and "Unlock closing" or "Lock closing", nil, false, not g.locked) then
      t.locked = not t.locked
      core.dirty()
    end
    if closes(ImGui.BeginMenu(ctx, "Color", not fixed)) then
      local ch, col = ImGui.ColorEdit3(ctx, "##col", t.color or 0x808080, ImGui.ColorEditFlags_NoInputs)
      if ch then t.color = col core.dirty() end
      ImGui.SameLine(ctx)
      if ImGui.Button(ctx, "No color") then t.color = nil core.dirty() end
      ImGui.EndMenu(ctx)
    end
  end
  ImGui.Separator(ctx)
  if ImGui.MenuItem(ctx, "Reopen closed tab", "Ctrl+Shift+T", false, #core.store.closed > 0) then ui.tab_todo = reopen end
  if not t.fixed and ImGui.MenuItem(ctx, "Close tab", nil, false, not no_close(t, g)) then ui.tab_todo = function() close_tab(i) end end
end

local function draw_tabs()
  local g = group()
  local id = g.id .. "." .. (ui.tab_rev or 0) .. "." .. #g.tabs .. (g.locked and "L" or "")
  if ui.tab_bar ~= id then ui.tab_bar, ui.tab_frames, ui.want_tab = id, 0, ui.want_tab or g.sel end
  ui.tab_frames = ui.tab_frames + 1
  local flags = ImGui.TabBarFlags_FittingPolicyScroll | ImGui.TabBarFlags_NoTooltip | (g.locked and 0 or ImGui.TabBarFlags_Reorderable)
  if not ImGui.BeginTabBar(ctx, "##tabs" .. id, flags) then return end
  local close, chosen
  local xs = {}
  for i, t in ipairs(g.tabs) do
    local tf = ui.want_tab == t.id and ImGui.TabItemFlags_SetSelected or 0
    if t.fixed then tf = tf | ImGui.TabItemFlags_Leading end
    if t.saved and core.search_changed(t) then tf = tf | ImGui.TabItemFlags_UnsavedDocument end
    local base = t.color and (t.color << 8) or nil
    ImGui.PushStyleColor(ctx, ImGui.Col_Tab, base and (base | 0x50) or C.bar)
    ImGui.PushStyleColor(ctx, ImGui.Col_TabHovered, base and (base | 0xA0) or C.accent_hi)
    ImGui.PushStyleColor(ctx, ImGui.Col_TabActive, base and (base | 0x90) or C.accent_bg)
    ImGui.PushStyleColor(ctx, ImGui.Col_Text, (t.id == g.sel) and C.bright or C.dim)
    local label = t.name .. "###tab" .. t.id
    local vis, open
    if t.fixed or no_close(t, g) then vis = ImGui.BeginTabItem(ctx, label, nil, tf)
    else vis, open = ImGui.BeginTabItem(ctx, label, true, tf) end
    ImGui.PopStyleColor(ctx, 4)
    if vis then
      chosen = t.id
      ImGui.EndTabItem(ctx)
    end
    xs[i] = ImGui.GetItemRectMin(ctx)
    -- A click on the tab already shown brings its saved search back. Dragging it does not.
    if t.id == g.sel and not ui.want_tab and ImGui.IsItemClicked(ctx, 0) then ui.tab_press = t.id end
    if ui.tab_press == t.id then
      if ImGui.IsMouseDragging(ctx, 0) then ui.tab_press = nil
      elseif not ImGui.IsMouseDown(ctx, 0) then
        ui.tab_press = nil
        if not t.fixed and t.saved and open ~= false and ImGui.IsItemHovered(ctx) then reset_search(t) end
      end
    end
    if closes(ImGui.BeginPopupContextItem(ctx, "tabmenu" .. t.id)) then
      tab_menu(t, i, g)
      ImGui.EndPopup(ctx)
    end
    if open == false then close = i end
    if i == core.fixed_count then
      for _, c in ipairs { ImGui.Col_Tab, ImGui.Col_TabHovered, ImGui.Col_TabActive } do ImGui.PushStyleColor(ctx, c, 0) end
      ImGui.TabItemButton(ctx, " ##separator", ImGui.TabItemFlags_Leading)
      ImGui.PopStyleColor(ctx, 3)
      local x1, y1 = ImGui.GetItemRectMin(ctx)
      local x2, y2 = ImGui.GetItemRectMax(ctx)
      local x = math.floor((x1 + x2) / 2)
      ImGui.DrawList_AddRectFilled(ImGui.GetWindowDrawList(ctx), x - 1, y1 + 1, x + 1, y2 - 3, C.accent)
    end
  end
  ImGui.PushStyleColor(ctx, ImGui.Col_Tab, C.btn)
  ImGui.PushStyleColor(ctx, ImGui.Col_TabHovered, C.accent_hi)
  local plus = ImGui.TabItemButton(ctx, "+##add", ImGui.TabItemFlags_Trailing)
  ImGui.PopStyleColor(ctx, 2)
  hint("New tab with the search and filters on screen.\nRight-click: empty tab, reopen a closed tab.")
  if plus then ui.tab_todo = tab_from_search end
  if closes(ImGui.BeginPopupContextItem(ctx, "addtab")) then
    if ImGui.MenuItem(ctx, "New empty tab", nil, false, not g.locked) then ui.tab_todo = function() add_tab(core.new_tab()) end end
    if ImGui.MenuItem(ctx, "Reopen closed tab", "Ctrl+Shift+T", false, #core.store.closed > 0) then ui.tab_todo = reopen end
    ImGui.EndPopup(ctx)
  end
  ImGui.EndTabBar(ctx)
  if ui.tab_frames > 4 and not g.locked and not ImGui.IsMouseDown(ctx, 0) then read_order(g, xs) end
  if ui.want_tab then
    if chosen == ui.want_tab then ui.want_tab = nil end
  elseif chosen and chosen ~= g.sel then
    g.sel = chosen
    core.dirty()
  end
  if close then close_tab(close) end
  if ui.tab_todo then
    local f = ui.tab_todo
    ui.tab_todo = nil
    f()
  end
end

---------------------------------------------------------------- search and filters
local function combo(id, items, value, w, flags)
  local label = items[1][2]
  for _, it in ipairs(items) do if it[1] == value then label = it[2] end end
  ImGui.SetNextItemWidth(ctx, w)
  local new, changed = value, false
  if closes(ImGui.BeginCombo(ctx, id, label, flags or 0)) then
    for i, it in ipairs(items) do
      if ImGui.Selectable(ctx, it[2] .. "##" .. i, it[1] == value) and it[1] ~= value then new, changed = it[1], true end
    end
    ImGui.EndCombo(ctx)
  end
  return changed, new
end

local function used_tags()
  local tags, seen = {}, {}
  for _, m in pairs(core.store.meta) do
    for _, t in ipairs(m.t or {}) do if not seen[t] then seen[t] = true tags[#tags + 1] = t end end
  end
  table.sort(tags)
  return tags
end

-- Names used by ImGui for keys, with the text REAPER shows for them.
local keylist
local function keys()
  if keylist then return keylist end
  keylist = {}
  local function add(k, txt) keylist[#keylist + 1] = { ImGui["Key_" .. k], txt } end
  for c = 65, 90 do add(string.char(c), string.char(c)) end
  for n = 0, 9 do add(n, tostring(n)) add("Keypad" .. n, "Num " .. n) end
  for n = 1, 12 do add("F" .. n, "F" .. n) end
  for k, txt in pairs { Space = "Space", Enter = "Return", Backspace = "Backspace", Delete = "Delete", Insert = "Insert",
    Home = "Home", End = "End", PageUp = "Page Up", PageDown = "Page Down", LeftArrow = "Left", RightArrow = "Right",
    UpArrow = "Up", DownArrow = "Down", Tab = "Tab", Comma = ",", Period = ".", Minus = "-", Equal = "=", Slash = "/",
    Semicolon = ";", LeftBracket = "[", RightBracket = "]", Backslash = "\\", Apostrophe = "'", GraveAccent = "`" } do add(k, txt) end
  return keylist
end

local function mods_now()
  local m, out, txt = ImGui.GetKeyMods(ctx), 0, ""
  for _, x in ipairs { { ImGui.Mod_Ctrl, 1, "Ctrl+" }, { ImGui.Mod_Alt, 2, "Alt+" }, { ImGui.Mod_Shift, 4, "Shift+" }, { ImGui.Mod_Super, 8, "Win+" } } do
    if m & x[1] ~= 0 then out, txt = out | x[2], txt .. x[3] end
  end
  return out, txt
end

local function key_filter(mod, key, label)
  return { id = mod .. ":" .. key, label = label, test = function(a)
    for _, s in ipairs(a.shorts or {}) do
      local m, k = search.parse_key(s)
      if m == mod and k == key then return true end
    end
    return false
  end }
end

local function capture_key()
  if ImGui.IsKeyPressed(ctx, ImGui.Key_Escape, false) then ui.capture = nil return end
  for _, k in ipairs(keys()) do
    if ImGui.IsKeyPressed(ctx, k[1], false) then
      local m, txt = mods_now()
      local _, plain = search.parse_key(k[2])
      ui.keyfilter, ui.capture = key_filter(m, plain, txt .. k[2]), nil
      return
    end
  end
end

local function draw_filters(t, g)
  local fixed = frozen(t, g)
  local style = ImGui.GetStyleVar(ctx, ImGui.StyleVar_ItemSpacing)
  local bw, sw = em(6.2), em(6.8)
  local changed = core.search_changed(t)
  ImGui.SetNextItemWidth(ctx, -(bw * 2 + style * 2 + (t.fixed and 0 or (sw + style) * 2)))
  if ui.focus_search then ImGui.SetKeyboardFocusHere(ctx) ui.focus_search = nil end
  -- One field per tab: with a shared one, ImGui hands the text being typed to the next tab.
  local ch, q = ImGui.InputTextWithHint(ctx, "##q" .. t.id, "Search a name, comment, tag, path or ID", t.q)
  if ch and not ui.tab_changed then t.q = q core.dirty() end
  if not t.fixed then
    ImGui.SameLine(ctx)
    ImGui.BeginDisabled(ctx, fixed or not changed)
    if active_button("Update tab", changed and not fixed, sw) then save_search(t) end
    ImGui.EndDisabled(ctx)
    hint("Keeps this search and these filters in the tab.")
    ImGui.SameLine(ctx)
    ImGui.BeginDisabled(ctx, not changed or not t.saved)
    if ImGui.Button(ctx, "Reset tab", sw) then reset_search(t) end
    ImGui.EndDisabled(ctx)
    hint("Back to the saved search of the tab.")
  end
  ImGui.SameLine(ctx)
  if ImGui.Button(ctx, "Clear", bw) then t.q, ui.keyfilter = "", nil core.dirty() end
  ImGui.SameLine(ctx)
  if active_button(ui.capture and "Press..." or "Find key", ui.capture or ui.keyfilter, bw) then
    if ui.capture or ui.keyfilter then ui.capture, ui.keyfilter = nil, nil else ui.capture = true end
  end
  hint("Then press a key to see which action uses it. Esc cancels.\nKeys taken by the system cannot be seen here.")
  if ui.capture then capture_key() end

  ImGui.BeginDisabled(ctx, fixed)
  local function set(k, items, w)
    local changed, v = combo("##" .. k, items, t[k], w)
    if changed then t[k] = v core.dirty() end
    ImGui.SameLine(ctx)
  end
  set("section", act.sections, em(10))
  if not t.fixed then set("view", VIEWS, em(10)) end
  set("usage", USAGE, em(9))
  set("kind", KINDS, em(9))
  local n = 0
  for _, k in ipairs { "contains", "short", "state", "tag", "commented" } do if t[k] then n = n + 1 end end
  if active_button(n > 0 and "More (" .. n .. ")" or "More", n > 0) then ImGui.OpenPopup(ctx, "more") end
  if closes(ImGui.BeginPopup(ctx, "more")) then
    local function line(k, items)
      local changed, v = combo("##" .. k, items, t[k], em(16))
      if changed then t[k] = v core.dirty() end
    end
    line("contains", CONTAINS)
    line("short", SHORTS)
    line("state", STATES)
    local ti = { { nil, "Any tag" } }
    for _, x in ipairs(used_tags()) do ti[#ti + 1] = { x, x } end
    line("tag", ti)
    local cc, v = tick_box("With a comment", t.commented or false)
    if cc then t.commented = v or nil core.dirty() end
    if ImGui.Button(ctx, "Reset") then
      for _, k in ipairs { "contains", "short", "state", "tag", "commented" } do t[k] = nil end
      core.dirty()
    end
    ImGui.EndPopup(ctx)
  end
  ImGui.EndDisabled(ctx)
  if no_close(t, g) then
    ImGui.SameLine(ctx)
    if ImGui.Button(ctx, g.locked and "Unlock group" or "Unlock closing") then
      if g.locked then g.locked = false else t.locked = false end
      core.dirty()
    end
    hint(g.locked and "The tabs of a locked group cannot be changed or closed." or "This tab cannot be closed. Its search can still be changed.")
  end
  if t.usage then
    ImGui.SameLine(ctx)
    if ImGui.Button(ctx, "Check again") then usage.reset() end
    hint("Looks again in custom and cycle actions, toolbars, menus, mouse modifiers,\nscripts and settings. Uses inside project files cannot be seen.")
  end
end

---------------------------------------------------------------- table
-- { user id, title, width, hidden at first }. The same table is used by every tab, so the columns are shared.
local COLS = {
  { 1, "Favorite", 24 }, { 2, "Shortcut", 110 }, { 3, "Name", 360 }, { 11, "Type", 72 }, { 4, "State", 50 }, { 5, "ID", 100 },
  { 6, "Path", 220, true }, { 7, "Comment", 240 }, { 8, "Tags", 120, true }, { 9, "Runs", 50, true }, { 10, "Last run", 120, true },
}
local AT, cols = {}, nil

-- The columns are declared in the saved order, with the saved widths. The order of `cols` does not
-- change while the window is open: only what is written in the data file does.
local function saved_columns()
  if cols then return cols end
  local by, done = {}, {}
  cols = {}
  for _, c in ipairs(COLS) do by[c[1]] = c end
  local function add(c, w, hide)
    done[c[1]] = true
    cols[#cols + 1] = { c[1], c[2], w or c[3], hide }
  end
  add(by[1])
  for _, k in ipairs(core.store.columns) do
    if not done[k.id] then add(by[k.id], k.w, k.hide and k.id ~= 3) end
  end
  for _, c in ipairs(COLS) do if not done[c[1]] then add(c, nil, c[4]) end end
  for i, c in ipairs(cols) do AT[c[1]] = i - 1 end
  return cols
end

-- Called with the header cells: reads the place, the width and the visibility of every column.
local function remember_columns()
  local zoom, now = core.store.settings.font / 14, {}
  local last = 0
  for i, c in ipairs(cols) do
    local on = ImGui.TableGetColumnFlags(ctx, i - 1) & ImGui.TableColumnFlags_IsEnabled ~= 0
    local e = { id = c[1], w = c[3], hide = not on }
    if on then
      ImGui.TableSetColumnIndex(ctx, i - 1)
      e.x = i == 1 and -math.huge or (ImGui.GetCursorScreenPos(ctx))
      e.w = math.floor(ImGui.GetContentRegionAvail(ctx) / zoom + 0.5)
      last = e.x
    else e.x = last + 0.5 end
    e.i = i
    now[i] = e
  end
  table.sort(now, function(a, b) if a.x ~= b.x then return a.x < b.x end return a.i < b.i end)
  local old, same = core.store.columns, true
  for i, e in ipairs(now) do
    local o = old[i]
    if not o or o.id ~= e.id or o.w ~= e.w or o.hide ~= e.hide then same = false end
    now[i] = { id = e.id, w = e.w, hide = e.hide }
  end
  if not same then
    core.store.columns = now
    core.dirty()
  end
end

-- Sorting belongs to the tab while the columns are shared: the headers are handled here.
local function draw_headers(t)
  ImGui.TableNextRow(ctx, ImGui.TableRowFlags_Headers)
  for i, c in ipairs(cols) do
    if ImGui.TableSetColumnIndex(ctx, i - 1) then
      local x, y = ImGui.GetCursorScreenPos(ctx)
      local w = ImGui.GetContentRegionAvail(ctx)
      ImGui.PushStyleColor(ctx, ImGui.Col_Text, C.accent)
      ImGui.TableHeader(ctx, c[1] == 1 and "##fav" or c[2])
      ImGui.PopStyleColor(ctx)
      if c[1] ~= 1 then
        local dx, dy = ImGui.GetMouseDragDelta(ctx, ImGui.MouseButton_Left, 0)
        if ImGui.IsItemDeactivated(ctx) and ImGui.IsItemHovered(ctx) and math.abs(dx) + math.abs(dy) < 5 then
          if t.sort.col == c[1] then t.sort = { col = c[1], dir = -t.sort.dir }
          else t.sort = { col = c[1], dir = c[1] >= 9 and c[1] <= 10 and -1 or 1 } end
          core.dirty()
        end
        if t.sort.col == c[1] then
          local s, h = em(0.28), ImGui.GetTextLineHeight(ctx)
          local ax, ay, up = x + w - s - 1, y + h / 2, t.sort.dir > 0 and -1 or 1
          ImGui.DrawList_AddTriangleFilled(ImGui.GetWindowDrawList(ctx), ax - s, ay - up * s * 0.6, ax + s, ay - up * s * 0.6, ax, ay + up * s * 0.6, C.accent)
        end
      end
    end
  end
end

local function draw_star(dl, x, y, s, col, filled)
  local px, py = {}, {}
  for i = 0, 9 do
    local ang, rad = -math.pi / 2 + i * math.pi / 5, i % 2 == 0 and s or s * 0.45
    px[i], py[i] = x + math.cos(ang) * rad, y + math.sin(ang) * rad
  end
  for i = 0, 9 do
    local j = (i + 1) % 10
    if filled then ImGui.DrawList_AddTriangleFilled(dl, x, y, px[i], py[i], px[j], py[j], col)
    else ImGui.DrawList_AddLine(dl, px[i], py[i], px[j], py[j], col) end
  end
end

local function steps_text(a, max)
  local steps = act.content(a.named)
  if not steps then return nil end
  local out = {}
  for i, s in ipairs(steps) do
    if i > max then out[#out + 1] = "... " .. #steps - max .. " more" break end
    out[#out + 1] = i .. ". " .. (s.missing and "! Not found: " or "") .. s.name
  end
  return table.concat(out, "\n")
end

local function row_menu(a)
  local m = core.meta(a.key) or {}
  if ImGui.MenuItem(ctx, "Run", nil, false, not (a.script and a.script.orphan)) then run(a) end
  if ImGui.MenuItem(ctx, m.f and "Remove from favorites" or "Add to favorites") then star(a) end
  if ImGui.MenuItem(ctx, "Edit comment...", "F2") then show("Comment", { a = a, value = a.comment }) end
  if ImGui.MenuItem(ctx, "Tags and color...") then
    show("Tags and color", { a = a, tags = table.concat(m.t or {}, ", "), col = m.col })
  end
  ImGui.Separator(ctx)
  if not a.shorts then act.read_shortcuts(a) end
  if ImGui.MenuItem(ctx, "Add shortcut...") then shortcut_dialog(a, #a.shorts) end
  for i, k in ipairs(a.shorts) do
    if closes(ImGui.BeginMenu(ctx, "Shortcut: " .. k .. "##short" .. i)) then
      if ImGui.MenuItem(ctx, "Edit shortcut...") then shortcut_dialog(a, i - 1) end
      if warn_item(ImGui.MenuItem, "Delete shortcut...") then shortcut_delete(a, i - 1) end
      ImGui.EndMenu(ctx)
    end
  end
  ImGui.Separator(ctx)
  if ImGui.MenuItem(ctx, "Copy name") then copy_text(a.name) say("Name copied") end
  if ImGui.MenuItem(ctx, "Copy command ID") then copy_text(a.cmd) say("Copied: " .. a.cmd) end
  if a.script and ImGui.MenuItem(ctx, "Copy path") then copy_text(a.script.abs) say("Path copied") end
  ImGui.Separator(ctx)
  if ImGui.MenuItem(ctx, "Details") then core.store.settings.detail = true core.dirty() end
  if a.script then
    if ImGui.MenuItem(ctx, "Open script folder") then open_folder(a) end
    if ImGui.MenuItem(ctx, "Open in editor") then open_editor(a) end
  elseif a.kind == "cycle" then
    if ImGui.MenuItem(ctx, "Edit...", "native SWS") then edit_native(a) end
  end
  if ImGui.MenuItem(ctx, "Find in the native list (copies the name)") then native_list(a) end
  ImGui.Separator(ctx)
  if m.trash then
    if ImGui.MenuItem(ctx, "Show again") then show_again(a) end
  elseif ImGui.MenuItem(ctx, "Hide here") then hide(a) end
  if a.script then
    if warn_item(ImGui.MenuItem, "Remove from action list...") then ask_remove({ a }) end
    local _, _, _, me = r.get_action_context()
    local can = not a.script.orphan and not a.script.away and not (a.id == me and a.sec == 0)
    if warn_item(ImGui.MenuItem, "Remove and delete file...", nil, false, can) then ask_remove({ a }, true) end
  end
end

local function rows_menu(list)
  dim(#list .. " actions selected")
  ImGui.Separator(ctx)
  local function each(f)
    for _, a in ipairs(list) do
      f(core.meta(a.key, true))
      core.tidy_meta(a.key)
      act.refresh_text(a)
    end
    act.touch()
  end
  if ImGui.MenuItem(ctx, "Add to favorites") then each(function(m) m.f = true end) end
  if ImGui.MenuItem(ctx, "Remove from favorites") then each(function(m) m.f = nil end) end
  if ImGui.MenuItem(ctx, "Add a tag...") then
    rename("Tag to add to " .. #list .. " actions", "", function(tag)
      tag = core.trim((tag:gsub(",", " ")))
      if tag == "" then return end
      each(function(m)
        m.t = m.t or {}
        for _, x in ipairs(m.t) do if x == tag then return end end
        m.t[#m.t + 1] = tag
      end)
    end)
  end
  local tags, seen = {}, {}
  for _, a in ipairs(list) do
    local m = core.meta(a.key)
    for _, x in ipairs(m and m.t or {}) do if not seen[x] then seen[x] = true tags[#tags + 1] = x end end
  end
  table.sort(tags)
  local function without(m, tag)
    local keep = {}
    for _, x in ipairs(m.t or {}) do if x ~= tag then keep[#keep + 1] = x end end
    m.t = #keep > 0 and keep or nil
  end
  if closes(ImGui.BeginMenu(ctx, "Remove a tag", #tags > 0)) then
    for i, x in ipairs(tags) do
      if ImGui.MenuItem(ctx, x .. "##" .. i) then each(function(m) without(m, x) end) end
    end
    ImGui.EndMenu(ctx)
  end
  if ImGui.MenuItem(ctx, "Remove all tags...", nil, false, #tags > 0) then
    ask { text = "Remove all the tags of these " .. #list .. " actions?\n\n" .. table.concat(tags, ", "), yes = "Remove tags",
      f = function() each(function(m) m.t = nil end) end }
  end
  if ImGui.MenuItem(ctx, "Copy command IDs") then
    local out = {}
    for i, a in ipairs(list) do out[i] = a.cmd end
    copy_text(table.concat(out, "\n"))
    say(#list .. " IDs copied")
  end
  ImGui.Separator(ctx)
  if tab().view == "trash" then
    if ImGui.MenuItem(ctx, "Show again") then each(function(m) m.trash = nil end) end
  elseif ImGui.MenuItem(ctx, "Hide here") then hide_many(list) end
  local scripts = 0
  for _, a in ipairs(list) do if a.script then scripts = scripts + 1 end end
  if scripts > 0 and warn_item(ImGui.MenuItem, "Remove from action list...") then ask_remove(list) end
end

local function plain(s) ImGui.Text(ctx, s) end

-- F2: writes in the Comment cell, or in the dialog when the cell cannot be used.
local function write_comment(a)
  if ui.cells and ui.cells[7] and not a.comment:find("\n") then
    ui.edit = { key = a.key, col = 7, text = a.comment, old = a.comment, first = true }
    ui.reveal = true
  else show("Comment", { a = a, value = a.comment }) end
end

-- Comment and Tags cells: a double-click opens a field in place of the text. Returns true while it is open.
local function edit_cell(a, col, save)
  local x = ImGui.GetCursorScreenPos(ctx)
  ui.cells_next[col] = { x, x + ImGui.GetContentRegionAvail(ctx) }
  local e = ui.edit
  if not e or e.key ~= a.key or e.col ~= col then return false end
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_FramePadding, 2, 0)
  ImGui.SetNextItemWidth(ctx, -1)
  if e.first then ImGui.SetKeyboardFocusHere(ctx) end
  local ch, s = ImGui.InputText(ctx, "##cell" .. col, e.text)
  ImGui.PopStyleVar(ctx)
  if ch then e.text = s end
  if ImGui.IsKeyPressed(ctx, ImGui.Key_Escape, false) then ui.edit = nil
  elseif not e.first and ImGui.IsItemDeactivated(ctx) then
    ui.edit = nil
    if core.trim(e.text) ~= core.trim(e.old) then save(a, core.trim(e.text)) end
  end
  e.first = nil
  return true
end

local function draw_row(a, now, t)
  -- Files may have been deleted in another window: look again when this one gets the keyboard back.
  if a.script and ui.look_at and (a.script.seen or 0) < ui.look_at then act.missing(a) end
  local m, dl = core.meta(a.key), ui.dl
  ImGui.TableNextRow(ctx)
  ImGui.TableSetColumnIndex(ctx, AT[1])
  local x, y = ImGui.GetCursorScreenPos(ctx)
  local h = ImGui.GetTextLineHeight(ctx)
  local isel = ui.multi[a.key] or false
  local dim = isel and plain or dim -- gray text is hard to read on a selected row
  -- While a cell of this row is edited, its field must get the clicks.
  local sf = ImGui.SelectableFlags_SpanAllColumns | ImGui.SelectableFlags_AllowDoubleClick
  if ui.edit and ui.edit.key == a.key then sf = sf | ImGui.SelectableFlags_AllowOverlap end
  -- The mouse is seen even through the window of another program: no highlight without the focus.
  if not ui.focused then ImGui.PushStyleColor(ctx, ImGui.Col_HeaderHovered, isel and C.accent_bg or 0) end
  local hit = ImGui.Selectable(ctx, "##" .. a.key, isel, sf)
  if not ui.focused then ImGui.PopStyleColor(ctx) end
  local over = ImGui.IsItemHovered(ctx)
  local hover = over and ui.focused
  local mx = ImGui.GetMousePos(ctx)
  local mods = hit and ImGui.GetKeyMods(ctx) or 0
  local cell
  for col, c in pairs(hit and ui.cells or {}) do if mx >= c[1] and mx < c[2] then cell = col end end
  if hit and mods & ImGui.Mod_Ctrl ~= 0 then
    toggle_row(a)
  elseif hit and mods & ImGui.Mod_Shift ~= 0 then range_to(a)
  elseif hit then
    pick(a)
    if mx < x + h * 1.3 then
      if not ImGui.IsMouseDoubleClicked(ctx, 0) then star(a) end
    elseif ImGui.IsMouseDoubleClicked(ctx, 0) then
      -- A double-click runs the action in the Name column only. It opens a text cell, and does nothing elsewhere.
      local name = ui.name_cell
      if cell then
        local old = cell == 7 and a.comment or a.tags
        ui.edit = { key = a.key, col = cell, text = old, old = old, first = true }
      elseif mods == 0 and name and mx >= name[1] and mx < name[2] then
        run(a)
      end
    end
  end
  if over and ImGui.IsMouseClicked(ctx, 1) then
    if not ui.multi[a.key] then pick(a) end
    ui.row_menu = true
  end
  if m and m.col then ImGui.DrawList_AddRectFilled(dl, x - 3, y, x, y + h, (m.col << 8) | 0xFF) end
  if m and m.f then draw_star(dl, x + h * 0.6, y + h * 0.5, h * 0.42, C.star, true)
  elseif hover then draw_star(dl, x + h * 0.6, y + h * 0.5, h * 0.42, C.dim, false) end

  local bad = a.script and (a.script.orphan or a.script.away)
  -- file no longer there: greyed line (a selected line stays easy to read)
  local grey = a.script and a.script.orphan and not isel
  if grey then ImGui.PushStyleVar(ctx, ImGui.StyleVar_Alpha, core.store.settings.greyed / 100) end
  if ImGui.TableSetColumnIndex(ctx, AT[2]) then
    if not a.shorts then act.read_shortcuts(a) end
    ImGui.Text(ctx, a.short_txt)
  end
  if ImGui.TableSetColumnIndex(ctx, AT[3]) then
    local nx = ImGui.GetCursorScreenPos(ctx)
    ui.name_next = { nx, nx + ImGui.GetContentRegionAvail(ctx) }
    if bad then ImGui.TextColored(ctx, C.warn, "! " .. a.name)
    elseif a.has and a.has.missing then ImGui.TextColored(ctx, C.warn, "! " .. a.name)
    elseif m and m.col then ImGui.TextColored(ctx, (m.col << 8) | 0xFF, a.name)
    else ImGui.Text(ctx, a.name) end
  end
  if ImGui.TableSetColumnIndex(ctx, AT[11]) then dim(act.type_name[a.kind]) end
  if ImGui.TableSetColumnIndex(ctx, AT[4]) then
    local s = act.state(a, now)
    if s == 1 or s == 0 then
      local sx, sy = ImGui.GetCursorScreenPos(ctx)
      ImGui.DrawList_AddRectFilled(dl, sx - 3, sy, sx + ImGui.GetContentRegionAvail(ctx) + 3, sy + h, s == 1 and C.on or C.off)
      ImGui.TextColored(ctx, C.state_text, s == 1 and "on" or "off")
    end
  end
  if ImGui.TableSetColumnIndex(ctx, AT[5]) then dim(a.cmd) end
  if ImGui.TableSetColumnIndex(ctx, AT[6]) and a.path ~= "" then
    if bad then ImGui.TextColored(ctx, C.warn, a.path)
    else ImGui.Text(ctx, a.path) end
  end
  if ImGui.TableSetColumnIndex(ctx, AT[7]) then
    if not edit_cell(a, 7, set_comment) then ImGui.Text(ctx, (a.comment:gsub("\n", " "))) end
  end
  if ImGui.TableSetColumnIndex(ctx, AT[8]) then
    if not edit_cell(a, 8, set_tags) then ImGui.Text(ctx, a.tags) end
  end
  local e = core.store.runs[a.key]
  if ImGui.TableSetColumnIndex(ctx, AT[9]) and e then ImGui.Text(ctx, tostring(e.n)) end
  if ImGui.TableSetColumnIndex(ctx, AT[10]) and e then ImGui.Text(ctx, os.date("%Y-%m-%d %H:%M", e.last)) end
  if grey then ImGui.PopStyleVar(ctx) end

  if hover and not ui.edit then
    local tip
    if a.kind == "custom" or a.kind == "cycle" then tip = steps_text(a, 20) end
    if a.comment ~= "" then tip = a.comment .. (tip and "\n\n" .. tip or "") end
    if bad then tip = a.path .. (tip and "\n\n" .. tip or "") end
    if tip then
      if ui.tip_key ~= a.key then ui.tip_key, ui.tip_at = a.key, now end
      if now - ui.tip_at > 0.6 then ImGui.SetTooltip(ctx, tip) end
    end
  end
end

local function draw_table(t, h)
  local S = act.section(t.section)
  act.work(S)
  if not S.ready then
    ui.list = {}
    if ImGui.BeginChild(ctx, "##loading", 0, h) then
      ImGui.Spacing(ctx)
      dim("Reading actions... " .. S.count)
      ImGui.EndChild(ctx)
    end
    return
  end
  if t.usage and not (usage.work() and S.keys_ready) then
    ui.list, ui.count = {}, nil
    if ImGui.BeginChild(ctx, "##checking", 0, h) then
      ImGui.Spacing(ctx)
      scanning("Checking where actions are used...")
      ImGui.EndChild(ctx)
    end
    return
  end
  local list, approx = search.results(S, t, ui.keyfilter)
  ui.list = list
  ui.count, ui.approx, ui.total = #list, approx, #S.list

  if #list == 0 then
    local why = { fav = "No favorite yet: click at the left of an action to add a star.", recent = "No action was run from this window yet.",
      orphan = "No orphan script.", broken = "No custom action with missing steps.", trash = "Nothing is hidden." }
    local filtered = t.q ~= "" or ui.keyfilter
    for _, k in ipairs(FILTERS) do if t[k] then filtered = true end end
    ImGui.AlignTextToFramePadding(ctx)
    ImGui.Text(ctx, not filtered and why[t.view] or "Nothing matches this search and these filters.")
    ImGui.SameLine(ctx)
    if ImGui.Button(ctx, "Show all actions") then ui.tab_todo = show_all end
    h = h - ImGui.GetFrameHeight(ctx) - 5
  end

  local F = ImGui
  saved_columns()
  local flags = F.TableFlags_NoSavedSettings | F.TableFlags_ScrollY | F.TableFlags_ScrollX | F.TableFlags_RowBg | F.TableFlags_Resizable | F.TableFlags_Reorderable
    | F.TableFlags_Hideable | F.TableFlags_BordersInnerV | F.TableFlags_SizingFixedFit
  ui.cells_next, ui.name_next = {}, nil
  ui.focused = ImGui.IsWindowFocused(ctx, ImGui.FocusedFlags_AnyWindow)
  if ImGui.BeginTable(ctx, "##actions", #cols, flags, 0, h) then
    ImGui.TableSetupScrollFreeze(ctx, 1, 1)
    for _, c in ipairs(cols) do
      local cf = F.TableColumnFlags_WidthFixed
      if c[1] == 1 then cf = cf | F.TableColumnFlags_NoHide | F.TableColumnFlags_NoReorder | F.TableColumnFlags_NoResize end
      if c[1] == 3 then cf = cf | F.TableColumnFlags_NoHide end
      if c[4] then cf = cf | F.TableColumnFlags_DefaultHide end
      ImGui.TableSetupColumn(ctx, c[2], cf, c[3] * core.store.settings.font / 14, c[1])
    end
    draw_headers(t)
    ui.col_frames = (ui.col_frames or 0) + 1
    if ui.col_frames > 5 and not ImGui.IsMouseDown(ctx, 0) then remember_columns() end
    -- One table for all tabs: put back the scroll position of the tab that is now shown.
    if ui.scroll_tab ~= t.id then ui.scroll_tab, ui.scroll_wait = t.id, 3 end
    if ui.scroll_wait > 0 then
      ui.scroll_wait = ui.scroll_wait - 1
      ImGui.SetScrollY(ctx, t.scroll or 0)
    else
      local y = math.floor(ImGui.GetScrollY(ctx))
      if y ~= (t.scroll or 0) then t.scroll = y core.dirty() end
    end
    ui.dl = ImGui.GetWindowDrawList(ctx)
    local row_h = ImGui.GetTextLineHeight(ctx) + 2 * select(2, ImGui.GetStyleVar(ctx, ImGui.StyleVar_CellPadding))
    if ui.goto_row and ui.scroll_wait == 0 then
      ui.goto_row = nil
      ui.reveal = true
    end
    if ui.reveal then
      for i, a in ipairs(list) do
        if ui.sel and a.key == ui.sel.key then
          local y, vis = (i - 1) * row_h, h - row_h * 2.5
          local top = ImGui.GetScrollY(ctx)
          if y < top then ImGui.SetScrollY(ctx, y) elseif y > top + vis then ImGui.SetScrollY(ctx, y - vis) end
        end
      end
      ui.reveal = nil
    end
    if not (ui.clipper and ImGui.ValidatePtr(ui.clipper, "ImGui_ListClipper*")) then ui.clipper = ImGui.CreateListClipper(ctx) end
    local now = r.time_precise()
    ImGui.ListClipper_Begin(ui.clipper, #list, row_h)
    while ImGui.ListClipper_Step(ui.clipper) do
      local first, last = ImGui.ListClipper_GetDisplayRange(ui.clipper)
      for i = first + 1, math.min(last, #list) do draw_row(list[i], now, t) end
    end
    ImGui.EndTable(ctx)
  end
  ui.cells, ui.name_cell = ui.cells_next, ui.name_next

  -- keyboard: arrows move the selection, F2 writes a comment; no key runs an action
  if ImGui.IsWindowFocused(ctx, ImGui.FocusedFlags_ChildWindows) and not modal and not ui.edit and not ui.capture and #list > 0 then
    local step = ImGui.IsKeyPressed(ctx, ImGui.Key_DownArrow) and 1 or ImGui.IsKeyPressed(ctx, ImGui.Key_UpArrow) and -1
      or ImGui.IsKeyPressed(ctx, ImGui.Key_PageDown) and 20 or ImGui.IsKeyPressed(ctx, ImGui.Key_PageUp) and -20
    if step then
      local at = 0
      for i, a in ipairs(list) do if ui.sel and a.key == ui.sel.key then at = i break end end
      pick(list[math.max(1, math.min(#list, at == 0 and 1 or at + step))])
      ui.reveal = true
    end
    if not ImGui.IsAnyItemActive(ctx) and ImGui.IsKeyPressed(ctx, ImGui.Key_F2, false) and ImGui.GetKeyMods(ctx) == 0 then
      for _, a in ipairs(list) do if ui.sel and a.key == ui.sel.key then write_comment(a) break end end
    end
    if not ImGui.IsAnyItemActive(ctx) and ImGui.IsKeyPressed(ctx, ImGui.Key_A, false) and ImGui.GetKeyMods(ctx) == ImGui.Mod_Ctrl then
      ui.multi = {}
      for _, a in ipairs(list) do ui.multi[a.key] = true end
      if not ui.sel then ui.sel = { sec = list[1].sec, key = list[1].key } end
    end
  end
end

---------------------------------------------------------------- details
local function draw_detail(h)
  ImGui.PushStyleColor(ctx, ImGui.Col_ChildBg, C.bar)
  if ImGui.BeginChild(ctx, "##detail", 0, h, ImGui.ChildFlags_Border) then
    local a = selected()
    if not a then dim("Select an action to see its shortcuts and its content.")
    else
      ImGui.TextColored(ctx, C.accent, a.name)
      local info = a.script and not (a.script.orphan or a.script.away) and details.get(a)
      if info then
        if info.desc then ImGui.TextWrapped(ctx, info.desc) else dim("This script has no description in its file.") end
      elseif a.kind == "native" or a.kind == "ext" then dim("REAPER gives only the name of this action, no description.") end
      dim(act.type_name[a.kind] .. ", ID")
      ImGui.SameLine(ctx)
      ImGui.Text(ctx, a.cmd)
      ImGui.SameLine(ctx)
      if ImGui.SmallButton(ctx, "Copy") then copy_text(a.cmd) say("Copied: " .. a.cmd) end
      if a.script then
        dim("Path")
        ImGui.SameLine(ctx)
        if info then ImGui.Text(ctx, a.script.abs) else ImGui.TextColored(ctx, C.warn, a.path) end
        ImGui.SameLine(ctx)
        if ImGui.SmallButton(ctx, "Open folder") then open_folder(a) end
        if info and info.folder then
          dim("Folder")
          ImGui.SameLine(ctx)
          ImGui.Text(ctx, info.folder)
          if info.subs then
            dim("Subfolders")
            ImGui.SameLine(ctx)
            ImGui.Text(ctx, info.subs)
          end
        end
        if info and info.stored then
          dim("Storage found in the code (an indication, not a certainty)")
          if #info.stored == 0 then ImGui.BulletText(ctx, "Nothing found") end
          for _, s in ipairs(info.stored) do ImGui.BulletText(ctx, s) end
        end
      end
      if not a.shorts then act.read_shortcuts(a) end
      ImGui.AlignTextToFramePadding(ctx)
      dim("Shortcuts")
      ImGui.SameLine(ctx)
      if ImGui.SmallButton(ctx, "Add...") then shortcut_dialog(a, #a.shorts) end
      native_tag()
      for i, s in ipairs(a.shorts) do
        ImGui.PushID(ctx, "sc" .. i)
        ImGui.Bullet(ctx)
        ImGui.Text(ctx, s)
        ImGui.SameLine(ctx, em(14))
        if ImGui.SmallButton(ctx, "Edit...") then shortcut_dialog(a, i - 1) end
        native_tag()
        ImGui.SameLine(ctx)
        if warn_item(ImGui.SmallButton, "Delete...") then shortcut_delete(a, i - 1) end
        ImGui.PopID(ctx)
      end
      if a.comment ~= "" then
        dim("Comment")
        ImGui.TextWrapped(ctx, a.comment)
      end
      local m = core.meta(a.key)
      if m and m.trash then dim("Hidden here since " .. os.date("%Y-%m-%d", tonumber(m.trash.at) or 0)) end
      local kind = usage.kinds[a.kind]
      if kind and ui.want_usage == a.key then
        if usage.work() then ui.want_usage = nil else scanning("Checking where it is used...") end
      end
      local used = usage.of(a)
      if #used > 0 then
        dim("Used in")
        for k, u in ipairs(used) do
          if k > 30 then ImGui.BulletText(ctx, "... " .. #used - 30 .. " more") break end
          ImGui.BulletText(ctx, u)
        end
      elseif kind and usage.valid() then
        dim(#a.shorts > 0 and "No other use found than its shortcut" or "No use found (project files cannot be checked)")
      end
      if kind and not usage.valid() and ui.want_usage ~= a.key then
        if ImGui.SmallButton(ctx, "Find all uses") then ui.want_usage = a.key end
        hint("Looks in toolbars, menus, mouse modifiers, scripts and settings.")
      end
      local steps = act.content(a.named)
      if steps then
        dim("Contains")
        for i, s in ipairs(steps) do
          if s.missing then ImGui.TextColored(ctx, C.warn, i .. ". ! Not found: " .. s.name)
          else ImGui.Text(ctx, i .. ". " .. s.name) end
        end
      end
    end
    ImGui.EndChild(ctx)
  end
  ImGui.PopStyleColor(ctx)
end

---------------------------------------------------------------- key map
local function build_keys(S)
  local map, other = {}, {}
  for _, a in ipairs(S.list) do
    for _, s in ipairs(a.shorts or {}) do
      local m, k = search.parse_key(s)
      local id = m .. ":" .. k
      map[id] = map[id] or {}
      table.insert(map[id], a)
      other[#other + 1] = { s = s, a = a, low = core.norm(s .. " " .. a.name) }
    end
  end
  table.sort(other, function(x, y) if x.low ~= y.low then return x.low < y.low end return x.a.id < y.a.id end)
  return { map = map, list = other, S = S, v = act.version }
end

local MODS = { { 0, "None" }, { 1, "Ctrl" }, { 2, "Alt" }, { 4, "Shift" }, { 3, "Ctrl+Alt" }, { 5, "Ctrl+Shift" }, { 6, "Alt+Shift" }, { 7, "Ctrl+Alt+Shift" } }
local function key_rows()
  local out = {}
  for c = 65, 90 do out[#out + 1] = string.char(c) end
  for n = 0, 9 do out[#out + 1] = tostring(n) end
  for n = 1, 12 do out[#out + 1] = "F" .. n end
  for _, k in ipairs { "Space", "Return", "Delete", "Insert", "Home", "End", "Left", "Right", "Up", "Down" } do out[#out + 1] = k end
  for n = 0, 9 do out[#out + 1] = "Num " .. n end
  return out
end

local function go_to(a)
  show_all(a.sec)
  pick(a)
  ui.goto_row = 6
end

local function modal_keymap(d)
  local S = cur()
  act.work(S)
  if not S.keys_ready then dim("Reading shortcuts...") return end
  if not d.k or d.k.S ~= S or d.k.v ~= act.version then d.k = build_keys(S) end
  dim("Section: " .. act.section_name[S.id] .. ". Green keys are free. Click a used key to find its action.")
  local _, ah = ImGui.GetContentRegionAvail(ctx)
  local h = ah - ImGui.GetFrameHeight(ctx) - 10
  if ImGui.BeginTabBar(ctx, "##km") then
    if ImGui.BeginTabItem(ctx, "Keyboard") then
      if ImGui.BeginTable(ctx, "##keys", #MODS + 1, ImGui.TableFlags_ScrollY | ImGui.TableFlags_Borders, 0, h - ImGui.GetFrameHeight(ctx) - 6) then
        ImGui.TableSetupScrollFreeze(ctx, 1, 1)
        ImGui.TableSetupColumn(ctx, "Key", ImGui.TableColumnFlags_WidthFixed, em(5))
        for _, m in ipairs(MODS) do ImGui.TableSetupColumn(ctx, m[2]) end
        ImGui.TableHeadersRow(ctx)
        for _, k in ipairs(key_rows()) do
          ImGui.TableNextRow(ctx)
          ImGui.TableSetColumnIndex(ctx, 0)
          ImGui.Text(ctx, k)
          local _, plain = search.parse_key(k)
          for i, m in ipairs(MODS) do
            ImGui.TableSetColumnIndex(ctx, i)
            local used = d.k.map[m[1] .. ":" .. plain]
            if used then
              if ImGui.Selectable(ctx, used[1].name:gsub("^%a+: ", "") .. "##" .. k .. i) then go_to(used[1]) ImGui.CloseCurrentPopup(ctx) modal = nil end
              if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, used[1].name) end
            else
              ImGui.TableSetBgColor(ctx, ImGui.TableBgTarget_CellBg, C.free)
            end
          end
        end
        ImGui.EndTable(ctx)
      end
      ImGui.EndTabItem(ctx)
    end
    if ImGui.BeginTabItem(ctx, "All shortcuts") then
      ImGui.SetNextItemWidth(ctx, -1)
      local ch, q = ImGui.InputTextWithHint(ctx, "##kq", "Search a key, MIDI message or action", d.q or "")
      if ch or not d.list or d.of ~= d.k then
        d.q, d.list, d.of = q, {}, d.k
        local w = core.norm(q)
        for _, e in ipairs(d.k.list) do if e.low:find(w, 1, true) then d.list[#d.list + 1] = e end end
      end
      if ImGui.BeginChild(ctx, "##kl", 0, h - ImGui.GetFrameHeight(ctx) * 2 - 12) then
        if not (ui.clip2 and ImGui.ValidatePtr(ui.clip2, "ImGui_ListClipper*")) then ui.clip2 = ImGui.CreateListClipper(ctx) end
        ImGui.ListClipper_Begin(ui.clip2, #d.list)
        while ImGui.ListClipper_Step(ui.clip2) do
          local a, b = ImGui.ListClipper_GetDisplayRange(ui.clip2)
          for i = a + 1, math.min(b, #d.list) do
            local e = d.list[i]
            if ImGui.Selectable(ctx, e.s .. "##" .. i) then go_to(e.a) ImGui.CloseCurrentPopup(ctx) modal = nil end
            ImGui.SameLine(ctx, em(16))
            dim(e.a.name)
          end
        end
        ImGui.EndChild(ctx)
      end
      ImGui.EndTabItem(ctx)
    end
    ImGui.EndTabBar(ctx)
  end
  close_button()
end

---------------------------------------------------------------- other windows
local function buttons(yes, f)
  ImGui.Spacing(ctx)
  local enter = ImGui.IsKeyPressed(ctx, ImGui.Key_Enter, false) and not ImGui.IsWindowAppearing(ctx)
  if active_button(yes, true) or (enter and modal and modal.enter) then
    local done = modal
    if f() ~= false and modal == done then ImGui.CloseCurrentPopup(ctx) modal = nil end
    return
  end
  ImGui.SameLine(ctx)
  if ImGui.Button(ctx, "Cancel") or ui.esc_cancel then ImGui.CloseCurrentPopup(ctx) modal = nil end
end

local function wrapped(s)
  ImGui.PushTextWrapPos(ctx, em(34))
  ImGui.Text(ctx, s)
  ImGui.PopTextWrapPos(ctx)
end

local HELP = {
  { "List", "Click selects. To run an action: double-click its name, the Run button or Run in the right-click menu. No key does it, and no double-click in the other columns. Ctrl or Shift + click selects several rows, Ctrl+A all of them. Right-click opens the menu. Click an empty star to add a favorite. Double-click a Comment or Tags cell to write in it; F2 writes the comment of the selected row, Enter keeps it and Escape cancels. A ! in front of a name means that the file of the script, or a step of the custom action, is missing. Click a header to sort, right-click it to show or hide columns. Columns are the same in every tab." },
  { "Read-only mode", "On by default. While it is on, this window cannot change shortcuts, add scripts or remove scripts. Running an action always works, exactly like in the native list. The word native marks what REAPER does in its own windows; an orange ! marks what this script changes in REAPER by itself." },
  { "Backup", "Before the first change of a session, reaper-kb.ini (shortcuts, custom actions, list of scripts) is copied in the data folder, with the date in its name. Only one copy is kept." },
  { "Search", "Same syntax as the native list. Words can be in any order. It looks in the name, ID, comment, tags and path. Accents do not matter.", {
    { "mute item", "both words, in any order" }, { "mute NOT track", "mute, without track" }, { "mute OR solo", "one or the other" },
    { "insert ( item OR media )", "group: keep a space on each side of ( and )" }, { '"mute"', "whole word only, not unmute" },
    { '"mute item"', "these words together, in this order" }, { "^item", "text that starts with item" }, { "item$", "text that ends with item" } },
    "NOT and OR must be in capitals. Like in the native list, some words have synonyms: open also finds show, view and display; write \"open\" in quotes for this word only. You can add your own synonyms in Settings. If nothing is found, close spellings are tried. Both are only for plain words: not in quotes, with ^ or $, or after NOT." },
  { "Tabs", "All, Favorites and Recent are always there. Drag the other tabs to move them, right-click them for more. Type a search and click + to keep it in a new tab. A tab always comes back with its saved search: if you change it, a dot appears: Update tab keeps the change, Reset tab or a click on the tab undoes it. The search text of All, Favorites and Recent is cleared when you leave them. Lock closing, in the right-click menu, only protects a tab from being closed. Ctrl+Shift+T reopens the last closed tab. Groups hold sets of tabs; in a locked group, tabs cannot be changed, moved or closed." },
  { "New action", "Load ReaScript works like in the native list: the scripts are added from where they are, in the section on screen. Nothing is copied or moved, so do not delete or move these files later. You can also drop scripts on this window, or a folder: the scripts directly in it are added, not those of its subfolders. New ReaScript asks for a name and a place, then opens the empty file in your text editor. An existing file is never overwritten. Choosing several files, or New ReaScript from here, needs the js_ReaScriptAPI extension; without it the native list opens for New ReaScript." },
  { "Colors", "The REAPER theme of this window is made from the colors of your REAPER theme, read when the window opens. Other themes are in Settings." },
  { "Usage", "No use found lists the scripts, custom actions and cycle actions that have no shortcut and whose ID was not found in other custom or cycle actions, toolbars, menus, mouse modifiers, scripts, settings and OSC files. It does not see uses inside project files, or actions you run by hand. Details shows where an action is used." },
  { "Dock", "Right-click an empty area or the title bar, or use Settings, to dock, undock or close the window. Escape closes one thing at a time: a text being typed, a menu, a dialog, then this window when it is not docked. A window with a grey title bar has not the keyboard: Escape does not close it. Moving the window does not dock it, unless you hold Shift. It opens again where it was." },
  { "Hide and remove", "Hide here only hides an action in this window: the Hidden tab lists them, and Show again brings them back. Remove from action list takes a script out of the list of REAPER; its file stays on the disk. Remove and delete file also moves the file to the trash of the system, never more: it first says if the script is used elsewhere, and refuses when another script uses this file. Only that file is moved, not its folder. Removed actions are written in data/removed_actions.txt." },
  { "Not possible from a script", "Creating or deleting custom actions and cycle actions, and importing or exporting key maps. Use the native windows for that." },
}

-- Green check, drawn: the font may not have this sign.
local function good_line(s)
  local x, y = ImGui.GetCursorScreenPos(ctx)
  local h, dl = ImGui.GetTextLineHeight(ctx), ImGui.GetWindowDrawList(ctx)
  ImGui.DrawList_AddRectFilled(dl, x, y, x + h, y + h, C.on, 3)
  ImGui.DrawList_AddLine(dl, x + h * 0.24, y + h * 0.54, x + h * 0.42, y + h * 0.74, C.state_text, math.max(1.5, h * 0.12))
  ImGui.DrawList_AddLine(dl, x + h * 0.42, y + h * 0.74, x + h * 0.76, y + h * 0.28, C.state_text, math.max(1.5, h * 0.12))
  ImGui.Dummy(ctx, h, h)
  ImGui.SameLine(ctx)
  ImGui.Text(ctx, s)
end

-- Remove from action list / Remove and delete file. The uses are looked for first, then shown.
local function uses_box(d, known)
  if ImGui.BeginChild(ctx, "##gone", em(38), em(#d.list == 1 and 8 or 15), ImGui.ChildFlags_Border) then
    for _, a in ipairs(d.list) do
      ImGui.Text(ctx, a.name)
      if a.short_txt and a.short_txt ~= "" then ImGui.TextColored(ctx, C.warn, "    ! Shortcut lost: " .. a.short_txt) end
      if known then
        local used = usage.of(a)
        for k, u in ipairs(used) do
          if k > 5 then ImGui.TextColored(ctx, C.warn, "    ! ... " .. #used - 5 .. " more") break end
          ImGui.TextColored(ctx, C.warn, "    ! " .. u)
        end
      end
    end
    ImGui.EndChild(ctx)
  end
end

-- The answer first: can this script be deleted?
local function delete_answer(a)
  local used, on = usage.elsewhere(a), act.state(a) == 1
  if #used == 0 and not on then good_line("You can delete it: not used anywhere else")
  elseif #used == 0 then ImGui.TextColored(ctx, C.warn, "! Not used anywhere else, but its State is on: stop it first")
  else
    ImGui.TextColored(ctx, C.warn, "! Used elsewhere: this will stop working")
    if ImGui.BeginChild(ctx, "##gone", em(38), em(8), ImGui.ChildFlags_Border) then
      for _, u in ipairs(used) do ImGui.Text(ctx, u) end
      ImGui.EndChild(ctx)
    end
    if on then ImGui.TextColored(ctx, C.warn, "! Its State is on: stop it first") end
  end
  dim("Not checked: project files, and controllers or programs outside REAPER")
end

local function modal_remove(d, delete)
  local known = usage.work()
  if delete then
    if known then delete_answer(d.list[1]) else scanning("Checking where it is used...") end
    ImGui.Spacing(ctx)
    wrapped("This script leaves the action list and its file goes to the trash of the system:\n" .. d.list[1].script.abs)
  else
    wrapped((#d.list == 1 and "This script leaves" or #d.list .. " scripts leave") .. " the action list of REAPER. Files stay on the disk.")
    wrapped("Shortcuts are lost and toolbar buttons stop working, also in the native list."
      .. (d.other > 0 and "\n" .. d.other .. " other action(s) are not changed: only the native windows can delete them." or ""))
    uses_box(d, known)
    if not known then scanning("Checking where it is used...") end
  end
  local loaders = delete and known and usage.loaders(d.list[1]) or {}
  if #loaders > 0 then
    ImGui.TextColored(ctx, C.warn, "! Not possible: another script needs this file. Use Remove from action list.")
    for i = 1, math.min(#loaders, 4) do dim("    " .. loaders[i]) end
  elseif delete then
    ImGui.BeginDisabled(ctx, not known)
    local ch, v = tick_box("I understand", d.ok)
    if ch then d.ok = v end
    ImGui.EndDisabled(ctx)
  end
  local ready = known and #loaders == 0 and (d.ok or not delete)
  ImGui.BeginDisabled(ctx, not ready)
  local go = warn_item(ImGui.Button, delete and "Remove and delete" or "Remove")
  ImGui.EndDisabled(ctx)
  ImGui.SameLine(ctx)
  if ImGui.Button(ctx, "Cancel") or ui.esc_cancel then ImGui.CloseCurrentPopup(ctx) modal = nil end
  if go and ready then
    ImGui.CloseCurrentPopup(ctx)
    modal = nil
    if delete then delete_script(d.list[1]) else remove_scripts(d.list) end
  end
end

local modals
modals = {
  ["Confirm"] = { function(d) wrapped(d.text) buttons(d.yes, d.f) end },
  ["Read-only mode"] = { function(d)
    wrapped(d.what .. ": this changes REAPER.\n\nRead-only mode is on, so nothing was done. Turn it off to continue? It is on again the next time this window opens.\n\nA copy of reaper-kb.ini (shortcuts, custom actions, scripts) is made in the data folder before the first change.")
    buttons("Turn off and continue", function()
      core.store.settings.safe = false
      change_reaper(d.what, d.f)
    end)
  end },
  ["Remove from action list"] = { function(d) modal_remove(d, false) end },
  ["Remove and delete file"] = { function(d) modal_remove(d, true) end },
  ["Rename"] = { function(d)
    ImGui.Text(ctx, d.title)
    ImGui.SetNextItemWidth(ctx, em(20))
    if ImGui.IsWindowAppearing(ctx) then ImGui.SetKeyboardFocusHere(ctx) end
    local _, v = ImGui.InputText(ctx, "##name", d.value)
    d.value = v
    modal.enter = true
    buttons("OK", function()
      local n = core.trim(d.value)
      if n == "" then return false end
      d.f(n)
    end)
  end },
  ["Comment"] = { function(d)
    wrapped(d.a.name)
    if ImGui.IsWindowAppearing(ctx) then ImGui.SetKeyboardFocusHere(ctx) end
    local _, v = ImGui.InputTextMultiline(ctx, "##c", d.value, em(32), em(9))
    d.value = v
    buttons("Save", function() set_comment(d.a, core.trim(d.value)) end)
  end },
  ["Tags and color"] = { function(d)
    wrapped(d.a.name)
    ImGui.SetNextItemWidth(ctx, em(20))
    local _, v = ImGui.InputText(ctx, "Tags, separated by commas", d.tags)
    d.tags = v
    local tags = used_tags()
    if #tags > 0 then
      ImGui.SetNextItemWidth(ctx, em(20))
      if closes(ImGui.BeginCombo(ctx, "Existing tags", "Choose...")) then
        for i, x in ipairs(tags) do
          if ImGui.Selectable(ctx, x .. "##t" .. i) then d.tags = core.trim(d.tags) == "" and x or d.tags .. ", " .. x end
        end
        ImGui.EndCombo(ctx)
      end
    end
    local ch, col = ImGui.ColorEdit3(ctx, "Color", d.col or 0x808080, ImGui.ColorEditFlags_NoInputs)
    if ch then d.col = col end
    ImGui.SameLine(ctx)
    if ImGui.Button(ctx, "No color") then d.col = nil end
    if not d.col then ImGui.SameLine(ctx) dim("none") end
    buttons("Save", function()
      core.meta(d.a.key, true).col = d.col
      set_tags(d.a, d.tags)
    end)
  end },
  ["Settings"] = { function(d)
    local s = core.store.settings
    local ch, v = tick_box("Read-only mode (on at each opening: nothing in REAPER can be changed from here)", s.safe)
    if ch then s.safe = v core.dirty() end
    if core.linux then
      ch, v = tick_box("Linux only: system window frame (lets the window go past the screen edges)", s.frame)
      if ch then s.frame = v core.dirty() end
    end
    ch, v = tick_box("Show the details panel", s.detail)
    if ch then s.detail = v core.dirty() end
    local names = {}
    for i, x in ipairs(App.themes.list) do names[i] = { x.id, x.name } end
    local changed, id = combo("Color theme", names, App.themes.get(s.theme).id, em(10), ImGui.ComboFlags_HeightLargest)
    if changed then s.theme = id core.dirty() end
    ImGui.SetNextItemWidth(ctx, em(8))
    d.font = d.font or s.font
    _, d.font = ImGui.SliderInt(ctx, "Text size", d.font, 10, 28)
    if ImGui.IsItemDeactivatedAfterEdit(ctx) then s.font = math.max(10, math.min(28, d.font)) core.dirty() end
    ImGui.SetNextItemWidth(ctx, em(8))
    local moved, grey = ImGui.SliderInt(ctx, "Greyed line opacity", s.greyed, 20, 100, "%d%%")
    if moved then s.greyed = math.max(20, math.min(100, grey)) core.dirty() end
    if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, "Actions of scripts whose file no longer exists") end
    ImGui.Text(ctx, "Your own search synonyms, one group per line")
    ImGui.SameLine(ctx)
    dim("for example: track = piste")
    d.syn = d.syn or s.synonyms
    _, d.syn = ImGui.InputTextMultiline(ctx, "##syn", d.syn, em(32), em(12))
    if ImGui.IsItemDeactivatedAfterEdit(ctx) then s.synonyms = d.syn core.dirty() end
    if ImGui.Button(ctx, ui.docked and "Undock" or "Dock") then
      ui.dock = ui.docked and 0 or s.last_dock
      ImGui.CloseCurrentPopup(ctx)
      modal = nil
    end
    ImGui.SameLine(ctx)
    if ImGui.Button(ctx, "Refresh the list") then act.reload() end
    ImGui.SameLine(ctx)
    if ImGui.Button(ctx, "Open Action List data") then
      if r.CF_ShellExecute then later(function() r.CF_ShellExecute(core.data_dir) end) else say("The SWS extension is needed to open folders.", true) end
    end
    hint("Favorites, comments, tabs, exported groups, the list of removed scripts\nand the copy of reaper-kb.ini.")
    ImGui.SameLine(ctx)
    close_button()
  end },
  ["Help"] = { function()
    dim("Lolol Action List " .. App.version)
    ImGui.Separator(ctx)
    local _, h = ImGui.GetContentRegionAvail(ctx)
    if ImGui.BeginChild(ctx, "##help", 0, h - ImGui.GetFrameHeight(ctx) - 8) then
      for _, x in ipairs(HELP) do
        ImGui.TextColored(ctx, C.accent, x[1])
        ImGui.TextWrapped(ctx, x[2])
        if x[3] and ImGui.BeginTable(ctx, "##" .. x[1], 2, ImGui.TableFlags_SizingFixedFit) then
          ImGui.TableSetupColumn(ctx, "a", ImGui.TableColumnFlags_WidthFixed)
          ImGui.TableSetupColumn(ctx, "b", ImGui.TableColumnFlags_WidthStretch)
          for _, line in ipairs(x[3]) do
            ImGui.TableNextRow(ctx)
            ImGui.TableSetColumnIndex(ctx, 0)
            ImGui.Text(ctx, "  " .. line[1] .. "   ")
            ImGui.TableSetColumnIndex(ctx, 1)
            ImGui.PushStyleColor(ctx, ImGui.Col_Text, C.dim)
            ImGui.TextWrapped(ctx, line[2])
            ImGui.PopStyleColor(ctx)
          end
          ImGui.EndTable(ctx)
          ImGui.TextWrapped(ctx, x[4])
        end
        ImGui.Spacing(ctx)
      end
      ImGui.EndChild(ctx)
    end
    if ImGui.Button(ctx, "Settings") then
      ImGui.CloseCurrentPopup(ctx)
      show("Settings")
    end
    ImGui.SameLine(ctx)
    close_button()
  end, 42, 34 },
  ["Key map"] = { modal_keymap, 62, 40 },
}

-- The window that has the keyboard keeps the colours of the theme. The title bar of the others is
-- grey and a little lighter, with a grey text, a grey logo and grey buttons.
local function blend(a, b, t)
  local out = 0
  for shift = 24, 8, -8 do
    local x, y = a >> shift & 0xFF, b >> shift & 0xFF
    out = out | math.floor(x + (y - x) * t + 0.5) << shift
  end
  return out | 0xFF
end

local function title_colors(active)
  if active then return { bar = C.btn, text = C.title_text, icon = C.icon } end
  local b = C.btn
  local grey = math.floor((b >> 24 & 0xFF) * 0.3 + (b >> 16 & 0xFF) * 0.59 + (b >> 8 & 0xFF) * 0.11 + 0.5)
  local bar = blend(grey << 24 | grey << 16 | grey << 8, 0xFFFFFFFF, 0.1)
  return { bar = bar, text = blend(C.title_text, bar, 0.5), icon = blend(C.icon, bar, 0.5) }
end

-- Settings, Help and the key map have no Cancel button: Escape closes them like their X.
local ESCAPE = { Settings = true, Help = true, ["Key map"] = true }

local function draw_modal()
  if not modal then return end
  local def = modals[modal.name]
  local title = modal.name == "Help" and "Help " .. App.version .. "###Help" or modal.name
  if modal_opening then
    ImGui.OpenPopup(ctx, title)
    modal_opening, ui.modal_active = nil, true
  end
  if def[2] then ImGui.SetNextWindowSize(ctx, em(def[2]), em(def[3]), ImGui.Cond_Appearing) end
  local current, off = modal, not ui.modal_active and title_colors(false)
  if off then
    ImGui.PushStyleColor(ctx, ImGui.Col_TitleBg, off.bar)
    ImGui.PushStyleColor(ctx, ImGui.Col_TitleBgActive, off.bar)
    ImGui.PushStyleColor(ctx, ImGui.Col_Text, off.text)
  end
  local vis, open = ImGui.BeginPopupModal(ctx, title, true, def[2] and 0 or ImGui.WindowFlags_AlwaysAutoResize)
  if off then ImGui.PopStyleColor(ctx, 3) end
  if vis then
    ui.modal_active = ImGui.IsWindowFocused(ctx, ImGui.FocusedFlags_ChildWindows)
    -- One thing at a time: an open list first, then a text being typed in Settings, then the dialog.
    ui.esc_cancel = ui.modal_active and escape() and not ImGui.IsPopupOpen(ctx, "", ImGui.PopupFlags_AnyPopupId)
    local leave = ui.esc_cancel and ESCAPE[modal.name] and not ImGui.IsAnyItemActive(ctx)
    def[1](modal.d)
    if leave and modal == current then ImGui.CloseCurrentPopup(ctx) modal = nil end
    ImGui.EndPopup(ctx)
  end
  if not open and modal == current then modal = nil end
end

---------------------------------------------------------------- new scripts
-- Adds scripts from where they are, in the section on screen, and selects the last one.
local function add_scripts(list, section)
  local ids, failed = imp.add(list, section)
  act.reload()
  local named = #ids > 0 and r.ReverseNamedCommandLookup(ids[#ids])
  if named and named ~= "" then
    pick { sec = section, key = section .. ":_" .. named }
    ui.goto_row = 6
  end
  local msg = #ids == 1 and "Added: " .. imp.base(list[1]) or #ids .. " actions added"
  if #list == 1 and #failed == 1 then msg = "Not added" end
  if #failed > 0 then msg = msg .. ". REAPER refused: " .. table.concat(failed, ", ") end
  say(msg, #failed > 0)
end

local function start_import(paths)
  local list = imp.collect(paths)
  if #list == 0 then return say("No script found there (.lua, .eel or .py).", true) end
  local section = tab().section
  change_reaper("Add scripts to the action list", function()
    if #list <= 20 then return later(function() add_scripts(list, section) end) end
    ask { text = "Add " .. #list .. " scripts to the action list?", yes = "Add",
      f = function() later(function() add_scripts(list, section) end) end }
  end)
end

local function load_scripts()
  later(function()
    local paths = imp.choose_files()
    if #paths > 0 then start_import(paths) end
  end)
end

local function new_script()
  if not r.JS_Dialog_BrowseForSaveFile then
    native_list()
    return say("In the native list, use New action > New ReaScript.")
  end
  local section = tab().section
  change_reaper("Add a new script to the action list", function()
    later(function()
      local path, err = imp.create_file()
      if not path then return err and say(err, true) end
      add_scripts({ path }, section)
      if r.CF_ShellExecute then r.CF_ShellExecute(path) end
    end)
  end)
end

local function drop_target()
  if not ImGui.BeginDragDropTarget(ctx) then return end
  local ok, n = ImGui.AcceptDragDropPayloadFiles(ctx)
  if ok then
    local paths = {}
    for i = 0, n - 1 do
      local good, p = ImGui.GetDragDropPayloadFile(ctx, i)
      if good then paths[#paths + 1] = p end
    end
    if #paths > 0 then start_import(paths) end
  end
  ImGui.EndDragDropTarget(ctx)
end

---------------------------------------------------------------- main window
-- Framed lolol signature. Returns the top of its letters.
-- One size for every script, docked or not: 43 x 23 pixels with a text of 13.
local function signature_size()
  local n = core.store.settings.font
  return n / 14, math.floor(n * 1.77 + 0.5)
end

-- off: colour that fades it, in a window without the keyboard
local function signature(dl, fx, fy, fh, s, off)
  local fw = 46 * s
  ImGui.DrawList_AddRectFilled(dl, fx, fy, fx + fw, fy + fh, C.logo_bg, 4)
  ImGui.DrawList_AddRect(dl, fx, fy, fx + fw, fy + fh, C.accent, 4, 0, math.max(1, 1.5 * s))
  local lx, ly = fx + (fw - 32.6 * s) / 2, math.floor(fy + fh / 2 - 7 * s)
  for i = 0, 2 do ImGui.DrawList_AddRectFilled(dl, lx + 15 * i * s, ly, lx + (15 * i + 2) * s, ly + 14 * s, C.letters, s) end
  for i = 0, 1 do ImGui.DrawList_AddCircle(dl, lx + (8.8 + 15 * i) * s, ly + 9.4 * s, 4.1 * s, C.logo, 0, 2.3 * s) end
  if off then ImGui.DrawList_AddRectFilled(dl, fx - 1, fy - 1, fx + fw + 1, fy + fh + 1, off & ~0xFF | 0x98) end
  return ly
end

-- Read-only button: a neutral one while it protects, an orange open padlock when it does not.
local function lock_button(safe)
  local col = safe and C.text or C.warn
  local x, y = ImGui.GetCursorScreenPos(ctx)
  local h, s, pad = ImGui.GetFrameHeight(ctx), core.store.settings.font / 14, ImGui.GetStyleVar(ctx, ImGui.StyleVar_FramePadding)
  local label = safe and "Read-only" or "Read-only off"
  if not safe then
    ImGui.PushStyleColor(ctx, ImGui.Col_Button, C.bg)
    ImGui.PushStyleColor(ctx, ImGui.Col_Border, C.warn)
  end
  local hit = ImGui.Button(ctx, "##safe", ImGui.CalcTextSize(ctx, label) + 2 * pad + 15 * s)
  if not safe then ImGui.PopStyleColor(ctx, 2) end
  local dl = ImGui.GetWindowDrawList(ctx)
  ImGui.DrawList_AddText(dl, x + pad + 15 * s, y + (h - ImGui.GetTextLineHeight(ctx)) / 2, col, label)
  local cx, top, up = x + pad + 5 * s, y + h / 2 - 0.5 * s, safe and 0 or 1.5 * s
  ImGui.DrawList_AddRectFilled(dl, cx - 4.5 * s, top, cx + 4.5 * s, top + 6 * s, col, s)
  ImGui.DrawList_PathLineTo(dl, cx - 2.7 * s, top)
  ImGui.DrawList_PathArcTo(dl, cx, top - 2 * s - up, 2.7 * s, math.pi, 2 * math.pi)
  ImGui.DrawList_PathLineTo(dl, cx + 2.7 * s, safe and top or top - 2 * s - up + s)
  ImGui.DrawList_PathStroke(dl, col, 0, 1.4 * s)
  return hit
end

-- Menu button (three lines) at the right end of the current line, when there is no lolol title
-- bar to show it. The cursor stays where it was. Returns true when clicked.
local function menu_button()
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

local function top_bar()
  local s, g = core.store, group()
  if not ui.own_title then
    if menu_button() then ui.menu_click = true end
    local x, y = ImGui.GetCursorScreenPos(ctx)
    local h, z, lh = ImGui.GetFrameHeight(ctx), signature_size()
    signature(ImGui.GetWindowDrawList(ctx), x, math.floor(y + (h - lh) / 2), lh, z, not ui.active and C.bg or nil)
    ImGui.Dummy(ctx, 46 * z, h)
    ImGui.SameLine(ctx, 0, 10)
  end
  ImGui.AlignTextToFramePadding(ctx)
  dim("Group")
  ImGui.SameLine(ctx)
  ImGui.SetNextItemWidth(ctx, em(12))
  if closes(ImGui.BeginCombo(ctx, "##group", g.name)) then
    for i, x in ipairs(s.groups) do
      if ImGui.Selectable(ctx, x.name .. "##" .. i, x == g) then
        s.group, ui.want_tab = x.id, x.sel or x.tabs[1].id
        core.dirty()
      end
    end
    ImGui.EndCombo(ctx)
  end
  ImGui.SameLine(ctx)
  if ImGui.Button(ctx, "Edit group") then ImGui.OpenPopup(ctx, "groupmenu") end
  if closes(ImGui.BeginPopup(ctx, "groupmenu")) then group_menu() ImGui.EndPopup(ctx) end
  ImGui.SameLine(ctx)
  if lock_button(s.settings.safe) then
    s.settings.safe = not s.settings.safe
    core.dirty()
  end
  hint("While this is on, shortcuts and the action list of REAPER cannot be changed from here.")
end

local function window_menu()
  if ui.menu_click then ImGui.OpenPopup(ctx, "windowmenu") ui.menu_click = nil end
  if not modal and ImGui.IsMouseClicked(ctx, 1) and not ImGui.IsAnyItemHovered(ctx)
    and ImGui.IsWindowHovered(ctx, ImGui.HoveredFlags_ChildWindows) then ImGui.OpenPopup(ctx, "windowmenu") end
  if closes(ImGui.BeginPopup(ctx, "windowmenu")) then
    if ImGui.MenuItem(ctx, "Settings...") then show("Settings") end
    if ImGui.MenuItem(ctx, "Help...") then show("Help") end
    ImGui.Separator(ctx)
    if ui.docked then
      if ImGui.MenuItem(ctx, "Undock") then ui.dock = 0 end
    elseif ImGui.MenuItem(ctx, "Dock") then ui.dock = core.store.settings.last_dock end
    if ImGui.MenuItem(ctx, "Close") then ui.open = false end
    ImGui.EndPopup(ctx)
  end
end

local function bottom_bar()
  local a = selected()
  ImGui.BeginDisabled(ctx, not a or (a.script and a.script.orphan) or false)
  if ImGui.Button(ctx, "Run") and a then run(a) end
  ImGui.EndDisabled(ctx)
  ImGui.SameLine(ctx)
  ImGui.BeginDisabled(ctx, not a or #chosen() > 1)
  if ImGui.Button(ctx, "Add shortcut") and a then
    if not a.shorts then act.read_shortcuts(a) end
    shortcut_dialog(a, #a.shorts)
  end
  ImGui.EndDisabled(ctx)
  ImGui.SameLine(ctx)
  if ImGui.Button(ctx, "New action") then ImGui.OpenPopup(ctx, "newaction") end
  if closes(ImGui.BeginPopup(ctx, "newaction")) then
    if warn_item(ImGui.MenuItem, "Load ReaScript...") then load_scripts() end
    if warn_item(ImGui.MenuItem, "New ReaScript...") then new_script() end
    ImGui.Separator(ctx)
    if ImGui.MenuItem(ctx, "New custom action...", "native") then
      native_list()
      say("In the native list, use New action > New custom action.")
    end
    if ImGui.MenuItem(ctx, "New cycle action...", "native SWS") then edit_native { kind = "cycle" } end
    ImGui.EndPopup(ctx)
  end
  ImGui.SameLine(ctx)
  if ImGui.Button(ctx, "Key map") then show("Key map") end
  ImGui.SameLine(ctx)
  if ImGui.Button(ctx, "Native list") then native_list() end
  ImGui.SameLine(ctx)
  local st = core.store.settings
  if active_button("Details", st.detail) then st.detail = not st.detail core.dirty() end
  ImGui.SameLine(ctx)
  if ui.status and r.time_precise() - ui.status_at > 8 then ui.status = nil end
  -- Settings, Help and Close stay at the right; the message is cut before them.
  local right, pad = 0, 14
  local names = { "Settings", "Help", "Close" }
  for _, n in ipairs(names) do right = right + ImGui.CalcTextSize(ctx, n) + pad end
  right = right + 12
  local avail = ImGui.GetContentRegionAvail(ctx)
  local left = ImGui.GetCursorPosX(ctx)
  local cx, cy = ImGui.GetCursorScreenPos(ctx)
  ImGui.PushClipRect(ctx, cx, cy, cx + math.max(1, avail - right - 8), cy + ImGui.GetFrameHeight(ctx) + 2, true)
  ImGui.AlignTextToFramePadding(ctx)
  if core.save_error then ImGui.TextColored(ctx, C.warn, "! " .. core.save_error)
  elseif ui.status then
    if ui.status_warn then ImGui.TextColored(ctx, C.warn, "! " .. ui.status) else ImGui.Text(ctx, ui.status) end
  elseif ui.count then
    local n = 0
    for _ in pairs(ui.multi) do n = n + 1 if n > 1 then n = #chosen() break end end
    if n > 1 then
      ImGui.Text(ctx, n .. " selected")
      ImGui.SameLine(ctx)
    end
    dim(ui.count .. " / " .. ui.total .. (ui.keyfilter and "   key: " .. ui.keyfilter.label or "") .. (ui.approx and "   close spellings" or ""))
  else dim(" ") end
  ImGui.PopClipRect(ctx)
  ImGui.SameLine(ctx, left + math.max(0, avail - right))
  if ImGui.Button(ctx, "Settings", ImGui.CalcTextSize(ctx, "Settings") + pad) then show("Settings") end
  ImGui.SameLine(ctx)
  if ImGui.Button(ctx, "Help", ImGui.CalcTextSize(ctx, "Help") + pad) then show("Help") end
  ImGui.SameLine(ctx)
  if ImGui.Button(ctx, "Close", ImGui.CalcTextSize(ctx, "Close") + pad) then ui.open = false end
end

local function style()
  local cols = {
    { ImGui.Col_WindowBg, C.bg }, { ImGui.Col_PopupBg, C.bar }, { ImGui.Col_TitleBg, C.bar }, { ImGui.Col_TitleBgActive, C.bar },
    { ImGui.Col_Text, C.text }, { ImGui.Col_FrameBg, C.field }, { ImGui.Col_FrameBgHovered, C.btn }, { ImGui.Col_FrameBgActive, C.btn },
    { ImGui.Col_Button, C.btn }, { ImGui.Col_ButtonHovered, C.btn_hi }, { ImGui.Col_ButtonActive, C.accent_hi },
    { ImGui.Col_Header, C.accent_bg }, { ImGui.Col_HeaderHovered, C.accent_hi }, { ImGui.Col_HeaderActive, C.accent_hi },
    { ImGui.Col_TableHeaderBg, C.bar }, { ImGui.Col_TableRowBg, 0 }, { ImGui.Col_TableRowBgAlt, C.row }, { ImGui.Col_TableBorderLight, C.line },
    { ImGui.Col_Border, C.border }, { ImGui.Col_TableBorderStrong, C.border }, { ImGui.Col_Separator, C.border }, { ImGui.Col_ScrollbarBg, C.field },
    { ImGui.Col_ScrollbarGrab, C.btn_hi }, { ImGui.Col_ScrollbarGrabHovered, C.accent_hi }, { ImGui.Col_ScrollbarGrabActive, C.accent }, { ImGui.Col_TextDisabled, C.dim }, { ImGui.Col_CheckMark, C.accent }, { ImGui.Col_SliderGrab, C.accent }, { ImGui.Col_SliderGrabActive, C.accent },
    { ImGui.Col_TextSelectedBg, C.accent & 0xFFFFFF00 | 0x70 }, { ImGui.Col_TabActive, C.accent_bg }, { ImGui.Col_Tab, C.bar }, { ImGui.Col_TabHovered, C.accent_hi },
    { ImGui.Col_ResizeGrip, C.btn }, { ImGui.Col_ResizeGripHovered, C.accent }, { ImGui.Col_ResizeGripActive, C.accent },
    { ImGui.Col_NavHighlight, C.accent }, { ImGui.Col_DragDropTarget, C.accent }, { ImGui.Col_SeparatorHovered, C.accent }, { ImGui.Col_SeparatorActive, C.accent }, { ImGui.Col_ModalWindowDimBg, 0x00000080 },
  }
  for _, c in ipairs(cols) do ImGui.PushStyleColor(ctx, c[1], c[2]) end
  local vars = { { ImGui.StyleVar_FrameRounding, 3 }, { ImGui.StyleVar_FrameBorderSize, 1 }, { ImGui.StyleVar_PopupRounding, 4 },
    { ImGui.StyleVar_WindowPadding, 8, 8 }, { ImGui.StyleVar_ItemSpacing, 6, 5 } }
  for _, v in ipairs(vars) do ImGui.PushStyleVar(ctx, v[1], v[2], v[3]) end
  return #cols, #vars
end

-- The bar itself is the one of ImGui, so that moving and closing the window work as usual. Its text is
-- transparent and the lolol signature, the name and the two buttons are drawn over it.
-- A thin bar, with at least 2 pixels above and below the signature.
local function title_pad()
  local _, lh = signature_size()
  return math.max(math.floor(core.store.settings.font * 0.35 + 0.5), math.ceil((lh + 4 - ImGui.GetTextLineHeight(ctx)) / 2))
end

local x_pressed, last_width
local function title_bar()
  local colors = title_colors(ui.active)
  local x, y = ImGui.GetWindowPos(ctx)
  local w = ImGui.GetWindowSize(ctx)
  local dl, font_h = ImGui.GetWindowDrawList(ctx), ImGui.GetTextLineHeight(ctx)
  local h = font_h + title_pad() * 2
  local cy = y + h / 2
  local s, lh = signature_size()
  local keep_x, keep_y = ImGui.GetCursorScreenPos(ctx)
  ImGui.PushClipRect(ctx, x, y, x + w, y + h, false)
  local fx, fw = x + 7, 46 * s
  local ly = signature(dl, fx, math.floor(y + (h - lh) / 2), lh, s, not ui.active and colors.bar or nil)
  -- the letters of the name stand on the same line as those of the logo
  ImGui.DrawList_AddText(dl, math.floor(fx + fw + 9 * s), math.floor(ly + 14 * s - font_h * 0.8), colors.text, "Action List")
  local c = font_h * 0.32
  local bx = x + w - 8 - font_h / 2
  local mx, my = ImGui.GetMousePos(ctx)
  -- The button of ImGui under the X is small: the whole area that lights the X up also closes.
  -- It is as high as the bar; the 4 pixels along the edges are kept to resize the window.
  local half, edge = font_h * 0.95, 4
  local x1, x2, y1, y2 = bx - half, x + w - edge, y + edge, y + h
  ImGui.SetCursorScreenPos(ctx, x1, y1)
  ImGui.InvisibleButton(ctx, "##close", x2 - x1, y2 - y1) -- a click there does not move the window
  local over_x = mx >= x1 and mx < x2 and my >= y1 and my < y2
    and ImGui.IsWindowHovered(ctx, ImGui.HoveredFlags_AllowWhenBlockedByActiveItem)
  -- a double click on the edge resizes the window under the mouse: not a click on the X
  if ImGui.IsMouseClicked(ctx, 0) then x_pressed = over_x and last_width == w end
  last_width = w
  if ImGui.IsMouseReleased(ctx, 0) then
    if x_pressed and over_x then ui.open = false end
    x_pressed = nil
  end
  local col = over_x and C.bright or colors.icon
  ImGui.DrawList_AddLine(dl, bx - c, cy - c, bx + c, cy + c, col, 1.5)
  ImGui.DrawList_AddLine(dl, bx - c, cy + c, bx + c, cy - c, col, 1.5)
  bx = bx - font_h * 1.9
  ImGui.SetCursorScreenPos(ctx, bx - half, y1)
  if ImGui.InvisibleButton(ctx, "##menu", half * 2, y2 - y1) then ui.menu_click = true end
  col = ImGui.IsItemHovered(ctx) and C.bright or colors.icon
  for i = -1, 1 do ImGui.DrawList_AddLine(dl, bx - c * 1.2, cy + i * c * 0.85, bx + c * 1.2, cy + i * c * 0.85, col, 1.5) end
  ImGui.PopClipRect(ctx)
  ImGui.SetCursorScreenPos(ctx, keep_x, keep_y)
end

local function content()
  local focus = ImGui.IsWindowFocused(ctx, ImGui.FocusedFlags_ChildWindows)
  ui.active = ui.docked or focus and not modal
  if focus and not ui.had_focus then ui.look_at = r.time_precise() end
  ui.had_focus = focus
  -- Escape closes this window last: never while a text is typed, a menu or a dialog is open, never docked.
  if not ui.docked and focus and not modal and not ui.edit and not ui.capture and escape()
    and not ImGui.IsAnyItemActive(ctx) and not ImGui.IsPopupOpen(ctx, "", ImGui.PopupFlags_AnyPopup)
    and not ui.calm then ui.open = false end
  if ui.own_title then title_bar() end
  top_bar()
  if not modal and not ui.edit and not ui.capture and mods_now() == 5 and ImGui.IsKeyPressed(ctx, ImGui.Key_T, false) then ui.tab_todo = reopen end
  draw_tabs()
  local t, _, g = tab()
  ui.tab_changed = ui.last_tab ~= nil and ui.last_tab ~= t
  if ui.tab_changed then leave_tab(ui.last_tab) end
  ui.last_tab = t
  draw_filters(t, g)
  ImGui.BeginGroup(ctx)
  local _, h = ImGui.GetContentRegionAvail(ctx)
  h = h - ImGui.GetFrameHeight(ctx) - 8
  local dh = core.store.settings.detail and math.min(em(14), h * 0.45) or 0
  draw_table(t, math.max(60, h - dh - (dh > 0 and 5 or 0)))
  if dh > 0 then draw_detail(dh) end
  ImGui.EndGroup(ctx)
  drop_target()
  if ui.row_menu then ImGui.OpenPopup(ctx, "rowmenu") ui.row_menu = nil end
  if closes(ImGui.BeginPopup(ctx, "rowmenu")) then
    local a, many = selected(), chosen()
    if #many > 1 then rows_menu(many)
    elseif a then row_menu(a) else ImGui.CloseCurrentPopup(ctx) end
    ImGui.EndPopup(ctx)
  end
  bottom_bar()
  window_menu()
  draw_modal()
end

function M.frame()
  -- A message of REAPER or a file dialog stops this loop. Just after it, the key or the click that closed it
  -- must not close this window too, and ReaImGui may have dropped the context.
  local now = r.time_precise()
  if ui.last_frame and now - ui.last_frame > 0.3 then ui.calm_until = now + 0.5 end
  ui.last_frame, ui.calm = now, now < (ui.calm_until or 0)
  if not ImGui.ValidatePtr(ctx, "ImGui_Context*") then
    new_context()
    ui.frames, ui.frame_now, ui.tab_bar, ui.cells, ui.name_cell = nil, nil, nil, nil, nil
    modal_opening = modal and true or nil
  end
  if core.load_note then say(core.load_note, true) core.load_note = nil end
  apply_theme()
  ImGui.PushFont(ctx, font())
  local nc, nv = style()
  ImGui.SetNextWindowSize(ctx, 1100, 640, ImGui.Cond_FirstUseEver)
  ImGui.SetNextWindowSizeConstraints(ctx, em(54), em(24), 10000, 10000)
  local st = core.store.settings
  if not ui.frames then
    ui.frames = 0
    if st.dock < 0 then ui.dock, ui.docked = st.dock, true end
  end
  local frame = core.linux and st.frame == true
  if ui.frame_now ~= frame then
    ui.frame_now = frame
    ImGui.SetConfigVar(ctx, ImGui.ConfigVar_ViewportsNoDecoration, frame and 0 or 1)
  end
  if ui.dock then
    ImGui.SetNextWindowDockID(ctx, ui.dock)
    ui.dock, ui.frames = nil, 0
  end
  ui.frames = ui.frames + 1
  local floating = not ui.docked and not frame
  ui.own_title = floating
  if floating then
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_FramePadding, 8, title_pad())
    local bar = title_colors(ui.active ~= false).bar
    ImGui.PushStyleColor(ctx, ImGui.Col_TitleBg, bar)
    ImGui.PushStyleColor(ctx, ImGui.Col_TitleBgActive, bar)
    ImGui.PushStyleColor(ctx, ImGui.Col_Text, 0)
  end
  local vis, open = ImGui.Begin(ctx, TITLE .. "###main", true, ImGui.WindowFlags_NoCollapse)
  if floating then
    ImGui.PopStyleColor(ctx, 3)
    ImGui.PopStyleVar(ctx)
  end
  if vis then
    ui.docked = ImGui.IsWindowDocked(ctx)
    -- Remember the docker, once the window has settled.
    if ui.frames > 10 then
      local id = ui.docked and ImGui.GetWindowDockID(ctx) or 0
      if id > 0 or id < -16 then id = 0 end
      if id ~= st.dock then
        st.dock = id
        if id < 0 then st.last_dock = id end
        core.dirty()
      end
    end
    content()
    ImGui.End(ctx)
  end
  ImGui.PopStyleVar(ctx, nv)
  ImGui.PopStyleColor(ctx, nc)
  ImGui.PopFont(ctx)
  -- Dialogs and actions run here, outside of the window drawing.
  local todo = ui.later
  ui.later = {}
  for _, f in ipairs(todo) do f() end
  core.save_store()
  return (open or ui.calm) and ui.open
end

M.ui, M.debug = ui, function() return modal end
return M
