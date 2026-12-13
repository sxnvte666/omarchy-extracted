# Gentoo port status

Source: Omarchy checkout 8351a1450 (2026-12-06). The `shell`, `bin`, `config`, `default` and `themes` directories were copied from that checkout. See LICENSE for Omarchy's license.

The port provides a side-by-side preview and a separate standalone profile: see `docs/README.LLM.md`. The launcher starts without systemd or UWSM, exposes only selected helpers, and keeps profile configuration, plugins and notification state under `port/`. The standalone profile adds the dock, application grid, notifications, clipboard history and wallpaper. The app library uses gtk-launch or kitty instead of UWSM, and dock pins save to the selected configuration. Application-grid package removal is disabled.

On the Gentoo OpenRC machine (Hyprland 0.57.2, GURU Quickshell 0.3.2 and Qt 6.11.3), the preview passed IPC ping and desktopReady checks and rendered the audio and Ethernet panels with live data. A standalone-profile test on a private D-Bus session passed readiness, opened the application grid and delivered a notification. Separate tests launched both ordinary and terminal desktop entries, and dock pins were removed and added in the staged config. The dock, app-search and notification test files passed; the dock suite's live compositor test was skipped in the sandbox.

This is not yet a full Gentoo desktop. Lock, polkit, power, idle, Bluetooth and DNS are enabled in the standalone profile (see below); other plugins remain disabled. Wi-Fi actions, actual audio changes, authentication and tray interactions have not been verified. Gentoo Quickshell does not recognize OmarchyLoadPatch, so Qt/Quickshell upgrades need retesting. The copied Arch-oriented commands are unmodified except where the port explicitly adapts them; do not run the installer, update, setup, package-management or privileged commands on Gentoo. Keep the existing desktop available.

Clipboard capture and paste were tested end to end in nested Hyprland with a temporary selection, in Kitty and a GTK text field. The adapted clipboard regression suite passed. The local paste helper uses Hyprland rather than requiring wtype; other terminal applications still need testing. Clipboard history remains inside the extraction and the standalone profile captures clipboard content.

The standalone background uses the image linked by `port/background`, initialized to the wallpaper selected in the existing desktop. The Appearance menu and `port/wallpaper-set` select PNG or JPEG images. Nested tests verified a live change, the file chooser, and safe cancellation; a focused test checks image validation and protection of an existing regular file.

Lock, polkit and power (standalone profile), checked on a nested compositor:
- Lock: Menu → System → Lock (`omarchy-system-lock`) locked securely through `/etc/pam.d/vlock`. Earlier, a temporary PAM service showed acceptance unlocks and rejection stays locked. The user unlocked it with their real password (`port/tests/lock-check.sh`).
- Lock crash: a shell killed while locked left Hyprland locked; a restarted shell re-acquired the lock once `misc.allow_session_lock_restore` was set (`port/tests/lock-crash-test.sh`, passed with Pistachio stopped). Without that setting the restarted shell died with a Wayland protocol error and only a TTY could unlock. The user's Hyprland config lacks the setting.
- Polkit: with Pistachio's agent stopped, the Omarchy agent registered and showed the `pkexec /usr/bin/true` prompt in the nested window. Ending the request by terminating pkexec left no helper and no faillock entry. The user then checked by hand that Cancel added no faillock entry and that the correct password authorised the request.
- Power: `port/bin/omarchy-system` (upstream, with elogind and Hyprland replacing systemd and uwsm). `port/tests/power-test.sh` passed: reboot, shutdown and firmware closed the nested windows and then called a stub `loginctl` with the right arguments, suspend was routed correctly, and logout exited the nested compositor. No real suspend, reboot or shutdown was run. elogind reports CanReboot/CanPowerOff/CanSuspend as "yes" for this session. Upstream's window-close-all prints a harmless Lua error when it switches back to workspace 1.

The standalone profile enables the media widget and OSD. A nested session read an active MPRIS player and displayed a test volume OSD; playback and volume controls were not exercised. The media model test passed.

`port/try-nested` starts the standalone profile in a nested Hyprland window on a private session bus. Readiness, app-grid and clipboard IPC commands, registered shortcut definitions, and clean nested exit were checked. Simulated activation of the shortcut bindings did not succeed and needs a physical-keyboard check. Audio and network changes in the nested session still affect the host.

A limited Gentoo menu provides Applications, Terminal and Clipboard. It was checked in a nested session, including its Applications and Clipboard actions. The menu, guard and plugin tests passed; the menu does not offer untested power controls.

Night light uses a shell-owned hyprsunset process without UWSM. Enable, disable and child cleanup were verified on a nested compositor; the focused night-light test passed.

Shell palette selection is available through the menu or `port/theme-set`. The selection persists in `port/theme`. Validation covered invalid paths, existing-file protection, a live nested change and selection through the menu. Wallpaper and application configurations are not changed by theme selection.

Noir and Pistachio Noir, ported from the user's Pistachio Shell (`src/Theme.qml`; the kitty palettes match it), are selectable under Appearance → Theme and with `port/theme-set`. In a nested session both applied live, the bar, menu and a notification stayed legible, and a selection persisted across a restart. Only colours.toml is provided; menu borders follow the Omarchy defaults (foreground) rather than Pistachio's outline tone. Matching wallpapers are not switched automatically.

