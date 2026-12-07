-- Gentoo port: upstream's default/hypr/toggles.lua for Hyprland configs that don't load Omarchy's
-- own files. It applies the toggles Omarchy's menu writes to ~/.local/state/omarchy/toggles/hypr
-- (glassy bar and dock, window corners, no window gaps, single-window aspect ratio, no animations,
-- opaque or glassy windows).
-- Load it from your hyprland.lua after your own look settings, so a toggle wins over them:
--   pcall(dofile, "<repo>/port/hypr/toggles.lua")

local root = debug.getinfo(1, "S").source:match("^@(.*)/port/hypr/toggles%.lua$")
local state_home = os.getenv("XDG_STATE_HOME")
if state_home == nil or state_home == "" then state_home = os.getenv("HOME") .. "/.local/state" end
local toggles_dir = state_home .. "/omarchy/toggles/hypr"
package.path = toggles_dir .. "/?.lua;" .. root .. "/?.lua;" .. package.path

-- Upstream's glass module (used by the glassy toggles) asks Omarchy's o.software_rendering_defaults().
-- Omarchy's `o` is not loaded here, so a stand-in answers "not software rendering" while the toggles load.
-- shortcut: glassy toggles blur even when rendering on the CPU; port the check if that matters.
local had_o = rawget(_G, "o")
if had_o == nil then
  _G.o = {
    software_rendering_defaults = function() return false end,
    -- Upstream's o.window (default/hypr/helpers.lua) without its floating-app bookkeeping: a class
    -- pattern or a match table, plus the rule's fields.
    window = function(match, rules)
      rules.match = type(match) == "string" and { class = match } or match
      -- Gentoo port: Omarchy tags the windows it makes see-through ("transparent-window") in its own
      -- window rules, which other configs don't load. Opaque Windows then covers every window, and
      -- overrides the config's own active/inactive opacity, so it still means "nothing see-through".
      if rules.match.tag == "transparent-window" and rules.opacity == "1 1" then
        rules.match = { class = ".*" }
        rules.opacity = "1 override 1 override"
      end
      hl.window_rule(rules)
    end,
  }
end
local require_all = dofile(root .. "/default/hypr/require_all.lua")
local ok, err = pcall(require_all.files, toggles_dir, nil, {
  reload = true,
  exclude = {
    -- As upstream: never load these legacy files as code.
    ["touchpad-disabled"] = true,
    ["touchscreen-disabled"] = true,
  },
})
if had_o == nil then _G.o = nil end
if not ok then print("omarchy toggles: " .. tostring(err)) end
