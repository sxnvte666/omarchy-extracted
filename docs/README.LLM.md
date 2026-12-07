# Gentoo/OpenRC port

This is a work in progress. The side-by-side preview keeps Pistachio in charge of the desktop:

```bash
<repo>/port/launch
```

Stop it with Ctrl+C. Its configuration is `port/shell.json`. To try the fuller desktop in its own nested window, without replacing Pistachio:

```bash
<repo>/port/try-nested
```

The nested window has a private notification bus. Ctrl+Alt+M opens the menu, Ctrl+Alt+Space opens the app grid, Ctrl+Alt+V opens clipboard history, Ctrl+Alt+Enter opens Kitty, and Ctrl+Alt+Shift+Q exits. These bindings are registered; synthetic shortcut activation did not work in our test, so use the dock's app-grid button or Ctrl+C in the launching terminal if needed. The nested compositor has its own clipboard, but uses the host's audio and network services: changing those settings affects the real machine. Its private bus does not see host MPRIS players by default.

The separate standalone profile enables the Omarchy dock, application grid, notification service, clipboard history, wallpaper, media widget and a limited menu:

```bash
<repo>/port/launch --standalone
```

Its configuration is `port/session.json`. Run the standalone profile only when no other notification daemon owns the session bus. Do not rely on it as your sole desktop yet: the real-session switch (startup, one notification daemon and polkit agent) has not been done. Neither command changes Hyprland autostart or keybindings. To open the standalone application grid, menu or clipboard from another terminal, use `port/omarchy-ipc` (a wrapper around `bin/omarchy-shell` that sets `OMARCHY_PATH` itself):

```bash
<repo>/port/omarchy-ipc apps
<repo>/port/omarchy-ipc menu
<repo>/port/omarchy-ipc clipboard
<repo>/port/omarchy-ipc ping
<repo>/port/omarchy-ipc call shell summon omarchy.menu '{"menu": "appearance.theme"}'
```

It talks to the shell on `$WAYLAND_DISPLAY`; prefix `WAYLAND_DISPLAY=wayland-2` (or whichever socket) to reach a nested session, and it refuses a display whose socket does not exist instead of guessing. Unknown targets or methods and a shell that is not running exit with status 1 and a message. From Hyprland Lua bindings, for example:

```lua
hl.bind("CTRL + ALT + M", hl.dsp.exec_cmd("<repo>/port/omarchy-ipc menu"))
```

Bindings reach only the compositor they are registered in, and only plugins enabled in the running profile. To put it on PATH, link it yourself, e.g. `ln -s <repo>/port/omarchy-ipc ~/.local/bin/`.

Both profiles enable workspaces, clock, tray, audio and network. Audio and Ethernet information have been observed on this machine; changing audio settings and Wi-Fi actions have not been tested. DNS controls (network panel) use `port/bin/omarchy-dns`: upstream's NetworkManager global-DNS and per-connection settings, without systemd-resolved, which this machine does not use. Each change asks for your admin password; DHCP returns the connection to automatic DNS. The standalone profile opens normal application entries using `gtk-launch` and terminal entries with `kitty`. Dock pin changes are saved in the selected configuration; package removal through the grid is disabled. Choose a shell palette under Appearance → Theme or with `port/theme-set <theme-name>`; the initial palette is Tokyo Night. Noir and Pistachio Noir are ports of the Pistachio Shell palettes (`themes/noir`, `themes/pistachio-noir`); App theme files follow every theme switch (`port/theme-sync`, below). The standalone wallpaper is the image linked by `port/background`, initially your existing contours wallpaper. Choose a PNG or JPEG under Appearance → Wallpaper, or run `port/wallpaper-set /path/to/image`. The selection is stored as a link and applied to the running shell. Configurations replace rather than merge with Omarchy's defaults.

The launcher retains the normal HOME and adds only `port/bin` helpers to PATH. Notification state is private and stored in `port/state/notifications`. The standalone profile records clipboard history in `port/state/omarchy` (files are private and both state directories are excluded from Git). Clipboard paste is tested in Kitty and GTK; device-to-device sending is disabled.  Gentoo's Quickshell reports `Unrecognized pragma "OmarchyLoadPatch"`; Qt/Quickshell upgrades require retesting. No packages were installed.

