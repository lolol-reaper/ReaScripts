-- i18n.lua : user interface strings (English). Add a table to S for another language.

local I18n = { lang = "en" }

local S = {
  en = {
    tab_recent = "Recent", tab_templates = "Templates",
    search_hint = "Search (name or path)...",
    col_name = "Name", col_path = "Path", col_modified = "Modified", col_created = "Created", col_size = "Size",
    btn_open = "Open", btn_open_tab = "Open in new tab", btn_grey = "Grey out", btn_ungrey = "Un-grey",
    btn_remove_invalid = "Remove missing",
    btn_undo = "Undo", btn_redo = "Redo", btn_refresh = "Refresh",
    btn_settings = "Settings",
    btn_new_project = "New project", btn_new_tab = "New tab", btn_open_file = "Open file...",
    tip_new_project = "File: New project", tip_new_tab = "File: New project tab", tip_open_file = "File: Open project",
    tip_open_multi = "Several lines selected: only the first one opens",
    tip_open_tab_multi = "Several lines selected: each opens in its own new tab", btn_help = "Help", btn_close = "Close",
    ctx_open = "Open", ctx_open_tab = "Open in new tab", ctx_open_template = "New project from template",
    ctx_grey = "Grey out", ctx_ungrey = "Un-grey",
    ctx_folder = "Show in folder", ctx_copy = "Copy path", ctx_select_all = "Select all",
    status_items = "%d line(s)", status_sel = "%d selected",
    confirm_remove = "Remove %d line(s) from the launcher list?\n(Files are not deleted. Ctrl+Z to undo.)",
    missing_tip = "File not found on disk",
    no_js = "js_ReaScriptAPI missing: limited dates and size.",
    settings_title = "Settings", set_general = "General", set_columns = "Columns", set_display = "Display",
    set_date = "Date format", set_max_recent = "Recent projects shown (10 to 50)",
    set_close = "Close launcher after opening", set_newtab = "Open in a new tab by default",
    set_confirm = "Confirm before removing lines", set_fullpath = "Show full path",
    set_subdirs = "Scan template sub folders", 
    set_grey_alpha = "Greyed lines opacity",
    set_greyed_last = "Keep greyed lines at the bottom, whatever the sort",
    set_missing_last = "Keep missing files at the bottom, whatever the sort",
    set_reset = "Reset to defaults", set_data = "Data:",
  },
}

function I18n.set(lang) if S[lang] then I18n.lang = lang end end

-- I18n.t("key") or I18n.t("key", fmt args...)
function I18n.t(key, ...)
  local s = (S[I18n.lang] and S[I18n.lang][key]) or S.en[key] or key
  if select("#", ...) > 0 then return s:format(...) end
  return s
end

return I18n