`port/omarchy-ipc` wraps `bin/omarchy-shell` with apps, menu, clipboard and ping shortcuts plus `call <target> <method> [args...]`. Against the nested shell it opened the menu, passed a JSON argument containing spaces, and reported unknown targets/methods, a missing display and a host display without this shell as errors. Linked as `omarchy-shell` it execs upstream's `bin/omarchy-shell` unchanged (audited 2026-12-12: socat, qs, md5sum; the systemd1/`/etc/omarchy.conf` branch needs `OMARCHY_PATH` = `/usr/share/omarchy`, never true here). `port/tests/omarchy-shell-test.sh` (stub shell socket, stub qs, scratch `XDG_RUNTIME_DIR`): socket name as `shell.qml` builds it, forwarded requests, `toggle` default `{}`, `-q` silent with no shell, "not running" without. Live: `omarchy-shell shell ping` from a plain terminal answered `ok`.

The bar menu button uses the Gentoo Nerd Font glyph; it rendered in the nested session.

Idle, Bluetooth and DNS (standalone profile):
- Idle: upstream plugin, stay-awake state moved to `port/state/omarchy/indicators`, lock after 300 s, screensaver off (not installed). `port/tests/idle-test.sh` passed on a nested compositor: a 5 s idle timeout locked securely; the sleep monitor (`elogind-inhibit` in place of `systemd-inhibit`, supervised by `port/launch` instead of a systemd unit) held one delay inhibitor, locked securely on a PrepareForSleep line, and exited with the shell, releasing the inhibitor. No real suspend was run.
- Login shells: the idle lock first failed with exit 127 because Gentoo's /etc/profile resets PATH under `bash -l`; the same affected menu actions. Util.execDetached/execArgv, menu guards/providers and idle now use `bash -c`.
- Bluetooth: `port/bin/omarchy-bluetooth` with OpenRC service handling. On the real adapter (no paired devices): status read, off/on/toggle via rfkill worked and power was left on. The panel showed the adapter and a discovered device in a nested session. Not tested: pair, connect, disconnect, forget, `start`/`stop` (sudo rc-service). Upstream's power state persisted across boot through systemd-rfkill; OpenRC does not restore it.
- DNS: this machine uses NetworkManager writing /etc/resolv.conf (no systemd-resolved, no conf.d, connection DNS automatic). `port/bin/omarchy-dns` keeps upstream's NetworkManager path and drops resolved.conf and systemctl; escalation targets the port copy (sudo with a terminal, otherwise pkexec). Read-only detection returns DHCP and the panel showed it. A real provider change was not run (needs the admin password and changes system DNS).
- Hyprland: `misc.allow_session_lock_restore = true` added to the user's look.lua (backup look.lua.bak-omarchy-20261206230508), reloaded with no config errors.

Workspace switcher: clicks and scrolling dispatched `o.workspaces.focus(...)`, a function from Omarchy's own Hyprland config, which neither the user's nor the nested config loads, so every switch failed ("attempt to index a nil value (global 'o')"). The widget now dispatches `hl.dsp.focus({ workspace = "<id>" })`, upstream's own fallback; a nested dispatch moved to workspace 3 and the bar followed. A real mouse click was not simulated. `port/bin/omarchy-hyprland-window-close-all` got the same fix. Omarchy's per-monitor workspace blocks are therefore not available.

Live switch: the user's Hyprland config was changed (backups `*.bak-omarchy-20261206232007`) and the Omarchy shell replaced Pistachio in the running session, started through Hyprland's exec. It owns org.freedesktop.Notifications, registered the polkit agent, holds the lock-before-suspend inhibitor, and the bar rendered on the monitor. Idle correctly paused for a browser video wake lock. The new keybindings are registered (`hyprctl binds`); pressing them was left to the user. Login from a fresh boot was not tested.