The original commands remain in `bin/` for reference. Many assume Arch or systemd and are not safe to run on Gentoo. Enabling unported plugins can execute those commands or write to the usual Omarchy state directories.

The standalone profile enables the lock (on Gentoo's `/etc/pam.d/vlock`) and the polkit agent. Menu → System offers Lock, Suspend, Logout, Reboot (Alt: Reboot to BIOS) and Shutdown through `port/bin/omarchy-system`, upstream's script with elogind's `loginctl`, `elogind-inhibit`, `setsid` and Hyprland's exit in place of systemctl, systemd-run and uwsm. Inside the nested window, Logout closes only that compositor; **Suspend, Reboot and Shutdown act on the real machine** even from the nested window. `port/tests/power-test.sh` checks them with a stub `loginctl`.

A restarted shell can take over a lock whose shell crashed only when Hyprland sets `misc.allow_session_lock_restore = true`, as upstream's config does; `port/try-nested` sets it, your own Hyprland config does not yet. `port/tests/lock-crash-test.sh` checks this (stop Pistachio first: while another Quickshell runs, the takeover deliberately waits).

Only one polkit agent can serve a session. While Pistachio runs, its `pistachio-auth` owns it and the Omarchy agent logs that it could not register.

Both checks below passed with the real account (lock unlock; polkit Cancel not counted, correct password accepted). To repeat them with your real password (`pam_faillock` is on with its defaults: 3 failures lock the account for 10 minutes; `faillock --user $USER` shows the count):

1. Lock: `port/tests/lock-check.sh`, then type your password in the nested window.
2. Polkit: stop any other polkit agent (your previous shell's), `port/try-nested`, then in another terminal `WAYLAND_DISPLAY=wayland-2 pkexec /usr/bin/true` (or whichever socket the nested window has). Press Esc or Cancel once and check `faillock --user $USER`; Pistachio's notes say Quickshell's agent counts Cancel as a failure. Run it again and enter the correct password. Close the window, then start your previous shell again.

The standalone media widget reads MPRIS players. A volume-style overlay was tested in the nested session; playback and volume controls were not changed during validation.

The Gentoo menu provides Applications, Terminal, Clipboard, a night-light toggle, Appearance and System.

Night light uses the installed `hyprsunset` directly, without UWSM. It was tested on a nested compositor, including cleanup when its shell exits.

The bar's menu button shows the Gentoo glyph from JetBrainsMono Nerd Font (U+F30D) instead of the Omarchy logo font, which is not installed here.

Idle locks the standalone session after 5 minutes (`idle.lock` in `port/session.json`, seconds; 0 turns it off); the screensaver stays off because its program is not on Gentoo. Stay-awake state lives in `port/state/omarchy/indicators`. The standalone launch also runs `port/bin/omarchy-system-sleep-monitor`, which holds an elogind delay inhibitor and locks before suspend; it ends with the shell. `port/tests/idle-test.sh` checks both on a nested compositor.

Bluetooth is on the standalone bar. `port/bin/omarchy-bluetooth` is upstream's with OpenRC's `rc-service` for the service; power uses rfkill, which your session may change. Pairing, connecting and forgetting devices have not been tested.

Shell, menu and idle commands run with `bash -c` instead of upstream's login shell, because Gentoo's `/etc/profile` resets PATH and drops `port/bin`.

Your Hyprland config (`~/.config/hypr/lua/look.lua`) now sets `misc.allow_session_lock_restore = true`; the previous file is `look.lua.bak-omarchy-20261206230508`.

Real session (6 December 2026): Hyprland now starts the standalone shell (`~/.config/hypr/lua/autostart.lua`), and `vars.lua`/`binds/apps.lua` call `port/omarchy-ipc`: Super+Space app grid, Super+Alt+Space menu, Super+Shift+L lock, Super+Shift+P System menu, Super+Ctrl+V clipboard. Pistachio-only bindings (screenshots, switcher, overview, bar peek, minimize, tabbed) are commented out. The previous files are `*.bak-omarchy-20261206232007` next to them.

To go back to Pistachio: copy those four backups (autostart.lua, vars.lua, binds/apps.lua, binds/workspaces.lua) over the current files, `hyprctl reload`, then stop this shell by its exact PID (`kill $(pgrep -xf "quickshell -n -p <repo>/shell")`; never `pkill -f` a pattern that also matches your own command line) and start your previous shell.

Third-party plugins install the upstream way: `omarchy plugin add <git-url> [--enable]`, then `omarchy plugin list|enable|disable|update|remove`. They live in `~/.config/omarchy/plugins` as upstream documents. `omarchy` is `port/omarchy` (linked from `~/.local/bin/omarchy`) and only accepts `plugin` subcommands; the other upstream subcommands assume Arch or systemd. gum is not packaged on Gentoo, so `port/bin/gum` answers the prompts these scripts use (a real gum on PATH takes over). Plugins are unsandboxed code in the shell, and many assume Arch: check what one runs before adding it. Without inotify-tools, a plugin changed by hand needs `omarchy-ipc call shell rescanPlugins`.

## Where things live

- `port/session.json`: your shell's configuration (the standalone profile you log in with): bar layout, dock pins, idle timeouts, `disabledPlugins`. Not in Git: `port/launch` creates it on first launch from `port/session.default.json` (upstream's `config/omarchy/shell.json` with agents, dropbox, fingerprint, local-models, system-update and tailscale disabled and the screensaver at 0). Upstream's default dock pins name Omarchy apps that Gentoo does not have, so a fresh dock shows only the app-grid button until you pin apps. `port/theme` is also not in Git; `port/launch` starts it at Tokyo Night. The shell rewrites it when you pin apps or enable plugins; edit it by hand only while you can restart the shell. `port/shell.json` is the side-by-side preview profile.
- `port/menu.jsonc`: the menu (Super+Alt+Space).
- `port/theme` and `port/background`: links to the selected theme and wallpaper (`port/theme-set`, `port/wallpaper-set`).
- Wallpaper switcher (upstream's image-picker, Super+Ctrl+Space / Super+Ctrl+W, Appearance → Wallpaper): a thumbnail strip of Omarchy's stills for every theme (`~/.cache/omarchy/backgrounds/<theme>/`, JPEG copies that `port/backgrounds-convert` makes from the `backgrounds/` submodule, upstream's omarchy-themes-backgrounds; Noir and Pistachio Noir have none), `~/.config/omarchy/backgrounds/<theme>/` (upstream's place) and `~/Pictures/Wallpapers` (`$XDG_PICTURES_DIR/Wallpapers` if set). Enter applies through `port/wallpaper-set`, so only PNG and JPEG are accepted (others are listed but refused with a notification). Appearance → Wallpaper File keeps the file chooser. The strip lists every theme's Omarchy stills; picking one runs `port/theme-set <its theme>` first (port/bin/omarchy-theme-bg-set), picking a custom wallpaper leaves the theme alone. Switching theme (`port/theme-set`, used by Appearance → Theme) also sets the new theme's first Omarchy still when the current wallpaper is an Omarchy still or unset; a custom wallpaper (anywhere else) stays, and themes without stills keep the current one. Upstream remembers the last still per theme; the port always takes the first. Without `vipsthumbnail` (media-libs/vips) the strip draws the full images.
- `port/state/`: private notification, clipboard and stay-awake state (not in Git).
- `~/.config/omarchy/plugins/`: third-party plugins (`omarchy plugin add|remove|update`).
- `port/bin/`: the only Omarchy helpers the shell can run; `bin/` is the untouched upstream copy and is not on PATH.
- `~/.config/hypr/lua/autostart.lua`, `vars.lua`, `binds/apps.lua`: start the shell and bind its keys (backups `*.bak-omarchy-*`).
- `port/hypr/monitor-settings.lua`: re-applies monitor panel settings; loaded from `~/.config/hypr/hyprland.lua`.

Built-in plugins that are off are opt-in: `omarchy plugin enable omarchy.<name>` (and `disable`). `port/omarchy` refuses the ones not ported and says why. Ready: active-window, keyboard-layout, spacer, remote-session, weather, speedtest, disk-speedtest, wifiqr, elsewhen, mv7plus, battery, power, dev-gallery, monitor. camera is ported too (OpenRC user services through `port/bin/systemctl`). agents is ported (see below). Refused: dropbox, fingerprint, local-models, system-update, tailscale; docs/PORTING-PLUGINS.md is the guide for porting them.

Extra requirements of the opt-in plugins:
- weather and elsewhen fetch from wttr.in, open-meteo.com and geo.omarchy.org (IP-based location). The weather location is stored where upstream keeps it, `~/.local/state/omarchy/settings/weather.json`.
- speedtest needs omacom's client: `git clone https://github.com/omacom/omarchy-speedtest && cd omarchy-speedtest && go build -trimpath -o speedtest . && install -Dm755 speedtest ~/.local/lib/omarchy/speedtest` (`port/launch` points the panel there unless `/usr/lib/omarchy/speedtest` exists). It tests against speed.omarchy.org.
- disk-speedtest writes about 1 GB of scratch data under `~/.cache/omarchy` and deletes it.
- wifiqr needs `media-gfx/qrencode` and an active Wi-Fi connection.
- elsewhen uses `port/bin/timedatectl`, a read-only stand-in (OpenRC has no timedated); its "set home time zone" fails safely.
- mv7plus needs a Shure MV7+ and upstream's udev rule: `sudo cp default/udev/shure-mv7plus.rules /etc/udev/rules.d/62-shure-mv7plus.rules && sudo udevadm control --reload`.
- monitor (bar panel): resolution, refresh, scale and rotation apply live through `hyprctl eval` and are saved to `~/.local/state/omarchy/monitors/settings`. To keep them across Hyprland restarts, load `port/hypr/monitor-settings.lua` (upstream's `default/hypr/monitor-settings.lua` without Omarchy's `o` namespace) right after your own monitor rules, e.g. `pcall(dofile, "<repo>/port/hypr/monitor-settings.lua")`; without it they last until Hyprland restarts. Monitors are matched by description (make, model, serial), so two identical monitors share one saved setting, and a new scale reaches GDK_SCALE at the next config load. Text size edits `~/.config/omarchy/shell.toml`, GTK's text-scaling-factor (gsettings) and the Kitty/foot/Alacritty/Ghostty font size.
- Trigger → Speed Test opens the network and disk speed test panels (both plugins must be enabled). dev-gallery opens with `port/omarchy-ipc call shell summon omarchy.dev-gallery '{}'`.
- Trigger → Hardware (laptop display, mirror, touchpad, touchpad haptics, touchscreen) shows only entries whose hardware is present. Touchpad/touchscreen toggles apply live (not across Hyprland restarts). Laptop display and mirror write flags under `~/.local/state/omarchy/toggles/hypr/` that only Omarchy's Hyprland config loads. Hybrid GPU switching is not ported (pacman/systemctl).
- Theme picker: Menu → Appearance → Theme opens upstream's image-picker theme mode (a grid of theme previews from `port/bin/omarchy-theme-switcher`); themes without a preview (Noir, Pistachio Noir) get a background/accent swatch drawn with ffmpeg; Anduril Bluechip is shown only on its hardware, as upstream. Picking one runs `port/theme-set` (through `port/bin/omarchy-theme-set`).
- Theme sync (upstream's app retint): `port/theme-set` ends with `port/theme-sync`, which copies the selected theme to `~/.local/state/omarchy/current/next-theme`, renders `default/themed/*.tpl` there with upstream's `omarchy-theme-set-templates` (and `omarchy-theme-set-glass`), swaps it in as `current/theme` (replacing the port's earlier link to `port/theme`), writes `current/theme.name`, then runs `omarchy-restart-terminal` (kitty SIGUSR1, ghostty SIGUSR2, alacritty touch), `omarchy-restart-btop` (SIGUSR2) and `omarchy-theme-set-claude` (writes `~/.claude/themes/omarchy.json` only if `~/.claude` exists; never activates it). `port/launch` runs it once if `current/theme` was never generated. Not ported: upstream's transitions, icons, VS Code setter (installs extensions), browser policy (sudo), GTK/Qt, splash, keyboard backlight, Obsidian, herdr, T3 Code. Apps follow only when their config includes the generated file; the port never edits app configs. Off switch: `port/state/theme-sync-off` (current/theme goes back to a link to `port/theme`). Paths are fixed under `~/.local/state`, as upstream (XDG_STATE_HOME is ignored).
- Agents panel (upstream's omarchy.agents, bar icon): usage, limits and reset times per AI coding subscription. `omarchy-agent-usage-update` runs one collector per provider; providers switched off in the widget's settings (`providers.<id>.enabled: false` in the bar entry) are passed as `--except` and never run. Claude Code: local transcripts in `~/.claude/projects`, limits from Anthropic's OAuth usage endpoint with the token Claude Code saved in `~/.claude/.credentials.json` (no API key). Codex: local sessions in `~/.codex`, limits from `codex app-server` (read-only), which uses Codex's own ChatGPT sign-in. Gentoo port: `port/bin/omarchy-launch-browser` uses `setsid -f` instead of `systemd-run uwsm-app`; `omarchy-pkg-present` always answers no; installs (missing agent CLIs, account add) refuse through `omarchy-pkg-add-curated`; `omarchy-models` is a stub (local models not ported), so local-model lines never appear; Chromium for Claude, OpenClaw and Hermes installers are not ported. Records: `~/.local/state/omarchy/agents/usage/`.
- Appearance → Menu Bar (hide/show, position, background, clock formats, battery %), Dock (visibility, background, position) and Windows (gaps, corners, one-window ratio) are upstream's entries. `omarchy-bar` / `omarchy-dock` edit `$OMARCHY_PORT_CONFIG` (port/session.json) through `port/bin/omarchy-shell-config`. Glassy bar/dock blur, corners, gaps and the ratio are Hyprland toggles in `~/.local/state/omarchy/toggles/hypr/`; they apply only when your Hyprland config loads `port/hypr/toggles.lua` (upstream's toggles.lua without Omarchy's `o`; glassy blur is applied even under software rendering). Windows → Window Opacity (upstream's `omarchy-hyprland-window-transparency`): Glassy makes every window 0.75 with blur, Transparent leaves your config's opacity, Opaque makes every window fully opaque. Gentoo port: upstream's Opaque only covers windows Omarchy's own rules tag `transparent-window`; with other configs it covers every window with `override`, so it also beats your config's `inactive_opacity`. Glassy (upstream) also adds a blur block to the generated terminal theme files and an `@import` block to `~/.config/gtk-4.0/gtk.css`, both removed again when you leave Glassy. Animations On/Off (upstream's `omarchy-toggle-animations`, the `no-animations` toggle: no animations, blur or shadows) also go through `port/hypr/toggles.lua`. Workspace Layout (Tiling, Floating, Scrolling) is upstream's default layout for workspaces: busy workspaces keep theirs. It applies only when your Hyprland config loads `port/hypr/workspace-layouts.lua` (upstream's `default/hypr/workspace-layouts.lua`, which defines Omarchy's `o` helpers as a global). Appearance → Font lists monospace fonts (fontconfig) and runs `port/bin/omarchy-font-set`: upstream's script (sets `font_family` in kitty.conf, alacritty/ghostty/foot if present, writes `~/.config/fontconfig/fonts.conf`), except an existing fonts.conf not written by Omarchy is backed up first, and it restarts the shell with `port/bin/omarchy-restart-shell` (exact-PID kill, `port/launch --standalone` through Hyprland). Appearance → Icons is upstream's icon-set picker (`icons/`: Papercraft, Arcade, Original): the set is drawn in the theme's colours into `~/.local/state/omarchy/current/icons` and linked over app icons in `~/.local/share/icons/hicolor/scalable/apps`; Original removes them again. Gentoo port: upstream draws Papercraft by default, the port only after a set is picked; `port/theme-sync` redraws it on each theme switch.
- Camera (Snapdragon / Intel IPU7 laptops Omarchy ships a tuning for): `omarchy-camera`, `-tuning`, `-relay`, `-relay-daemon` linked unchanged; `port/bin/omarchy-camera-guard` checks libcamera's version in Portage's database and follows `$XDG_RUNTIME_DIR/omarchy-camera-relay.log` instead of the journal. `port/bin/systemctl` maps the relay and guard units to OpenRC user services (`port/openrc/`, installed to `~/.config/rc/init.d` and added to the user `default` runlevel by `omarchy-camera-tuning on`; needs `pam_openrc`), and restarts WirePlumber through its user service or `gentoo-pipewire-launcher restart` (which restarts PipeWire too). Needs libcamera[gstreamer], gst-plugins-v4l2, gstreamer[introspection], libv4l[utils] and the v4l2loopback module. Untested on hardware.
- battery and power need a battery (UPower); power profiles need `sys-power/power-profiles-daemon`. Without a battery the power widget hides itself. Run Arch/systemd/sudo code and are not ported: dropbox, fingerprint, local-models, system-update, tailscale (docs/PORTING-PLUGINS.md). image-picker is ported (wallpaper switcher and theme grid).

Menu → Learn → Keybindings lists Hyprland bindings that carry a description (the user's config has one on every bind) (`hl.bind(keys, dispatcher, { description = "Terminal" })`), as upstream does; bindings without one are left out, and upstream's two web-app shortcuts (Shift+Alt+D/L) always appear. Picking one runs it. `port/bin/lua` points the script at Lua 5.4 (Gentoo's `lua` is 5.1).

Menu → Trigger → Share sends the clipboard, files or a folder with LocalSend and opens it to receive; it appears only when a `localsend` command is on PATH (for a Flatpak or AppImage, link a `localsend` wrapper). `port/bin/omarchy-menu-share` starts it with `setsid` instead of systemd-run. Not tested with a real LocalSend.

Not ported from the menu: Install, Remove, Update, and Setup's Security, Keyboard, Region, Network, Dictation, Terminal, Hyprsunset and XCompose entries (pacman, AUR, systemd, root, or Omarchy's own Hyprland files).

Menu → Setup: Plugins (enable, disable, add, clone, remove; Enable goes through the same refusal list as `omarchy plugin enable`), Defaults → Browser and Editor (only installed ones are listed, and the port never installs one; the editor choice also makes text files open in it, through `~/.local/share/applications/omarchy-launch-editor.desktop`), Git (name, email, optional GitHub sign-in, which needs `dev-util/github-cli`), Config → Hyprland (opens `~/.config/hypr/hyprland.lua` in the default editor). Terminal programs open in Kitty.

Reminders (Menu → Trigger → Reminder, or the reminder indicator): need `sys-process/at` with `atd` running (`sudo rc-update add atd default && sudo rc-service atd start`). Reminders are at jobs in queue "r"; they fire at the start of the due minute and survive logout (upstream's systemd timers do not).

Screen recording with webcam (Capture → Screenrecord → With desktop + microphone audio + webcam) appears when a webcam is present and needs `media-libs/libv4l[utils]`. Load `port/hypr/webcam-overlay.lua` from your Hyprland config (`pcall(dofile, "<repo>/port/hypr/webcam-overlay.lua")`) so the camera overlay floats, pins and sits in the corner.

Capture: Menu → Trigger → Capture (Super+Ctrl+C) offers screen recording (none, desktop, desktop + microphone audio), Text (OCR) and Color; QR appears once `zbarimg` (media-gfx/zbar) is installed. Alt+Print starts a recording or stops the running one; Super+Shift+Ctrl+Alt+C records without audio; Super+Print picks a colour; Super+Ctrl+Print extracts text. Recordings go to ~/Videos. Screenshots use omasnap (built from github.com/omacom/omasnap v1.27.0, installed in `~/.local/bin`): Print, Super+Ctrl+Alt+C or Capture → Screenshot open the overlay (drag a region, click a window, click empty space for the monitor; the key again closes it). Shots save to ~/Pictures/Screenshots, are copied, and notify with Open (xdg-open) and Edit (omasnap's editor). omasnap keeps recent captures in `~/.local/state/Omarchy/omasnap/recent` and takes its colours from `~/.local/state/omarchy/current/theme` (generated by `port/theme-sync`). To update: `git -C ~/git/omasnap pull && ~/git/omasnap/bin/build && cmake --install ~/git/omasnap/build --prefix ~/.local`. Key bindings call helpers through `port/run`, which gives them the port's environment.

System → About opens fastfetch in Kitty (Omarchy's animated About needs its own /etc/fastfetch config and logo). The microphone widget is on the bar and the emoji picker is in Menu → Trigger → Emoji; the chosen emoji stays on the clipboard and is pasted with `omarchy-paste-shortcut` (Ctrl+Shift+V in terminals, Ctrl+V elsewhere).

Menu → Trigger → Toggle switches Stay Awake (pauses idle locking), Silence Notifications and Night light (moved here from the top level, as upstream has it). Upstream's Screensaver and Crash Capture toggles are left out. The indicators widget sits before the clock and shows a recording (click to stop), do not disturb, stay awake and night light while they are on.

wl-clipboard 2.2.1 has no `--sensitive`; `port/bin/wl-copy` drops it and marks the copy so clipboard history skips it (notification codes, QR results, emojis). A newer wl-copy is used as is.

