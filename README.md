# Omarchy Shell for Gentoo

**[Omarchy](https://omarchy.org)'s Quickshell desktop shell, ported to Gentoo with OpenRC and
elogind.** No systemd, no UWSM, no pacman: the bar, dock, menu, lock screen, notifications
and plugins you know from Omarchy, running on your own Hyprland setup.

> A port, not a rewrite. Extracted from Omarchy source code. Upstream files are reused as they are; every change is a small,
> commented `Gentoo port:` diff. The port never installs software for you.

> [!WARNING]
> **AI-made port.** The porting work (scripts, QML edits, tests and documentation) was done by
> AI coding agents, **OpenAI Codex** and **Anthropic's Claude Code**, directed and checked by the
> maintainer on a real Gentoo desktop. It is not affiliated with or endorsed by Omarchy.
> Read what a script runs before you trust it, and see [`docs/PORT-STATUS.md`](docs/PORT-STATUS.md)
> for what was actually tested.

## How complete is it?

**About four fifths of Omarchy's shell runs on Gentoo**, counted against upstream
revision `8351a1450`:

| Part | Ported | |
|---|---|---|
| Shell plugins (bar widgets, panels, services, overlays) | **39 of 44** | 89% |
| Menu entries, not counting the sections left out on purpose (Install, Remove, Update, screensaver, Arch-only setup) | **155 of 181** | 86% |

Not ported: four Arch/systemd plugins the maintainer can't test (dropbox, fingerprint,
local-models, tailscale; [`docs/PORTING-PLUGINS.md`](docs/PORTING-PLUGINS.md) shows how to port
them yourself; system-update is left out on purpose), and a few menu entries: Appearance →
Branding (left out on purpose), some Learn links, and Arch-only system entries (snapshots, hibernate, Tiny).
Details in [`docs/TODO.md`](docs/TODO.md).

## What you get