Plugin CLI: the registry reads `~/.config/omarchy/plugins` again (upstream; `port/plugins` was empty and is removed). `port/omarchy` exposed only `omarchy plugin ...` until 2026-12-12 (now upstream's whole dispatcher over `port/bin`, below), with the upstream omarchy-plugin-* scripts unchanged; `port/bin/gum` stands in for the prompts. In a nested session, `omarchy plugin add file://<local test repo> --enable` (interactive) cloned, validated, enabled and rendered a test widget, and `omarchy plugin remove` deleted and unloaded it. The example third-party plugin from the Omarchy site was not installed.

Capture, About, emojis, microphone, plugin opt-in (live session):
- Screen recording (`port/bin/omarchy-capture-screenrecording`, upstream with xdg-open instead of omaview/omacut in its notification): a 3 s full-screen recording produced a 1920x1080 H.264 file, and one with desktop audio had video and audio streams and left no PipeWire modules loaded. Test files deleted. Region selection (slurp), microphone audio, Text (OCR) and Color were not exercised.
- Capture keys added to binds/apps.lua (backup apps.lua.bak-omarchy-20261206233234): Super+Ctrl+C, Alt+Print, Super+Shift+Ctrl+Alt+C, Super+Print, Super+Ctrl+Print; registered with no config errors, not pressed.
- Capture and System → About menus rendered on the live screen. About is fastfetch in Kitty.
- Microphone widget renders on the bar; emojis enabled; the emoji insert uses Hyprland's Shift+Insert (not tested).
- `omarchy plugin enable/disable omarchy.spacer` worked on the live shell; enabling an unported plugin is refused with a reason.
- Not ported at the time: screenshots (since done, see below), Toggle, Hardware, indicators and monitor panel (pending the user's decisions).

Emoji fix, Toggle and indicators (live session unless noted):
- Emojis were never copied: wl-clipboard 2.2.1 rejects `--sensitive`, so wl-copy exited with an error (also affecting the notification copy-code button and QR capture). `port/bin/wl-copy` drops the flag and leaves a 2 s marker that clipboard history (capture.sh) treats as sensitive; checked directly (normal copy recorded, marked copy skipped, marker expires). The emoji insert now keeps the emoji on the clipboard and pastes through omarchy-paste-shortcut: in nested Hyprland a Kitty window received the emoji, the clipboard held it, and history did not change.
- Toggle: Stay Awake (`port/bin/omarchy-toggle-idle`, state in port/state), Silence Notifications (upstream), Night light (the shell's nightlight IPC). Each was switched on and off on the live shell and its state read back; the menu shows the right labels. Screensaver and Crash Capture omitted.
- Indicators enabled (centerBegin, as upstream). States toggled underneath it; whether each icon lights up was not judged from screenshots because the pointer was hovering the widget.
- Monitor panel: later enabled at the user's request (see "Enabled on request" below).

Screenshots with omasnap (2026-12-07, nested Hyprland unless noted):
- omasnap v1.27.0 cloned to `~/git/omasnap` (build scripts read first: CMake only), built with `bin/build` against layer-shell-qt 6.7.6 (CMake config; it ships no .pc file) and libdeflate, and installed with `cmake --install build --prefix ~/.local`. Its own test suite (`build/omasnap_tests`, offscreen) passed.
- `port/bin/omarchy-capture-screenshot` links the unchanged upstream script; the menu gained upstream's `trigger.capture.screenshot`; `binds/apps.lua` got upstream's Print and Super+Ctrl+Alt+C through `port/run` (backup `apps.lua.bak-omarchy-20261207*`, reload without config errors, both binds registered on the live Hyprland; not pressed).
- Runtime calls resolve: omarchy-notification-send and omarchy-i18n (port/bin), wl-copy/wl-paste (port/bin/wl-copy wrapper; omasnap does not pass --sensitive), xdg-open (Loupe for PNG), tesseract (eng), hyprctl; `~/.local/bin` is on Hyprland's PATH.
- Checked: `fullscreen save` wrote a correct PNG of the nested output and showed the "Screenshot saved" toast with size, Open and Edit; `fullscreen copy` put image/png on the nested clipboard and notified; the interactive overlay opened as an `omasnap` layer with crosshair and a second run dismissed it; `omasnap --file` opened the annotation editor; Capture → Screenshot rendered with upstream's icon.
- Theme: at the user's choice `~/.local/state/omarchy/current/theme` links to `port/theme`; the editor then used Noir's accent instead of omasnap's default blue. The bar already watches that path (upstream) and only refreshes on change.
- Not tested: region/window selection with a real pointer, the toast's Open and Edit buttons, annotation tools, OCR from the editor, pinning, pressing the keys, the menu entry's activation, any capture on the live screen. Test captures and omasnap's recent-shelf entries were deleted.

Opt-in plugins ported (2026-12-07). All remain disabled in `port/session.json`; nested tests used a copy of it with them enabled (the live file was checked unchanged afterwards).
- Helpers linked unchanged: omarchy-weather-{location,status,icon}, omarchy-network-qr, omarchy-network-speedtest, omarchy-disk-speedtest, omarchy-battery-{low,limit,status}, omarchy-powerprofiles-{set,list}, omarchy-hook, omarchy-audio-mv7plus. `port/omarchy` no longer refuses them; camera stays refused with a specific reason (monitor was unrefused later the same day, below).
- New: `port/bin/timedatectl`, a read-only stand-in for elsewhen (current zone from /etc/localtime, zones from tzdata.zi; anything else exits 1), with `port/tests/timedatectl-test.sh` (passed). `port/launch` sets OMARCHY_SPEEDTEST_BINARY to `~/.local/lib/omarchy/speedtest` unless `/usr/lib/omarchy/speedtest` exists (takes effect at the next shell restart; the nested tests launched fresh).
- Speed test client: github.com/omacom/omarchy-speedtest v0.2.4-2 (8e80f64), stdlib-only Go, built with the system Go 1.27; its `go test` passed.
- Weather location stays at upstream's `~/.local/state/omarchy/settings/weather.json` (a user setting; not created unless the location is set).
- Checked, nested: weather bar icon and panel (current conditions and 3-day forecast); speedtest panel measured download and upload over Ethernet; disk-speedtest panel measured read and write and left no scratch file; wifiqr panel shows "No active Wi-Fi connection"; dev-gallery renders; elsewhen bar globe and panel (home zone from the stand-in, five cities with weather); power and mv7plus widgets stay hidden without a battery / MV7+, as their code intends; battery service loaded with no new log warnings (only quickshell's own "PowerProfiles daemon not found").
- Command line: power-profile list, battery status/limit, MV7+ status and network-qr exit cleanly without the hardware or packages.
- Not tested: anything needing a battery, power-profiles-daemon, an MV7+, qrencode or Wi-Fi; setting a weather location from the panel; elsewhen's people/avatars and setting the home zone (fails safely by design); the weather right-click notification.
- Camera not ported: the relay and tuning target specific Snapdragon / Intel IPU7 laptops and run as systemd user units (with a libcamera guard); no hardware here to test an OpenRC design.

Enabled on request, monitor panel, Speed Test and Hardware menus (2026-12-07):
- Live: `omarchy plugin enable` turned on weather (centerEnd, upstream's place), speedtest, disk-speedtest, dev-gallery and monitor (right, after network). The live shell was restarted the documented way to pick up OMARCHY_SPEEDTEST_BINARY: it owns notifications, registered the polkit agent, holds one sleep inhibitor, logged no new warnings; the weather and monitor icons render on the monitor.
- Monitor panel: helpers linked unchanged (omarchy-monitor-state, omarchy-hyprland-monitor-{scaling,rotate,resolution,layout,persist,identity,internal,internal-mirror,external-active,laptop}, omarchy-hyprland-toggle{,-enabled,-disabled}, omarchy-restart-hyprctl, omarchy-display-text-size); no longer refused. Nested: the panel showed the display, text size and scale; rotation to 90° and back applied live and was saved (XDG_STATE_HOME pointed at a scratch dir). A 1.25 scale on the odd-sized nested output was refused by the helper and left the scale at 1. Persistence across Hyprland restarts needs Omarchy's `default/hypr/monitor-settings.lua`, which depends on its workspace identities and `o` namespace: not loaded. Text size was not exercised (it edits the user's terminal configs and gsettings).
- Menus: upstream's `trigger.tests` (Network / Disk Speed Test) and `trigger.hardware` entries copied verbatim, except hybrid GPU (pacman, systemctl, supergfxd). Nested: Speed Test listed both tests; Hardware is hidden on this desktop because every entry's hardware guard fails. Hardware links: omarchy-hw-{laptop,touchpad,touchscreen,dell-xps-haptic-touchpad,match}, omarchy-device-{touchpad,touchscreen}, omarchy-toggle-input-device. Not tested: any Hardware action (no laptop or touch device here).

Keybindings, Share and monitor persistence (2026-12-07):
- Section 4 plugins (agents, dropbox, fingerprint, image-picker, local-models, reminders, system-update, tailscale) were explained to the user, who chose to port none for now; they stay refused. Menu sections Setup, Install, Remove, Update and Reminder stay out by the same decision.
- Learn → Keybindings: upstream's `omarchy-menu-keybindings` (linked unchanged) ran `lua -E`, which Gentoo's default Lua 5.1 rejects, so its Lua-bind scan was empty. `port/bin/lua` execs `lua5.4`. Nested (test config with described binds, since try-nested's binds now carry descriptions): `--records` listed every described bind with its exec/lua dispatcher, the Learn menu and keybindings view rendered, `--dispatch exec kitty` opened Kitty and `--dispatch lua 'hl.dsp.exit()'` closed the session. As upstream, bindings without a description are not listed; the user's binds have none, so the live list holds only upstream's two hard-coded web-app shortcuts. The missing `/usr/share/omarchy-platform/key-names` and `xkbcli` only cost key-name prettifying (stderr noise). Not tested on the live desktop.
- Trigger → Share: `port/bin/omarchy-menu-share` is upstream's with `setsid -f` replacing `systemd-run --user`; Receive runs `setsid -f localsend`; the entries are upstream's plus a `command -v localsend` guard; `omarchy-file-select` (portal file chooser) is linked. With a stub `localsend`: file mode passed paths with spaces intact in a new session, clipboard mode sent a temp file holding the clipboard. Not tested: real LocalSend (not installed), the file/folder chooser dialog, Receive.
- Monitor persistence: `port/hypr/monitor-settings.lua` is upstream's `default/hypr/monitor-settings.lua` with the paths module inlined, identities taken from monitor descriptions (omarchy-hyprland-monitor-identity's own fallback when monitor-workspaces is not loaded) and no `o.monitor_settings` export. The user's `~/.config/hypr/hyprland.lua` loads it with `pcall(dofile, ...)` after its monitor rules (backup `hyprland.lua.bak-omarchy-20261207132814`). Nested with a scratch XDG_STATE_HOME: a rotation saved by `omarchy-hyprland-monitor-persist` was applied on `hyprctl reload` and again after a full Hyprland restart, with no config errors. Live: `hyprctl reload` gave no config errors, the monitor and all bindings were unchanged (no settings saved yet). Limits: identical monitors share one saved line; GDK_SCALE follows a new scale only at the next config load. A live save-and-restart was not done.

Binding descriptions and wallpaper switcher (2026-12-07):
- Descriptions: at the user's request every `hl.bind` in `~/.config/hypr/lua/binds/{apps,media,windows,workspaces}.lua` got `{ description = ... }` from the comment above it (backups `*.bak-omarchy-20261207133246`). A bare nested Hyprland loading only those binds had no config errors, all 60 binds described, locked/repeat/mouse flags intact. Live reload: no config errors; `omarchy-menu-keybindings --records` listed every bind with its exec/Lua dispatcher.
- Wallpaper switcher: upstream's image-picker overlay in background mode. `port/bin/omarchy-theme-bg-switcher` is upstream's with port/theme, port/background and `~/Pictures/Wallpapers` (or `$XDG_PICTURES_DIR/Wallpapers`) added to upstream's `~/.config/omarchy/backgrounds/<theme>`; `port/bin/omarchy-theme-bg-set` hands the choice to `port/wallpaper-set` and notifies on a refusal (upstream's version drives Omarchy's theme state, boot intro and Hyprland reload); `omarchy-menu-images` linked unchanged. ImagePicker.qml: two `Gentoo port:` path edits (port/bin switcher, port/background). Menu: Appearance → Wallpaper opens the strip (upstream's action), Appearance → Wallpaper File keeps the chooser. Keys Super+Ctrl+Space and Super+Ctrl+W in the user's binds/apps.lua (backup `apps.lua.bak-omarchy-20261207133625`), live reload without config errors. `port/omarchy` no longer refuses image-picker; it was enabled live with `omarchy plugin enable`.
- Nested (copy of session.json with the plugin enabled; the live file was checked unchanged): the strip opened with the current wallpaper selected and the user's 13 wallpapers beside it; `omarchy-theme-bg-set` changed the nested wallpaper; a non-image was refused and left the link alone. The shared `port/background` link was restored afterwards. Not tested: arrow/mouse navigation and Enter in the strip (upstream code; no key injection here), the keys on the live desktop, theme mode (not ported).
- The live log notes once per start that the picker cannot watch `~/.local/state/omarchy/current/theme.name` (upstream's theme-change trigger); the strip refreshes its rows on every open instead.

Decisions, webcam recording, reminders and Setup (2026-12-07):
- The user reported every section 2 check working (multi-monitor and Wi-Fi cannot be tried here). Decisions (ditched / ported / off here) are listed in TODO.md, "Decisions".
- Shell freeze: the live shell stopped redrawing parts of the bar (52 `eglError 0x3006` in its log; the workspace indicator stopped following). Restarted the documented way; notifications, polkit and the sleep inhibitor came back and the indicator followed workspaces 1, 2 and 3. Cause not identified (possibly the day's Hyprland reloads or nested sessions).
- Screen recording with webcam: helpers linked unchanged (omarchy-capture-screenrecording-with-webcam, -webcam-list, -webcam-resize, omarchy-hw-webcam, omarchy-menu-select); upstream's menu entry (guarded by omarchy-hw-webcam, so hidden here: no webcam, no v4l2-ctl). `port/hypr/webcam-overlay.lua` is upstream's apps/webcam-overlay.lua with o.window() written as hl.window_rule(); not loaded in the user's config. Nested, with an ffplay test pattern standing in for the camera: the rules floated and pinned the overlay; omarchy-capture-webcam-resize moved it to each corner position, but the ffplay (SDL) window kept its own size: Hyprland's resize works on other windows (checked with Kitty), so the SDL client ignores it (upstream code, same ffplay). Not tested with a real webcam or v4l-utils.
- Reminders: `port/bin/omarchy-reminder` is upstream's with an at(1) queue ("r") replacing systemd-run timers; `port/tests/reminder-test.sh` (stand-in at/atq/atrm) passed: set, JSON listing with label and due time, firing (message with quotes and `$` kept literal), cleanup, clear. ReminderFlow.qml points at the port copy; upstream's Trigger → Reminder entries added; no longer refused; enabled live. Live, after the user installed sys-process/at and started atd: a 1-minute reminder was queued, fired at the start of the due minute, appeared in the notification history and removed its files. at fires at the start of the due minute, so up to a minute early.
- Setup: upstream's Plugins, Defaults → Browser / Editor, Git and Config → Hyprland entries, with "installed?" guards on browsers and editors (selecting a missing one would start upstream's pacman installer). Helpers linked: omarchy-menu-plugin, -default-browser, -default-editor, -cmd-default-browser, -cmd-missing, -setup-git. Port copies: omarchy-launch-editor (setsid -f instead of uwsm-app), omarchy-launch-tui (kitty instead of omarchy-launch-terminal, whose xdg-terminal-exec is not packaged for Gentoo), omarchy-cmd-editor-mimetypes (the handler desktop entry runs through port/run; `applications/omarchy-launch-editor.desktop` copied from upstream). Stubs: omarchy-install-browser-extensions (Omarchy's bundled Chromium extensions are not part of the port), omarchy-pkg-add-curated (says what to emerge). `port/bin/omarchy-plugin-enable` now goes through port/omarchy's refusal list, which the menu's Enable Plugin would otherwise bypass. `port/bin/gum` gained input --value/--placeholder/--password.
- Checked: nested, the Setup menu and Default Editor (only Neovim, VSCode, Emacs listed), omarchy-launch-editor opening Neovim in Kitty and returning at once, the Enable Plugin list; refusal of omarchy.agents through the wrapper; in a scratch HOME, Default Editor → Neovim wrote the state file, pointed 27 text types at the handler (other entries kept) and wrote the handler with the port/run path; Git setup under a pseudo-terminal wrote name and email and declined GitHub sign-in. gum input checked under a pty (default value, typed value, hidden password). Not tested: Default Browser (none of upstream's browsers is installed; Gentoo's chromium uses other desktop ids), GitHub sign-in, Add/Clone/Remove Plugin from the menu, the menu entries on the live desktop. A test run of `omarchy-default-editor vim` (not installed) opened upstream's install terminal on the live screen; it was closed.
- Defaults → Terminal and Config → Hyprsunset (2026-12-07): port copies `omarchy-default-terminal` (refuses a missing terminal instead of installing), `omarchy-restart-hyprsunset` (setsid, waits, refreshes the shell's night light); new `port/bin/xdg-terminal-exec` stand-in; `omarchy-launch-tui` and the floating terminal now go through it; `shell/services/AppLibrary.qml` back to upstream's `omarchy-launch-tui` for terminal apps (was `kitty -e`). Checked: `port/tests/terminal-test.sh` (stub terminals, scratch HOME: list written, Foot/Ghostty arguments, refusal of a missing one, fallback to Kitty, both launchers); nested: real Kitty windows from `omarchy-launch-tui` (class `org.omarchy.sleep`) and the floating terminal (`org.omarchy.terminal`), `omarchy-default-terminal` reads Kitty with no list; hyprsunset with a scratch config holding a current 3000 K profile: the restart helper started one hyprsunset on the nested display, the shell's night light read it as on at 3000 K, and its toggle switched it off without starting a second one. Not tested: Foot, Alacritty or Ghostty for real (none installed), the menu entries clicked, the live desktop, the menu button's right-click, a schedule changing at its set time. A refusal test sent one "Foot is not installed" notification to the live desktop.
- No installs (user's rule): `port/bin/omarchy-default-browser` and `omarchy-default-editor` are now port copies whose "not installed" branch notifies and exits instead of opening upstream's pacman installer (the menu already hid missing programs; the command line could still reach it). Checked in a scratch HOME with stand-in notifier and terminal: Vim and Firefox (missing) were refused with exit 1 and no terminal; Neovim was set.

Omarchy's theme wallpapers (2026-12-07, user's choice: submodule plus a JPEG cache):
- Upstream moved its stills out of the main repo in b20666c20 to omacom/omarchy-themes-backgrounds (MIT, same author), installed by Arch's omarchy-themes-backgrounds package under /usr/share/omarchy/themes/<theme>/backgrounds. Added here as the git submodule `backgrounds/` at 9296ce8 (staged, not committed): 101 stills for 23 themes, 80 MB, 85 of them WebP.
- This machine's Qt has no WebP image plugin (imageformats: gif, ico, jpeg, svg). Rather than install dev-qt/qtimageformats, `port/backgrounds-convert` writes JPEG copies (ffmpeg, -q:v 2) to `~/.cache/omarchy/backgrounds/<theme>/` and links the JPEG/PNG stills; it renames each file into place when done, skips up-to-date copies and drops copies whose still is gone. `port/bin/omarchy-theme-bg-switcher` lists that folder for the current theme ahead of the user's folders.
- Checked: in a scratch cache, 85 converted and 16 linked (101), no partial files left, a second run converted 0, a planted stale file was removed; an alpha-channel (argb) still converted with correct colours. Real run into ~/.cache: 85 converted, 59 MB. The switcher's rows for Tokyo Night (scratch root with port/theme → tokyo-night) listed its 9 stills before the user's wallpapers. Not tested: picking one in the strip on the live desktop (the live theme is Noir, which has no Omarchy stills); ICC colour profiles are not carried into the JPEG copies.
- Wallpaper follows theme (user's choice): the switcher lists the current theme's Omarchy stills plus the user's folders (briefly all 101 were listed; the user changed it). `port/theme-set` now sets the new theme's first still when the current wallpaper is an Omarchy still (cache or submodule path) or unset; a custom wallpaper stays; themes without stills keep the current one. `port/tests/theme-test.sh` gained these cases with fake JPEGs in a scratch root and cache (passed); `wallpaper-test.sh` still passes. Not tested live: the user's wallpaper is custom, so their theme switches keep it.
- Wallpapers and themes linked (user's choice, replacing the per-theme list): the switcher lists all 101 Omarchy stills plus the user's folders (114 rows here); `port/bin/omarchy-theme-bg-set` runs `port/theme-set <theme>` first when the chosen file is an Omarchy still of another theme, then sets the chosen still; a custom wallpaper never changes the theme. theme-test.sh covers it (a non-first still of another theme switched the theme and kept that still; a custom pick kept the theme); passed. Not tried live in the strip.

Theme grid, Appearance menus, camera (2026-12-07, user's request: "only if it is already inside Omarchy"):
- Theme picker grid: upstream's image-picker theme mode. `port/bin/omarchy-theme-switcher` (upstream's with port/theme as the current theme and an ffmpeg swatch for themes without a preview), `omarchy-theme-set` → port/theme-set, links for omarchy-theme-list/-color/-available and omarchy-hw-match-device-tree; ImagePicker.qml runs the port's switcher. `--print-rows` listed 25 themes (Anduril Bluechip hidden off its hardware, as upstream; Noir and Pistachio Noir as swatches, checked visually). Nested: the grid opened and loaded its rows (it asked to prepare the first entry's intro, which is not ported and logs a missing-command warning); screenshots of the nested window hung (its frames were not presented), so the grid itself was not seen. The live shell was restarted the documented way (notifications, polkit, one sleep inhibitor, no log errors); not opened live.
- Appearance → Menu Bar / Dock / Windows: 54 upstream entries (Transparency left out). `port/bin/omarchy-shell-config` writes `$OMARCHY_PORT_CONFIG`; omarchy-bar, omarchy-dock, omarchy-toggle(-bar/-enabled), window gaps/corners/ratio helpers linked. Scratch config with stub shell IPC and hyprctl: position, background, dock visibility/background/position written, glassy toggles created. Nested shell on a copy of session.json: `omarchy-bar set omarchy.clock format HH:mm` changed the copy; Hide/Show Bar ran without error (not verified visually; it wrote the real `~/.local/state/omarchy/toggles/bar-off`, removed again right after, live bar unaffected). `port/hypr/toggles.lua` in a bare nested Hyprland with bar-glassy, corners-sharp, window-no-gaps and single-window-aspect-ratio toggles: rounding, gaps, border, blur and ratio applied, no config errors, the excluded window-opaque file skipped. Loaded from the user's hyprland.lua (backup `hyprland.lua.bak-omarchy-20261207154219`); live reload had no config errors and changed nothing (no toggles set).
- Camera: see docs/README.LLM.md. `port/tests/camera-systemctl-test.sh` (stub rc-service/rc-update; tuning's exact on/off/status calls, refusal of other units) passed. With real OpenRC in a sandbox (own XDG_CONFIG_HOME and XDG_RUNTIME_DIR, a sleeping stand-in relay) the relay service started, reported started, the stand-in's `show -p MainPID` found the process, output reached the log file, and stop ended it. No camera hardware: libcamera, v4l2loopback, the tuning match and the panel are untested. `port/omarchy` no longer refuses omarchy.camera; it stays disabled in the user's config.

Public defaults (2026-12-07, user's request: "ship the Omarchy defaults, gitignore my config"): `port/session.json` and `port/theme` are gitignored. `port/session.default.json` is upstream's `config/omarchy/shell.json` with the six unported plugins in `disabledPlugins` and `idle.screensaver` 0; `port/launch` copies it to `port/session.json` and links `port/theme` to Tokyo Night when they are missing, and leaves existing ones alone (checked in a scratch copy of the repo with stub quickshell/setpriv). A headless session on the default config rendered upstream's bar layout (clock "dddd HH:mm", elsewhen, weather) with no errors; the dock showed only the app-grid button, because upstream's pins are Omarchy apps not present here. The user's own session.json and theme link were unchanged.
CLAUDE.md is now public and generic (imports AGENTS.md, adds live-desktop and Claude Code tips); the machine-specific notes moved unchanged to the gitignored CLAUDE.local.md.

## Theme sync (2026-12-07)

- `port/theme-sync` (upstream `omarchy-theme-set-templates` plus the kitty/btop reload and the Claude
  Code theme file). `port/tests/theme-sync-test.sh` (scratch HOME, stub pkill): all 23 templates render
  with no `{{` left, kitty's background matches the theme's, the old link is replaced without writing
  to `themes/`, a second run and the off switch work. `theme-test.sh` still passes (sync stubbed).
- Live: generated for Miasma on the maintainer's desktop; kitty's parser loads the new include
  (background `#222222`, opacity kept). Not checked by eye: kitty and btop recolouring on screen,
  Neovim, Claude Code's `custom:omarchy` theme.
- Neovim: Omarchy's `neovim.lua` is a LazyVim spec. On the maintainer's plain lazy.nvim config a small
  adapter (outside the repo) loads its colorscheme plugin and follows theme switches; tested headless with a
  scratch HOME (Miasma/Vantablack via aether, Gruvbox after a restart installs gruvbox.nvim, Noir). aether.nvim
  has its own Omarchy watcher, which conflicts with such an adapter; the adapter keeps it off.

## Appearance → Font, Icons, Window Opacity, Workspace Layout, Animations (2026-12-07)

- Nested Hyprland with a bare config loading `port/hypr/toggles.lua` and scratch `XDG_STATE_HOME`: no
  config errors; `no-animations` turns animations and shadows off; Glassy gives a kitty window opacity
  0.75 with blur on; Opaque gives 1 with override (beats `inactive_opacity`); removing both restores the
  config's own values.
- Same session with upstream's `default/hypr/workspace-layouts.lua`: a scrolling default sets
  `general:layout = scrolling`; `omarchy-hyprland-workspace-layout-default floating` (stubbed
  notifications/shell IPC) keeps the busy workspace's layout in `1.lua` and a new window on an empty
  workspace floats; tiling returns `dwindle`. `port/hypr/workspace-layouts.lua` itself was not loaded
  in a session (its path pattern was checked with lua5.4).
- `port/bin/omarchy-font-set` in a scratch HOME (stub restart/pkill/hook): kitty `font_family` replaced,
  a user fonts.conf backed up then replaced. `port/bin/omarchy-restart-shell` run once on the live
  desktop: new PID, notifications owner, polkit registered, one sleep inhibitor (an orphaned inhibitor
  from an earlier restart was found and stopped; cause not found).
- Icons in a scratch HOME: Papercraft draws 182 icons (no `{{` left) and links them; Original removes all.
- Not checked: the new menu entries opened on screen, the icon picker window, Glassy's
  gtk.css and terminal blocks, Font from the live menu.

## Agents panel (2026-12-07)

- `omarchy-agent-usage-update claude codex` run directly on the maintainer's machine: both records
  written in about 2 s with plan and limit windows (Claude Code Pro, Codex Plus) and no errors.
- Enabled live with only `claude` and `codex` on (bar, before Bluetooth); after a restart the panel's
  own refresh wrote only those two records, the bar shows the agents icon, the shell log has no agents
  errors, and the post-restart checks passed.
- Not checked: the panel opened on screen, signing in or adding accounts from the panel, the terminal
  and desktop-app buttons, "Make something cool", Chromium for Claude. Installs refuse by design.

## Night light temperature setting (2026-12-07)

- `port/try-nested` with a config copy holding `"nightlight": { "temperature": 3500 }`: the night light
  toggle (IPC, `--pid` of the nested shell) applied 3500 K in the nested Hyprland and status reported
  `{"enabled":true,"temperature":3500}`; the live desktop stayed at 6500 K. The fallback (no key or out
  of range → 4000 K) was not run; the live shell picks up the edited QML at its next restart.

## Minimize, dock launchers, T3 Code theme (2026-12-09)

- Nested Hyprland (headless output, scratch repo copy and `HOME`, stubbed notifications): a first launch
  installed the Terminal and Browser launchers and the dock showed both; the Terminal entry opened Kitty,
  the Browser entry passed its URL to a stand-in browser. The Agent launcher is not shipped: with the default
  config `omarchy-agent --pick` fails (agents panel off).
- Same session: `port/run omarchy-hyprland-window-minimize` moved the window to `special:minimized`; turning the
  dock off brought it back, and minimizing then did nothing. `port/run` now sets `OMARCHY_PORT_CONFIG`; before,
  helpers started from key bindings read `port/shell.json`.
- `theme-sync-test.sh` covers the T3 Code file (nord's background) and that `port/theme-sync` releases its lock
  first (the T3 Code helper takes the same lock). New `launch-test.sh`: first launch, existing config, `port/run`.
- Not checked: clicking a minimized window in the dock, minimize on the live desktop, T3 Code using the theme.

## omarchy-shell command and install.sh (2026-12-12)

- `omarchy-shell`: see the IPC line above. `~/.local/bin/omarchy-shell` linked on the maintainer's desktop
  (in their rollback notes); `omarchy-shell shell ping` from a plain terminal answered `ok`.
- `port/hypr/shell.lua`: loaded in a bare nested Hyprland (headless backend) after a config with its own
  Super+Space: no config errors, root found through `debug.getinfo`, all eight binds and
  `allow_session_lock_restore` set; the duplicate Super+Space is registered twice. Not checked there: the
  `hyprland.start` hook (a reload does not fire it), the keys pressed.
- `install.sh`: **only ever dry-run**, with scratch `HOME`/`XDG_*`: from a clone and piped (`bash < install.sh`,
  `cat install.sh | bash`), fresh and existing-install homes; file listings of scratch and repo unchanged.
  `port/tests/install-dryrun-test.sh` covers the same plus a manual install, a foreign `--dir`, a non-Lua config,
  an old Hyprland and a running mako, with stub pgrep, busctl, rc-update and Hyprland. **`--apply` was never run**:
  cloning, `backgrounds-convert`, `theme-set`, the links and the appended line are untested by the installer.
  Not shellcheck-checked (shellcheck not installed); `bash -n` only. The curl URL works only once pushed.

## `omarchy` command center (2026-12-12)

- `port/omarchy` runs upstream's `bin/omarchy` unchanged (linked as `port/bin/omarchy`) over `port/bin` only.
  Upstream header lines copied into 10 ported copies, one added to the port-only `omarchy-paste-shortcut`;
  `omarchy commands --check` passes (185 commands). `port/tests/omarchy-test.sh` (scratch repo, stub
  `port/theme-set` and notifications): `theme set "Tokyo Night"` and `tokyo-night` both reach `tokyo-night`,
  group help, refusal from `port/omarchy` and from the shell's PATH (with the menu notification), enable of a
  ported plugin, unknown command exits 127. Live, read-only: `omarchy theme --help`, `theme list`,
  `plugin --help`, `commands --check`; one refused `plugin enable omarchy.tailscale` from the shell's PATH sent a
  real "Plugin not enabled" notification (unstubbed by mistake). No live theme switch was done.

## Dock separator (2026-12-11)

- Nested Hyprland (headless output, scratch repo copy and `HOME`): three pinned apps alone show no separator;
  with two minimized unpinned apps the line sits between the groups, on a bottom and a left dock. No dock errors
  in the shell log. Not checked: hiding it during a drag, the live desktop.

## Bar double-click on widgets (2026-12-13)

- Bug: the bar sometimes came back opaque after a shutdown or reboot. A double-click on a bar widget (a
  workspace button, for one) fell through to the empty-bar gesture area and ran `omarchy-bar background cycle`,
  which saved glassy → opaque to `port/session.json`. Upstream does the same (identical `Bar.qml`; its bar
  README says only empty space cycles); to be reported to Omarchy. Gentoo port: the widget layer in
  `shell/plugins/bar/Bar.qml` now takes double-clicks (`onDoubleClicked`). As before, the second click of a
  double-click on a widget does not click it again.
- Nested Hyprland (headless output, private D-Bus, copied config without podbay and expose, scratch
  `XDG_STATE_HOME`), clicks sent with a scratch wlr-virtual-pointer client: before the fix a double-click on
  workspace 4 or on empty center space saved `opaque` (screenshot: bar filled); after it, a single click still
  switches workspace, a double-click on workspace 4 or the rightmost bar widget keeps `glassy`, a double-click on
  empty center space still cycles to `opaque`. Not checked: a bar drag after the fix, the clock and tray widgets,
  a real shutdown, the live desktop.
