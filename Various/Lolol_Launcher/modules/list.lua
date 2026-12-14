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
  if col == "name" then return row.name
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
    if settings.columns[c.id] then cols[#cols + 1] = { def = c, uid = idx } end
  end
  if #cols == 0 then cols[1] = { def = Config.COLUMNS[1], uid = 1 } end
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
  local all_grey = true
  for _, r in ipairs(sel) do if not Model.is_greyed(r) then all_grey = false; break end end
  local suffix = n > 1 and (" (" .. n .. ")") or ""
  if ImGui.MenuItem(ctx, t(all_grey and "ctx_ungrey" or "ctx_grey") .. suffix, "G") then A.toggle_grey() end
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
  ImGui.TableNextRow(ctx, ImGui.TableRowFlags_Headers)
  local widths = {}
  for ci, c in ipairs(cols) do
    if ImGui.TableSetColumnIndex(ctx, ci - 1) then
      widths[c.def.id] = math.floor(ImGui.GetContentRegionAvail(ctx) + 0.5)
    end
    ImGui.TableHeader(ctx, t("col_" .. c.def.id))
  end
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
  local C = Theme.C

  local flags = ImGui.TableFlags_Resizable
    | ImGui.TableFlags_Sortable | ImGui.TableFlags_SortTristate
    | ImGui.TableFlags_RowBg | ImGui.TableFlags_BordersInnerV | ImGui.TableFlags_PadOuterX
    | ImGui.TableFlags_ScrollY | ImGui.TableFlags_SizingStretchProp

  -- the id changes with the column set so ImGui resets widths cleanly
  local sig = Model.tab
  for _, c in ipairs(cols) do sig = sig .. c.uid end
  if not ImGui.BeginTable(ctx, "list_" .. sig, #cols, flags, 0, height) then return end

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
    ImGui.TableSetupColumn(ctx, t("col_" .. id), cf, layout.widths[id] or c.def.width, c.uid)
  end
  List.headers_row(ImGui, ctx, cols, sig, layout, A)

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

  for i, row in ipairs(Model.view) do
    ImGui.TableNextRow(ctx)
    local greyed = Model.is_greyed(row)
    local color = row.exists and C.text or C.missing
    if greyed then color = Theme.with_alpha(color, settings.grey_alpha) end

    for ci, c in ipairs(cols) do
      ImGui.TableSetColumnIndex(ctx, ci - 1)
      ImGui.PushStyleColor(ctx, ImGui.Col_Text, color)
      local text = cell_text(ImGui, ctx, c.def.id, row, settings)
      if ci == 1 then
        if ImGui.Selectable(ctx, text .. "##row" .. i, Model.is_selected(row), sel_flags) then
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
        if not row.exists then Theme.tooltip(ImGui, ctx, t("missing_tip") .. "\n" .. row.path)
        elseif not settings.show_full_path then Theme.tooltip(ImGui, ctx, row.path) end
        if List.scroll_to == i then ImGui.SetScrollHereY(ctx, 0.5); List.scroll_to = nil end
      else
        ImGui.Text(ctx, text)
        ImGui.PopStyleColor(ctx)
      end
    end
  end
  ImGui.EndTable(ctx)
end

return List
