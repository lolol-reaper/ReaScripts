# Lolol_Track Tags

A REAPER script that shows only the tracks you want, with one click on a tag.
The tags are shown as a vertical bar, best docked on the side of the arrange view.
Custom version of **Track Tags** by spk77, by Laurent Lamy (lolol), with rule tags
based on the matching engine of **AutoColor** by MaXyM. Works on Windows and Linux.

Questions, ideas and bug reports: [forum thread](https://forum.cockos.com/showthread.php?t=313385).
The version number is shown at the top of the Help window.

---

## 1. Installation

### Requirements

Install these from **Extensions > ReaPack > Browse packages**, then restart REAPER:

| Extension | Used for |
|---|---|
| **SWS/S&M** | finding tracks by GUID, opening folders, mixer window |
| **js_ReaScriptAPI** | window docking, scrolling, file dialogs, mouse state |
| **ReaImGui 0.10 or later** | the tags window |

When one of them is missing, the script says which one at start and does not run.

### With ReaPack (recommended)

1. **Extensions > ReaPack > Import repositories...**, paste this address, then OK:
   `https://github.com/lolol-reaper/ReaScripts/raw/main/index.xml`
2. **Extensions > ReaPack > Browse packages**, search for **Lolol_Track Tags**,
   right-click > Install, then Apply.
3. Run **Lolol_Track Tags** from the action list (Actions > Show action list).

ReaPack then offers every update automatically.

### By hand

Copy the whole `Lolol_Track Tags` folder into your REAPER scripts folder, in
`Scripts/Lolol/Track/`:

- Windows: `%APPDATA%\REAPER\Scripts\Lolol\Track\Lolol_Track Tags\`
- Linux: `~/.config/REAPER/Scripts/Lolol/Track/Lolol_Track Tags/`

```
Lolol_Track Tags/
├── Lolol_Track Tags.lua        main script
├── docs/                       this help
│   ├── Lolol_Track Tags help.md     shown in the Help window
│   └── Lolol_Track Tags help.pdf    the same, as a PDF (Open PDF)
├── resources/                  PNG icons
│   ├── tt_uncollapse.png       top buttons
│   ├── tt_collapse.png
│   ├── tt_minimize.png
│   ├── tt_settings.png
│   ├── tt_type_rule.png        kinds of tags (tags window)
│   ├── tt_type_selection.png
│   └── tt_type_folder.png
├── lib/                        AutoColor modules (MIT licence)
│   ├── regex.lua
│   ├── matcher.lua
│   ├── theme.lua
│   └── LICENSE-AutoColor.txt
└── presets/                    your saved configurations (.ttconf)
```

Then **Actions > Show action list > New action > Load ReaScript**, choose
`Lolol_Track Tags.lua`, and run it. The `presets` folder always follows the
script folder, so the same package works on every computer.

---

## 2. The three kinds of tags

Each tag shows an icon on a band of its colour, on the left of its name:

| Kind | Icon | Created with | Content |
|---|---|---|---|
| **Rule tag** | lightning | **+ Rule tag** (tags window), or New tag > Rule tag... (main menu) | every track whose name matches a rule, updated by itself |
| **Selection tag** | mouse pointer | **+ Selection tag** (tags window), or New tag > Selection tag (main menu) | the tracks you chose (fixed until you update it) |
| **Folder tag** | folder | **+ Folder tags** (tags window), or New tag > Folder tags (main menu) | a folder track and everything inside it, following what goes in or out |

Two tags can never have the same name (whatever their kind, case ignored): a name already
taken is refused, and tags made automatically get a number ("BRASS 2").
Before a selection tag is made, the script lists the selected tracks that are already in
other tags and asks whether to go on.

A tag takes the colour of its first coloured track, unless you give it its own colour.
When none of its tracks has a colour, it stays grey (light grey when it is on).
The icons can be hidden (Settings > Display > Show tag type icons).

---

## 3. Mouse shortcuts

The **Help** button of the tags window (next to **Close**, in every tab) shows this help in its own window; **Open PDF** opens the PDF.

### On a tag

| Action | Result |
|---|---|
| **Click** | show only the tracks of this tag, and scroll to them. Click again: everything shown |
| **Right-click** | scroll to the tag's first shown track; the tag flashes once. If none of its tracks is shown, it flashes three times and a tip says that a click shows them. A right-click never turns a tag on |
| **Ctrl+right-click** | tag menu |
| **Ctrl+click** | add / remove this tag (several tags on at once) |
| **Shift+click** | turn on every tag between the last clicked one and this one |
| **Ctrl+Shift+click** | *keep only* (green outline): among the shown tracks, keep only those also in this tag |
| **Ctrl+Shift+right-click** | *exclude* (red outline, struck-through name): hide the tracks of this tag |
| **Ctrl+Alt+drag** | move the tag (switches to manual sorting) |

Example: click **WIND**, then Ctrl+Shift+click **INSTRU** = the wind tracks that have an instrument.

### On a separator

| Action | Result |
|---|---|
| **Right-click** | Rename separator... / Remove separator |
| **Ctrl+Alt+drag** | move the separator |

To hide a separator without removing it, untick its **Visible** box in the tags window.
To remove several separators at once, select them in the tags window and choose **Remove**.

### Window

| Action | Result |
|---|---|
| **Right-click** on an empty area, on MASTER, ALL, a top icon or the search box | main menu |
| **Mouse wheel** | scroll the tag list (the top buttons stay in place) |
| **Ctrl+mouse wheel** | text size (13 to 40), same as Settings > Buttons > Font size |
| **Space** | play / stop (as in REAPER) |

> These shortcuts avoid Alt on purpose: Linux Mint uses Alt+click to move windows.

---

## 4. Top buttons

Each one can be shown or hidden in **Settings > Display**.

| Button | Result |
|---|---|
| **MASTER** | show / hide the master track. Yellow dot = visible |
| **ALL** | show every track for a moment. The tags stay as they were, greyed, and come back with a second click or as soon as a tag is used. Yellow dot = on. Shows the number of tracks of the project when *Show track count on tags* is ticked |
| **▼ (uncollapse)** | open the visible folders (nested ones too) and the folders that contain visible tracks |
| **▶ (collapse)** | close the visible folders (nested ones too). Folders hidden by a tag are never touched |
| **arrows meeting (minimize)** | set every track to its minimum height (always reduces; enlarge again with REAPER). Locked heights are left alone |
| **gear (settings)** | open the tags window on the last tab used; click again to close it |
| **search...** | type to show only the tracks whose name contains the text (see *Syntax*). Escape or the **x** clears it |

When MASTER and ALL do not fit side by side, they go on two rows.
At the bottom of the tags, **+ track name** makes a selection tag from the selected track
(can be hidden in Settings > Display).

---

## 5. Keeping your place in the project

When the shown tracks change (tag click, ALL, collapse / uncollapse, minimize), the
track that was at the top of the view stays at the same place. Example: click
**BASS**, then **ALL**: the bass tracks stay at the top instead of jumping away.

Pinned tracks (REAPER 7) are ignored for this, and with **Keep pinned tracks
visible** they stay shown whatever the tags.

---

## 6. Menus and tags window

### Main menu (right-click on an empty area or on the top buttons)

- **New tag** — Selection tag (from the selected tracks) / Folder tags (one per folder track; says first how many tags will be created) / Rule tag...
- **Edit tags...** — opens the tags window
- **Undo tags / Redo tags** — the name of the action is shown (REAPER's Ctrl+Z does not undo tag edits)
- **Dock** or **Undock** (says what the click does), and **Show title bar** (greyed when docked)
- **Settings...** — opens the tags window on its Settings tab
- **Quit**

### Tags window

Four tabs: **Tags**, **Overview**, **Settings** and **Syntax**. The Tags tab is described in
section 7.

### Settings tab

- **Configuration**: Load configuration... / Save configuration... (see section 9), name of the last one, presets folder with *Open folder*; **Default for projects without tags**: *Choose...* a `.ttconf` file whose tags are given to every project that has no tags yet (new projects, older projects never used with Track Tags), or *None*
- **Display**: master button / ALL button / icon buttons (uncollapse, collapse, minimize, settings) / search box / track count on tags / tag type icons / "+ track" button / own bar background colour (else the REAPER theme's) / **Hidden tags opacity** (10 to 100 %): how greyed the hidden tags are in the Tags tab
- **Behaviour**: sort buttons by track index or alphabetically (separators hidden, not removed) or manually (Ctrl+Alt+drag); keep pinned tracks visible; show closest parent track (folder tags: also the folder just above); **Launch with REAPER**: opens Track Tags each time REAPER starts (a few lines are added to `Scripts/__startup.lua`, and removed when unticked)
- **Buttons**: font size (same as Ctrl+wheel), side margins, top margin, height (× font size), space between buttons, edge radius and thickness, **Tag text in the bar** on the left (default) or centred, applied at once; *Reset to defaults*

The window grows by itself once so that the whole Settings tab shows without scrolling.

**Help** and **Close** are at the bottom of every tab.

### Overview tab

Every track of the project with its colour and the tags it belongs to; tracks without any
tag show **(no tag)** in orange. At the top: how many tracks are tagged and untagged, a
**Untagged only** box and a filter by name. Click a row to select the track and bring it
into view.

### Syntax tab

How to write a search and a rule pattern, with examples (summary in section 8).

### Tag menu (Ctrl+right-click on a tag)

- Rename tag
- Remove tag — on a lit tag while several are lit: removes all lit tags, after a warning
- Update from the selected tracks (selection tags: replace its tracks by the selected tracks)
- Edit rule... / Copy as selection tag (rule tags: makes a selection tag with the tracks the rule finds now; it is no longer updated by the rule)
- Insert separator before / after (manual sorting only)
- Set colour... / Use track colour (selection and folder tags)

---

## 7. Tags tab

Every tag and separator of the bar, one per row, in the bar order. The number of tags is
shown on the tab.

**Show in this list**: Rule tags / Selection tags / Folder tags (kept between openings).
Rows can be moved only when every kind is shown and the bar is sorted manually.

| Column | Meaning |
|---|---|
| **#** | grip, place in the bar and kind icon. Drag the grip to move the row (manual sorting): the bar follows, and a move in the bar moves the row |
| **Visible** | show this tag or separator in the bar; unticked, it is hidden, not removed, and greyed in this list (Settings > Display > Hidden tags opacity). The box in the column title shows or hides every tag of the list at once (a dash = some shown) |
| **Name** | drawn like the tag in the bar, with its colour and kind icon; type to rename it. For a separator: its title. The column keeps its width when the window is resized: drag its right edge to change it |
| **Match** | rule tags: `Contains` (plain text), `Glob` (`*` `?` `[abc]`, whole name), `Regex` (full regular expression) |
| **Not** | rule tags: invert, the tracks that do **not** match |
| **Pattern / Tracks** | rule tags: the text to look for in the track names. Selection and folder tags: their tracks, in a greyed field (set automatically, not editable here) |
| **Aa** | rule tags: ticked, upper / lower case ignored |
| **Filter** | rule tags: none, is a folder track, is inside a folder, has an instrument (bypassed, offline, renamed or inside a container, even an offline one), has a MIDI input, has MIDI items, has audio items, has receives, has no name |
| **Colour** | the colour of the tag: click to give it a colour of its own, **x** to go back to the colour of its tracks |
| **Children** | rule tags: `include`, also the tracks inside a matching folder |
| **Fl** | rule tags: also show the folder that contains each matching track |
| **Hits** | number of tracks of the tag |
| **...** | row menu (also right-click anywhere on the row) |

A rule tag takes a track when its name matches the pattern **and** the track passes the filter.

**Selecting rows**: click, Ctrl+click, Shift+click on the grip. A change made on one selected
row is made on all the selected rows of that kind. **Escape** clears the selection,
**Delete** (or the **Remove selected** button) removes the selected rows.

**Row menu**: Select its tracks (in the project, and scroll to them) / Duplicate (rule and
selection tags; the copy is named "DRUMS 2", "DRUMS 3"...) / Copy as selection tag (rule
tags: a selection tag with the tracks the rule finds now) / Update from the selected tracks
(selection tags) / Remove.

**Buttons**: **+ Rule tag**, **+ Selection tag** (from the selected tracks), **+ Folder tags**
(one for every folder track that has none) and **+ Separator** (manual sorting only). New
rows go under the selected row. **Remove selected** removes the selected rows (a warning
first when there are several). **Undo** / **Redo** (also Ctrl+Z / Ctrl+Shift+Z in this
window) share their history with the bar.

Below the table, the **Pattern tester** tries a pattern on any text. Rules are saved in
the project.

Tip: tracks without items are neither MIDI nor audio; use *has an instrument* for them.

---

## 8. Syntax

### Search box

| You type | Shows |
|---|---|
| `basse` | tracks whose name contains "basse" (case ignored) |
| `#i` | tracks with an instrument |
| `#i piano` | tracks with an instrument AND "piano" in their name |
| `#r` | tracks that receive from other tracks (buses, returns...) |
| `#s` | tracks that send to other tracks |
| `#fx` | tracks with at least one FX |
| `#fx reverb` | tracks with an FX whose name contains "reverb" |

### Rule patterns

- **Contains**: the text as it is. `gtr` finds *Gtr L*, *Acoustic GTR*...
- **Glob**: the whole name. `*` any text, `?` one character, `[abc]` one of a, b, c
  (`[!abc]` none of them). `Gtr*` = names starting with Gtr; `Vox ?` = *Vox 1*, *Vox A*.
- **Regex**: found anywhere unless `^` (start) or `$` (end) is used. `.` any character,
  `* + ?` repeats, `a|b` a or b, `( )` group, `\d` digit, `\w` letter or digit, `\s` space,
  `\b` word edge. `^(Gtr|Guit)` = names starting with Gtr or Guit; `\d+$` = names ending
  with a number.

---

## 9. Saving

- **Display settings and the place of the bar** (docked or floating, size) are the same
  for every project, new ones included.
- **Tags, separators, order, on/off states and rules** are saved **in each project**.
  Changing a display setting does not mark the project as modified; changing the tags does.
- **Save configuration...** writes everything (tags, separators, order, rules, display and
  button settings) to a `.ttconf` file in the `presets` folder. **Load configuration...**
  replaces the configuration of the current project; tags are matched to tracks by GUID,
  then by name, so a file works across projects.
- **Undo tags / Redo tags** in the main menu, or **Undo / Redo** in the tags window (30 steps
  per project, one history for both) covers: create, remove, rename, duplicate and move tags,
  rule and colour edits, show / hide, insert / rename / move / remove separators, load
  configuration. Switching tags on or off is not recorded.
- A **default configuration** (Settings > Configuration) gives its tags to every project
  that has no tags yet. Projects that already have tags are not changed.
- Project templates keep their tags.
- **Launch with REAPER** writes a small marked block in `Scripts/__startup.lua`; nothing else in that
  file is changed, and the block is removed when the box is unticked.
- The tags window keeps its position and size from one opening to the next.

---

## 10. Credits and licence

- Original script: **Track Tags** by spk77 (based on Tracktion 6 track tags).
- `lib/regex.lua`, `lib/matcher.lua`, `lib/theme.lua`: from
  [AutoColor](https://michal-bartak.github.io/Reaper-AutoColor/) by Michal Bartak (MaXyM), MIT licence
  (see `lib/LICENSE-AutoColor.txt`).
- Custom version: Laurent Lamy (lolol on the Cockos forum).

---

## Support

Lolol_Track Tags is free. If you find it useful, you can support it here:
[ko-fi.com/laurentlamy](https://ko-fi.com/laurentlamy)
