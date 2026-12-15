# Lolol_Launcher (beta) — Help

Lolol_Launcher shows REAPER's recent projects and your project templates in one sortable list.

Requires **ReaImGui 0.10 or newer**. **js_ReaScriptAPI** is recommended (dates and sizes).

## The window

| | |
|---|---|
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

| | |
|---|---|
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

| | |
|---|---|
| Enter / Ctrl+Enter | open / open in new tab |
| F | favorite |
| Del | remove from list |
| Ctrl+A | select all |
| Ctrl+F | search |
| Ctrl+Tab | Recent / Templates |
| F1 | this help |
| Esc | clear the search, then close (in Settings: back to the list) |

## Files

| | |
|---|---|
| Settings, window layout | REAPER ExtState, section Lolol_Launcher |
| Favorites, removed lines | data/state.lua, next to the script |
| This help | docs/, next to the script |

## Forum

Questions, bug reports and ideas: https://forum.cockos.com/showthread.php?p=2981527#post2981527
