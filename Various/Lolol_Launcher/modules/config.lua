-- config.lua : constants and default settings.

local Config = {}

Config.NAME     = "Lolol Launcher"
Config.VERSION  = "1.3.2"
Config.FONT_SIZE = 13            -- same text size and spacing as Lolol_Startup Actions
Config.RECENT_MIN, Config.RECENT_MAX = 10, 50
Config.EXT_KEY  = "Lolol_Launcher"   -- ExtState section / data folder name
Config.UNDO_MAX = 100

-- Column definitions. `id` is stable (saved in settings, used for sorting).
Config.COLUMNS = {
  { id = "name",     width = 260, stretch = true  },
  { id = "path",     width = 380, stretch = true  },
  { id = "modified", width = 130, stretch = false },
  { id = "created",  width = 130, stretch = false },
  { id = "size",     width = 80,  stretch = false },
}

Config.DEFAULT_SETTINGS = {
  columns         = { name = true, path = true, modified = true, created = false, size = true },
  date_format     = "%d/%m/%Y %H:%M",
  close_on_open   = true,          -- close the launcher after opening a project
  open_in_new_tab = false,         -- Enter / double-click opens in a new tab
  confirm_remove  = true,          -- ask before removing lines
  show_full_path  = false,         -- false = folder only, shortened from the left
  templates_subdirs = true,        -- scan ProjectTemplates sub folders
  max_recent      = 50,            -- number of recent projects shown (10 to 50)
  greyed_last     = false,         -- greyed lines always at the bottom, whatever the sort
  missing_last    = false,         -- missing files always at the bottom, whatever the sort
  grey_alpha      = 0.40,          -- opacity of greyed lines
}

-- Layout remembered between sessions (window position/size, column widths, sort).
Config.DEFAULT_LAYOUT = {
  windows = {},     -- [window id] = { x, y, w, h }
  widths  = {},     -- [column id] = pixels
  sort    = {},     -- [tab] = { col = "name", asc = true }
}

return Config