| | |
|---|---|
| **Bar** | Workspaces, media, clock, weather, indicators (recording, do not disturb, stay awake, night light, reminders), tray, Bluetooth, microphone, audio, network with DNS switching, monitor panel |
| **Launcher** | Dock with pins, app grid, the Omarchy menu (Super+Alt+Space) |
| **Desktop** | AI usage panel for Claude Code, Codex and other coding agents, notifications with history, on-screen volume, clipboard history, emoji picker, wallpaper switcher with Omarchy's 101 theme wallpapers, 26 themes |
| **Session** | Lock screen (PAM), idle lock, lock before suspend, polkit agent, power menu through elogind |
| **Capture** | Screenshots ([omasnap](https://github.com/omacom/omasnap)), screen recording (with desktop/mic audio, optional webcam), OCR, colour picker, QR |
| **Tools** | Reminders, network and disk speed tests, night light, keybinding viewer, default browser/editor, git setup |
| **Commands** | Omarchy's `omarchy` command center for everything ported (`omarchy commands`), the upstream plugin system (`omarchy plugin add/enable/disable/update/remove`) and `omarchy-shell` |

Ported for other hardware but off by default: battery and power profiles, Wi-Fi QR code,
Shure MV7+ microphone, world clock (elsewhen), laptop display/touchpad/touchscreen
toggles, LocalSend sharing, the camera relay and tuning panel for Snapdragon / Intel IPU7
laptops. Not ported: Omarchy's installer and update menus (Install, Remove, Update) and the
screensaver.
The full list is in [`docs/TODO.md`](docs/TODO.md) (Decisions).

## Requirements

- Gentoo with **OpenRC** and **elogind**
- **Hyprland 0.57+ with a Lua config** (`gui-wm/hyprland` from the
  [hyproverlay](https://codeberg.org/hyproverlay/hyproverlay) overlay)
- **Quickshell 0.3.2** (`gui-apps/quickshell` from [GURU](https://wiki.gentoo.org/wiki/Project:GURU)), Qt 6
- NetworkManager, PipeWire with WirePlumber, BlueZ

Packages the shell uses:

```bash
sudo emerge -av gui-apps/quickshell x11-terms/kitty app-misc/jq net-misc/socat gui-apps/wl-clipboard \
  gui-apps/grim gui-apps/slurp gui-apps/hyprsunset gui-apps/hyprpicker gnome-extra/zenity \
  app-misc/fastfetch dev-lang/lua:5.4 dev-python/pygobject x11-misc/xdg-utils \
  sys-apps/xdg-desktop-portal gui-libs/xdg-desktop-portal-hyprland \
  media-video/gpu-screen-recorder media-video/ffmpeg app-text/tesseract sys-process/at
```

The bar's menu button uses **JetBrainsMono Nerd Font** (the Gentoo glyph).

Optional, per feature:

| Feature | Package |
|---|---|
| Screenshots | [omasnap](https://github.com/omacom/omasnap), built from source (needs `kde-plasma/layer-shell-qt`, `app-arch/libdeflate`, CMake) |
| Network speed test | [omarchy-speedtest](https://github.com/omacom/omarchy-speedtest), built with `dev-lang/go` |
| QR code capture | `media-gfx/zbar` |
| Wi-Fi QR code | `media-gfx/qrencode` |
| Recording with webcam | `media-libs/libv4l[utils]` |
| Laptop camera relay and tuning panel (Snapdragon / Intel IPU7 laptops Omarchy has a tuning for) | `media-libs/libcamera[gstreamer]`, `media-plugins/gst-plugins-v4l2`, `media-libs/gstreamer[introspection]`, `media-libs/libv4l[utils]`, the out-of-tree v4l2loopback kernel module, and OpenRC user services (`pam_openrc`). Turn it on with `port/run omarchy-camera-tuning on` and `omarchy plugin enable omarchy.camera` |
| Power profiles | `sys-power/power-profiles-daemon` |
| Faster wallpaper thumbnails | `media-libs/vips` |
| GitHub sign-in (Setup → Git) | `dev-util/github-cli` |
| Plugin hot reload | `sys-fs/inotify-tools` |
| Sharing | LocalSend (Flatpak or AppImage, with a `localsend` command on PATH) |

## Installation

**Quick way:** `install.sh` does steps 1, 6 and 7 below, checks step 5, prepares the wallpapers
of step 3 and sets Tokyo Night with its wallpaper if you have no theme yet. It prints what is left
to do by hand: packages to emerge, atd (step 4), trying it nested (step 2). It is a **dry run unless
you pass `--apply`**, and never uses sudo. A dry run lists the problems; `--apply` refuses while
another bar, notification daemon, polkit agent or Quickshell is running, a required command is
missing, or your Hyprland config is not Lua. Read the dry run first:

```bash
curl -fsSL https://raw.githubusercontent.com/sxnvte666/omarchy-extracted/main/install.sh | bash
curl -fsSL https://raw.githubusercontent.com/sxnvte666/omarchy-extracted/main/install.sh | bash -s -- --apply
```

Piped like this, it clones into `~/.local/share/omarchy-gentoo` (`--dir DIR` for another place), or
updates the clone already there (`git pull --ff-only`; it refuses a clone with local changes). From
inside a clone, run `./install.sh` instead. Running it again updates the clone and the wallpaper copies
and leaves the rest alone: an existing theme, wallpaper, commands in `~/.local/bin` (even ones that are
not the port's) and a config that already starts the shell. Your `hyprland.lua` is copied to
`hyprland.lua.bak-omarchy-<timestamp>` before its one line is added.

By hand:

**1. Clone** anywhere you like; the examples use `~/.local/share/omarchy-gentoo`.
`--recursive` also fetches Omarchy's wallpapers (the `backgrounds/` submodule, about 80 MB).

```bash
git clone --recursive https://github.com/sxnvte666/omarchy-extracted.git ~/.local/share/omarchy-gentoo
cd ~/.local/share/omarchy-gentoo
```

**2. Try it first** in a nested Hyprland window, without touching your desktop
(Ctrl+Alt+M menu, Ctrl+Alt+Space apps, Ctrl+Alt+Shift+Q to close):

```bash
port/try-nested
```

**3. Pick a wallpaper and a theme.** First prepare Omarchy's own wallpapers for the
switcher (they ship as WebP; this writes JPEG copies to `~/.cache/omarchy/backgrounds`,
takes about half a minute, and needs only ffmpeg). The wallpaper is a link to any PNG or JPEG:

```bash
port/backgrounds-convert          # again after `git submodule update`
port/wallpaper-set ~/Pictures/Wallpapers/my-wallpaper.jpg
port/theme-set tokyo-night        # any folder name under themes/
```

**4. Start reminders' timer service** (reminders are `at` jobs):

```bash
sudo rc-update add atd default && sudo rc-service atd start
```

**5. Stop anything that would compete** for the same roles, and remove it from your autostart:
another notification daemon (mako, dunst, swaync, fnott), another polkit agent, another bar
(waybar, ags, hyprpanel) or Quickshell config.

**6. Add the shell to your Hyprland Lua config.** Add this line at the **end** of
`~/.config/hypr/hyprland.lua` (adjust the path to where you cloned it):

```lua
pcall(dofile, os.getenv("HOME") .. "/.local/share/omarchy-gentoo/port/hypr/shell.lua")
```

[`port/hypr/shell.lua`](port/hypr/shell.lua) starts the shell with Hyprland, lets a restarted shell
take over the lock screen, binds Omarchy's default keys (Super+Space apps, Super+Alt+Space menu,
Super+Ctrl+V clipboard, Super+Shift+L lock, Super+Ctrl+Space wallpaper switcher, Print screenshot,
Alt+Print screen recording, Super+M minimize) and loads the port's other Hyprland files (monitor
panel settings, webcam overlay rules, theme borders, Appearance toggles, workspace layouts). Loaded
last, it comes after your monitor rules and look settings, as those files need. A key your own
config binds too runs both: remove one. For other keys, copy what you need from the file into your
config instead of loading it.

**7. Optional: the `omarchy` and `omarchy-shell` commands.** `omarchy` is Omarchy's command center
(`omarchy theme set "Tokyo Night"`, `omarchy plugin list`; `omarchy commands` lists what this port has).
`omarchy-shell` is upstream's IPC command (`omarchy-shell <target> <method> [args]`), which third-party
plugins document.

```bash
ln -s ~/.local/share/omarchy-gentoo/port/omarchy ~/.local/bin/omarchy
ln -s ~/.local/share/omarchy-gentoo/port/omarchy-ipc ~/.local/bin/omarchy-shell
omarchy plugin list
omarchy plugin enable omarchy.battery
```

> [!NOTE]
> **Plugins may not work on Gentoo.** Omarchy's plugins are written for Arch: many call
> pacman, systemd (`systemctl`, user units), UWSM or `sudo`, or expect Omarchy's own
> Hyprland config. The built-in plugins that this port did not adapt (dropbox, fingerprint,
> local-models, system-update, tailscale) are refused by `omarchy plugin enable` with the
> reason; [`docs/PORTING-PLUGINS.md`](docs/PORTING-PLUGINS.md) explains how to port one, also with an AI agent (it has a prompt to paste). **Third-party plugins are not checked at all**:
> they run unsandboxed inside the shell, so read what a plugin runs before you add it,
> and expect some to fail or need porting.

**8. Log out and back in.** The shell starts with Hyprland.

## Uninstall

Remove the `port/hypr/shell.lua` line from `~/.config/hypr/hyprland.lua` (or put back the
`hyprland.lua.bak-omarchy-*` copy the installer made), then log out. Then delete the clone, the
`~/.local/bin/omarchy` and `~/.local/bin/omarchy-shell` links, and `~/.cache/omarchy/backgrounds`.
Theme sync's files are in `~/.local/state/omarchy`; remove the includes you added to your app configs first.

## Everyday use

| | |
|---|---|
| Menu | Super+Alt+Space, or the Gentoo logo on the bar |
| Themes | Menu → Appearance → Theme, or `omarchy theme set <name>` (`omarchy theme list`) |
| Wallpaper | Super+Ctrl+Space, Menu → Appearance → Wallpaper, or `omarchy theme bg set <image>` (PNG or JPEG) |
| Plugins | Menu → Setup → Plugins, or `omarchy plugin ...` |
| Commands | `omarchy commands` lists every Omarchy command this port has, e.g. `omarchy theme set "Tokyo Night"`; `omarchy <group> --help` |
| Shell config | `port/session.json` (bar layout, dock pins, idle timeout, disabled plugins) |
| Talk to the shell | `omarchy shell <target> <method> [args]` (or `omarchy-shell ...`), and the shortcuts `port/omarchy-ipc apps \| menu \| clipboard \| ping` |

Notifications and clipboard history stay inside the clone, in `port/state/` (not in Git).

## Make it yours

Most of the shell is set up by using it; the rest lives in a few plain files.

### Where your settings live

Settings you write by hand, inside the clone (`<repo>`) or in your home directory:

| File | Holds | Who writes it |
|---|---|---|
| `<repo>/port/session.json` | Bar layout and widgets, dock pins and options, idle timeout, disabled plugins | You and the shell (not in Git; first launch copies it from `port/session.default.json`, Omarchy's defaults) |
| `<repo>/port/menu-user.jsonc` | Your own menu entries | You (create it; not in Git) |
| `~/.config/omarchy/shell.toml` | Look overrides for every theme: font size, spacing, bar size, colours | You; Monitor panel → text size also edits `[font]` |
| `<repo>/themes/<name>/` | Themes (`colors.toml`, optional `shell.toml`) | You, for your own themes |
| `~/.config/hypr/` | Keybindings, autostart, monitor rules: your Hyprland config | You |
| `~/.config/omarchy/plugins/` | Third-party plugins | `omarchy plugin add / remove` |

Choices the shell saves for you when you pick something:

| File | Holds |
|---|---|
| `<repo>/port/theme`, `<repo>/port/background` | Links to the current theme and wallpaper (`port/theme-set`, `port/wallpaper-set`; neither link is in Git) |
| `~/.local/state/omarchy/monitors/settings` | Monitor panel resolution, scale and rotation (applied by `port/hypr/monitor-settings.lua`) |
| `~/.local/state/omarchy/settings/weather.json` | Weather location |
| `~/.local/state/omarchy/defaults/editor` | Default editor (Setup → Defaults) |
| `~/.local/state/omarchy/current/theme/` | App theme files generated for the current theme (`port/theme-sync`); include them from your app configs |
| `~/.cache/omarchy/backgrounds/` | JPEG copies of Omarchy's theme wallpapers (`port/backgrounds-convert`) |
| `~/.config/mimeapps.list` | Default browser, and text files opening in your editor |
| `<repo>/port/state/` | Notification history, clipboard history, stay-awake (private, not in Git) |

Keep `port/session.json` and `port/menu-user.jsonc` with your dotfiles if you want to carry
your setup to another machine; the files under `~/.local/state` are written again whenever you
make those choices in the shell.

**Bar.** Use the bar itself: drag empty bar space (or click and hold) to move it to another
screen edge, double-click empty space in the middle to cycle the background (clear,
glassy, opaque), and drag widgets to reorder them. Turn widgets on or off under
Menu → Setup → Plugins, or with `omarchy plugin enable|disable <id>` (`omarchy plugin list`
shows the ids). To edit by hand, change `bar.layout` in `port/session.json`. It has five
slots, `left`, `centerBegin`, `center`, `centerEnd` and `right`, and some widgets take
options:

```json
"center": [
  { "id": "omarchy.clock", "format": "ddd d MMM HH:mm" }
]
```

**Dock.** Right-click the dock's apps button for its settings (edge, when it shows,
background), right-click an app to pin or unpin it, and drag to reorder. In
`port/session.json`, `dock` holds `position` (`top`, `bottom`, `left`, `right`), `visibility`
(`always`, `first-app`, `hidden`, `off`), `background` (`auto`, `glassy`, `none`) and the
`pinned` list of desktop-file ids.

**Idle.** `idle.lock` in `port/session.json` is the number of seconds before the screen
locks; `0` turns idle locking off.

**Night light warmth.** The one setting this port adds to Omarchy (there is no menu entry for
it). Omarchy's night light is always 4000 K; add this to `port/session.json` and restart the
shell to choose your own (1000 to 5999 K, lower is warmer):

```json
"nightlight": { "temperature": 3500 }
```

**Theme.** Pick one under Menu → Appearance → Theme: a grid of theme previews (Noir and
Pistachio Noir get a colour swatch). To make your own, copy a folder in
`themes/` (for example `themes/noir`), edit its `colors.toml`, and select it with
`omarchy theme set <folder-name>` (or `port/theme-set <folder-name>`).

**Apps follow the theme** (Omarchy's theme sync). Every theme switch renders Omarchy's app
templates ([`default/themed/`](default/themed/)) into `~/.local/state/omarchy/current/theme/`:
`kitty.conf`, `btop.theme`, `neovim.lua`, `alacritty.toml`, `foot.ini`, `ghostty.conf`,
`helix.toml`, `claude.json` and more. An app follows once its own config includes that file:

```
# ~/.config/kitty/kitty.conf (last include wins)
include ~/.local/state/omarchy/current/theme/kitty.conf

# ~/.config/btop/btop.conf, plus: ln -snf ~/.local/state/omarchy/current/theme/btop.theme ~/.config/btop/themes/current.theme
color_theme = "current"
```

Running kitty and btop windows recolour at once. Claude Code gets the theme as
`~/.claude/themes/omarchy.json`; pick it with `/theme`. The port never edits your app configs and
leaves out upstream's VS Code, browser, GTK/Qt and keyboard-backlight setters. To turn theme sync
off: `touch port/state/theme-sync-off && port/theme-sync`.

**Wallpapers and themes go together.** The switcher shows all of Omarchy's wallpapers next to
your own (`~/Pictures/Wallpapers`, `~/.config/omarchy/backgrounds/<theme>/`). Picking an Omarchy
wallpaper also switches to its theme; picking one of yours changes only the wallpaper. Switching
theme switches to that theme's first Omarchy wallpaper, unless your wallpaper is one of your own:
that one stays. Themes without Omarchy wallpapers (Noir, Pistachio Noir) keep the current one.

**Fine-tuning the look.** Create `~/.config/omarchy/shell.toml` to override any theme value
for every theme: font size, spacing, bar size, colours of controls and popups. The keys
are the ones in [`default/themed/shell.toml.tpl`](default/themed/shell.toml.tpl); yours win
over the theme's:

```toml
[font]
base-size = 13

[spacing]
scale = 1.1

[bar]
size-horizontal = 30
```

**Menu.** Add or change entries in `port/menu-user.jsonc` (create it; it is not in Git).
It uses the format of `port/menu.jsonc` and is merged over it by id: reuse an id to change
that entry, or add a new one. Dotted ids place an entry in a submenu, and `when` hides
it unless a shell condition succeeds:

```jsonc
{
  "trigger.htop": {"icon": "󰍛", "label": "System Monitor", "when": "command -v htop >/dev/null", "action": "omarchy-launch-tui htop"}
}
```

**Keys.** Keybindings live in your own Hyprland config; step 6's `port/hypr/shell.lua` adds
Omarchy's defaults. Give each one a
`description` and it shows up, searchable and runnable, in Menu → Learn → Keybindings.

> [!TIP]
> Edit `port/session.json` by hand only while the shell is stopped, or restart it
> afterwards: the shell rewrites that file when you change things from the bar or dock.
> It is yours and not in Git, so `git pull` never touches it. Delete it to start over
> from Omarchy's defaults (`port/session.default.json`) on the next launch.

## Documentation

- [`docs/README.LLM.md`](docs/README.LLM.md): the README for AI agents, with detailed notes on every ported feature and how it behaves on Gentoo
- [`docs/PORT-STATUS.md`](docs/PORT-STATUS.md): what was tested, how, and what was not
- [`docs/TODO.md`](docs/TODO.md): remaining work and the porting decisions
- [`docs/PORTING-PLUGINS.md`](docs/PORTING-PLUGINS.md): how to port the refused plugins and third-party ones, with a ready prompt for your AI agent
- [`AGENTS.md`](AGENTS.md): guide for AI coding agents working on this repo

## Credits

Omarchy is by David Heinemeier Hansson and contributors, released under the MIT License
(see [`LICENSE`](LICENSE)). This port reuses its shell, scripts and themes; the Noir and
Pistachio Noir themes come from the Pistachio shell. The port itself was written by OpenAI Codex
and Claude Code (see the disclaimer at the top).

## Repository layout

```text
.
├── README.md              this page
├── install.sh             installer for README's steps (dry run unless --apply)
├── AGENTS.md              guide for AI coding agents
├── LICENSE                Omarchy's MIT license
├── docs/
│   ├── README.LLM.md      the README for AI agents (detailed feature notes)
│   ├── PORT-STATUS.md     what was tested, how, and what was not
│   ├── TODO.md            remaining work and the porting decisions
│   └── PORTING-PLUGINS.md how to port plugins yourself (and a prompt for your AI agent)
├── shell/                 the Quickshell config: upstream QML with small `Gentoo port:` edits
│   ├── shell.qml          entry point
│   ├── Commons/, Ui/      shared colours, styles, widgets
│   ├── services/          shell-wide services
│   └── plugins/           bar, dock, menu, lock, notifications, clipboard, panels, …
├── port/                  everything Gentoo-specific
│   ├── launch             starts the shell (--standalone is the real desktop)
│   ├── try-nested         runs it in a nested Hyprland window for testing
│   ├── omarchy-ipc        talk to the running shell (apps, menu, clipboard, call …); as omarchy-shell, upstream's command
│   ├── omarchy            the `omarchy` command (upstream's, over port/bin)
│   ├── run                runs one port/bin command with the port's environment
│   ├── theme-set, theme-sync, wallpaper-set
│   ├── backgrounds-convert  makes Omarchy's WebP wallpapers usable (JPEG copies in ~/.cache)
│   ├── session.default.json  Omarchy's default shell config, copied to session.json on first launch
│   ├── session.json       your shell config (bar, dock, idle, plugins; not in Git)
│   ├── shell.json         side-by-side preview profile
│   ├── menu.jsonc         the menu
│   ├── theme → ../themes/…, background → your image (links)
│   ├── bin/               the only commands the shell runs: audited links into bin/, or ported copies
│   ├── hypr/              Lua for your Hyprland config (shell.lua: start, keys, the other files)
│   ├── tests/             focused test scripts
│   └── state/             private runtime state (not in Git)
├── themes/                upstream themes plus Noir and Pistachio Noir
├── icons/                 Omarchy's app icon sets (Appearance → Icons)
├── backgrounds/           Omarchy's theme wallpapers (git submodule: omacom/omarchy-themes-backgrounds)
├── bin/                   upstream Omarchy commands, untouched and not on PATH (many are Arch-only)
├── default/, config/      upstream defaults; the shell reads its translations (default/i18n) and a few defaults from here
└── applications/          upstream desktop entries: the default editor, and the dock's Terminal and Browser
```
