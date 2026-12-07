-- Gentoo port: upstream's default/hypr/workspace-layouts.lua for Hyprland configs that don't load
-- Omarchy's own files. It applies the default workspace layout Appearance → Workspace Layout saves
-- (tiling, floating or scrolling) to ~/.local/state/omarchy/workspace-layouts. Upstream's code
-- defines Omarchy's `o` helpers (default/hypr/helpers.lua) as a global while it loads.
-- Load it from your hyprland.lua after your own layout settings:
--   pcall(dofile, "<repo>/port/hypr/workspace-layouts.lua")

local root = debug.getinfo(1, "S").source:match("^@(.*)/port/hypr/workspace%-layouts%.lua$")
package.path = root .. "/?.lua;" .. package.path
require("default.hypr.workspace-layouts")
