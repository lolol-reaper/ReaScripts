# Lolol_Startup Actions — Help

Lolol_Startup Actions runs a list of actions when REAPER starts, without SWS. It can also run a second list the first time a MIDI editor opens in the session.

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

Lolol_Startup Actions must be registered in REAPER's native `__startup.lua` file to run automatically at every launch.

- **Add to \_\_startup.lua** adds a short block at the end of the file (nothing if it is already active).
- **Remove from \_\_startup.lua** asks for confirmation, then takes out only the lines from its BEGIN marker to its END marker.
- The other lines of the file are never changed. A copy of the file is kept before each Add or Remove: `Scripts/__startup (backup Lolol_Startup Actions).lua` (one copy only, replaced each time).
- If the block is broken (BEGIN without END), nothing is written: a message says to fix `__startup.lua` by hand.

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

## Forum

Questions, bug reports and ideas: https://forum.cockos.com/showthread.php?t=313501
