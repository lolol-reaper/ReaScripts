# Lolol Launcher — Help

Lolol Launcher shows REAPER's **recent projects** and your **project templates** in a sortable list, to reopen a project quickly.

## The window

- **Recent / Templates**: switch between the recent project list (read from `reaper.ini`) and the templates of REAPER's `ProjectTemplates` folder.
- **Search**: filters on name and path. Several words = all must match.
- **The list**: one line per project. Click a column header to sort (1st click ascending, 2nd descending, 3rd back to the original order). Columns can be resized and moved with the mouse.
- **Bottom bar**: action buttons and counters.

## Columns

| Column | Content |
|---|---|
| Name | file name without extension |
| Path | project folder (or full path, see Settings) |
| Modified | last modification date of the file |
| Created | creation date (Windows). On Linux/macOS the OS often reports the last status change instead |
| Size | size of the .RPP file |

Choose the visible columns in **Settings > Columns**. Dates and size need the **js_ReaScriptAPI** extension (size also works without it).

## Line colours

- **Normal**: the file exists.
- **Orange**: the file is **missing** from disk (moved, renamed, deleted, drive unplugged).
- **Greyed**: a line you greyed out yourself so it doesn't catch the eye (for example older versions of the same live project).

## Multi-selection

- **Click**: select one line.
- **Ctrl + click**: add or remove a line from the selection.
- **Shift + click**: select a range.
- **Ctrl + A**: select all.
- **Up / Down arrows**: move the selection (with Shift to extend it).

Grey out and Remove apply to the whole selection.

## Actions

- **Open** (Enter or double-click): opens the project. On a template, creates a new project from it.
- **New tab** (Ctrl+Enter or middle-click): opens in a new project tab.
- **Grey out / Un-grey** (G): if every selected line is greyed they are un-greyed, otherwise they are all greyed.
- **Remove selection** (Del): removes the lines from the launcher list.
- **Remove missing**: removes every orange line at once.
- **Undo / Redo** (Ctrl+Z / Ctrl+Y): undo or redo Grey out and Remove.
- **Refresh** (F5): reads the list again and re-checks the files on disk.
- **Right-click** a line: menu with *Show in folder* and *Copy path* as well.

### What "Remove" does

Remove deletes **no file** and does **not** modify `reaper.ini`: the line is only hidden in the launcher. If the project is saved again later (newer modification date), it comes back automatically. **Settings > Restore all removed lines** brings them all back.

## Keyboard shortcuts

| Key | Action |
|---|---|
| Enter | open |
| Ctrl + Enter | open in a new tab |
| Ctrl + F | go to search |
| Ctrl + Tab | switch Recent / Templates |
| Ctrl + A | select all |
| G | grey / un-grey |
| Del | remove selection |
| Ctrl + Z / Ctrl + Y | undo / redo |
| F5 | refresh |
| F1 | help |
| Esc | clear search, then close |

## Settings

- **Close launcher after opening**.
- **Open in a new tab by default**: Enter and double-click open in a new tab.
- **Confirm before removing lines**.
- **Scan template sub folders**.
- Visible **columns**.
- **Font size**, **date format**, **full path** or folder only.
- **Hide greyed lines** instead of dimming them, and greyed lines **opacity**.
- **Restore all removed lines**, **Reset to defaults**.

Settings, greyed lines and removed lines are saved in `<REAPER resource folder>/Data/Lolol_Launcher/state.lua`. A ReaPack update does not erase them.

## Installation

- **ReaImGui** is required (ReaPack > ReaTeam Extensions).
- **js_ReaScriptAPI** is recommended (dates and size).
- **SWS** is optional (more reliable folder and PDF opening).
- Works on Windows, Linux and macOS.

Tip: bind the script to a shortcut or a toolbar button, and use SWS *Startup action* to open it with REAPER.
