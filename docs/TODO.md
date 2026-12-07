# What's left in the port

Work through this top to bottom. Follow AGENTS.md (port, don't rewrite; explain
unclear features first; ask before installing packages; test in `port/try-nested`
where possible; record results in docs/PORT-STATUS.md). Items marked **[user]** need the
user present or a decision from them: ask, don't do them alone. Tick items off here
when they are done and verified.

## 1. Screenshots with omasnap (done 2026-12-07)

- [x] **[user]** The user installs `kde-plasma/layer-shell-qt` and `app-arch/libdeflate`.
      (libdeflate has a .pc file; layer-shell-qt 6.7.6 ships only a CMake config, which omasnap uses.)
- [x] Build and install omasnap (docs/README.LLM.md, "Capture").
      Verified in nested Hyprland; the interactive parts left for the user are in section 2.
- [x] **[user]** Decide whether omasnap should follow the shell theme: yes,
      `~/.local/state/omarchy/current/theme` links to `port/theme`.

## 2. Checks the user has to do (ask them; record the outcome)

The user reported on 2026-12-07 that everything below works (multi-monitor and Wi-Fi
cannot be tried on this machine).

- [x] **[user]** Log out and back in (or reboot): the shell starts from autostart, with
      bar, notifications, polkit agent and the lock-before-suspend inhibitor.
- [x] **[user]** Press the keys: Super+Space (apps), Super+Alt+Space (menu),
      Super+Shift+L (lock), Super+Shift+P (System menu), Super+Ctrl+V (clipboard),
      Super+Ctrl+C (capture menu), Alt+Print (record / stop), Super+Print (colour),
      Super+Ctrl+Print (OCR), Super+Shift+Ctrl+Alt+C (record, no audio), Print and
      Super+Ctrl+Alt+C (screenshot).
- [x] **[user]** Real suspend and resume: the screen must be locked on wake.
- [x] **[user]** Real DNS change: `port/bin/omarchy-dns Cloudflare`, check
      `/etc/resolv.conf`, then `port/bin/omarchy-dns DHCP` (needs their sudo password).
- [x] **[user]** Bluetooth with a real device: pair, connect, disconnect, forget.
- [x] **[user]** Screenshot: Print and Super+Ctrl+Alt+C on the live desktop; drag a region,
      click a window, click empty space; the toast's Open and Edit; annotate and save in the
      editor; OCR (copy text) from the editor.
- [x] **[user]** Capture: record a selected region, record with microphone audio,
      Text (OCR), Color; the saved-recording notification's Open button.
- [x] **[user]** Menu → Learn → Keybindings on the live desktop (all 62 binds now carry a
      description; picking one runs it).
- [x] **[user]** Wallpaper switcher: Super+Ctrl+Space / Super+Ctrl+W or Appearance → Wallpaper;
      arrows/mouse to move, Enter to apply, Escape to cancel.
- [x] **[user]** Monitor panel: change the rotation or scale, restart Hyprland (log out and
      in), and check it came back; then set it back.
- [ ] **[user]** (n/a here) Multi-monitor and Wi-Fi, if they ever apply (the test machine has neither).

## 3. Plugins that need helpers ported (opt-in, currently refused by `port/omarchy`)

For each: audit the plugin's commands (`omarchy-*` helpers not in `port/bin`), link or
port them with minimal diffs, test in a nested session, then remove the plugin from the
refusal list in `port/omarchy` and update docs/PORT-STATUS.md / docs/README.LLM.md. Don't enable
them in `port/session.json` unless the user asks.

Done 2026-12-07 (the user asked for all of them, for the public repo). Enabled live at the
user's request: weather (bar, after the clock), speedtest, disk-speedtest, dev-gallery, monitor.
Off in the user's config and staying off: wifiqr, elsewhen, camera, battery, power, mv7plus
(the user has no Shure MV7+ and no battery).

- [x] weather
- [x] speedtest (client built from github.com/omacom/omarchy-speedtest), disk-speedtest
- [x] wifiqr: ported; needs `media-gfx/qrencode` (not installed) and a Wi-Fi connection
- [x] elsewhen: ported with `port/bin/timedatectl` (read-only); "set home time zone" fails
      safely (needs root and a sudoers rule; not provided)
- [x] camera: ported 2026-12-07 at the user's request, off in their config. `port/bin/systemctl`
      stand-in maps the relay/guard units to OpenRC user services (`port/openrc/`); no camera here,
      so only the service plumbing is tested (`port/tests/camera-systemctl-test.sh`, real OpenRC sandbox).
- [x] mv7plus: ported; needs a Shure MV7+ and upstream's udev rule
      (`default/udev/shure-mv7plus.rules` → `/etc/udev/rules.d/`, root) to open the device
- [x] battery, power: ported; power profiles need `sys-power/power-profiles-daemon` (not installed)
- [x] dev-gallery

## 4. Plugins that run Arch/systemd/sudo code (refused; ask before any work)

system-update (pacman), agents, dropbox, fingerprint, image-picker (writes Omarchy
theme state), local-models, reminders, tailscale. Each needs a Gentoo design or should
stay out.

- [x] **[user]** Explained 2026-12-07; the user chose to port none for now. All stay refused
      by `port/omarchy`. Smallest candidates if asked later: tailscale (net-vpn/tailscale),
      reminders (needs atd or a detached sleep).
- [x] image-picker, wallpaper mode only (user asked, 2026-12-07): the wallpaper switcher.
      Verified nested; enabled live.
- [x] Omarchy's theme wallpapers (user's request, 2026-12-07): `backgrounds/` submodule
      (omacom/omarchy-themes-backgrounds) plus `port/backgrounds-convert` (JPEG cache; no WebP in this Qt).
- [x] Theme picker grid (user's request, 2026-12-07): Appearance → Theme opens upstream's image-picker
      theme mode; Noir / Pistachio Noir get an ffmpeg colour swatch. Wallpapers follow themes (see Decisions).
- [x] Appearance → Menu Bar, Dock, Windows (minus Transparency) menus (user's request, 2026-12-07);
      Hyprland toggles applied by `port/hypr/toggles.lua`, loaded from the user's hyprland.lua.

## 5. Deferred by the user's choice

- [x] **[user]** Monitor panel: ported and enabled (bar, after network) at the user's request,
      accepting that resolution/scale/rotation are lost when Hyprland restarts and that text
      size edits Kitty/GTK settings. They now persist (section 7).
- [x] Screensaver toggle and System → Screensaver: ditched by the user (2026-12-07).
- [x] Hardware menu: ported for the public repo (upstream entries, minus hybrid GPU, which
      installs with pacman and uses systemctl). Every entry is hardware-guarded, so it is
      hidden on this desktop. Laptop display / mirror write flags only Omarchy's Hyprland
      config loads: they do nothing with another config. Untested (no laptop here).
- [x] Capture with webcam overlay: ported (menu entry hidden without a webcam;
      `port/hypr/webcam-overlay.lua` holds upstream's window rules for other configs).

## 6. Menu sections not ported

Setup, Install/Remove, Update (pacman-based: need Portage designs or stay out),
Learn → Keybindings, Share, Reminder. Speed Test: done (Trigger → Speed Test, upstream entries).

- [x] **[user]** Explained 2026-12-07. The user chose Keybindings and Share; Setup,
      Install/Remove, Update and Reminder stay out.
- [x] Learn → Keybindings: `port/bin/lua` (Lua 5.4 shim) and the upstream script linked.
      Verified nested. Lists only bindings with a description (upstream design).
- [x] Trigger → Share: `port/bin/omarchy-menu-share` (setsid instead of systemd-run), hidden
      without `localsend`. Checked with a stub localsend only; LocalSend is not installed.

## 7. Before the repo goes public [user]

A scrub plan was shown on 2026-12-07 (repo-relative paths, `$XDG_RUNTIME_DIR`, generic
display/hardware wording, gitignore `port/background`, and `*.bak-omarchy-*`; HANDOFF-CLAUDE.md was deleted 2026-12-07); done 2026-12-07 (see below).

- [x] Scrubbed machine-specific details (user's request, 2026-12-07): docs use `<repo>/` and generic
      monitor wording; CLAUDE.md is public and generic; machine-specific notes live in the gitignored CLAUDE.local.md.
- [x] Repo layout for publishing (user's request, 2026-12-07): HANDOFF-CLAUDE.md deleted; TODO.md and
      PORT-STATUS.md moved to `docs/`; the old `port/README.md` is `docs/README.LLM.md`; new public
      `README.md` (features, requirements, installation; its Lua snippet loaded without config errors
      in a bare nested Hyprland) and `AGENTS.md`; root `.gitignore` (port/state, port/background,
      `*.bak-omarchy-*`, `.claude/settings.local.json`). Nothing committed.
- [x] Before the first commit: machine details scrubbed; private notes moved to the gitignored CLAUDE.local.md (2026-12-07).
- [x] Monitor settings persist (user's choice, 2026-12-07): `port/hypr/monitor-settings.lua`,
      loaded with `pcall(dofile, ...)` from the user's `hyprland.lua` after its monitor rules
      (backup `hyprland.lua.bak-omarchy-20261207132814`). Verified nested.

## Decisions (2026-12-07, the user's words: "port, not a rewrite")

Ported and on: everything listed in docs/README.LLM.md and README.md ("What you get").
Ported for the public repo but **off in the user's config**: wifiqr, elsewhen, mv7plus,
battery, power, Hardware menu entries (hardware-guarded); screen recording with webcam
(ported, hidden here: no webcam). Camera plugin: ported for the public repo (2026-12-07), off here; previously deferred
(user chose "only webcam recording" for now; needs a design for its two systemd user units).
Kept as upstream on purpose: right-click on the volume icon mutes speaker **and** microphone
(upstream's toggleAllMuted; not a bug).
Ported and on: Reminder menu and reminders plugin (at/atd, installed by the user); Setup →
Plugins, Defaults (Browser, Editor), Git, Config → Hyprland.
Rule (user, 2026-12-07): the port never installs software. Menus list only installed programs;
helpers that upstream lets install (default browser/editor, pkg-add-curated) refuse instead.
**Ditched for good** (do not port, do not ask again): screensaver (toggle and System entry),
Install, Remove, Update menus, system-update plugin; Setup → Security, Keyboard, Region,
Network (DNS stays in the network panel), Defaults → Dictation.
Left out by the port (no Gentoo equivalent): Setup → Defaults → Terminal (xdg-terminal-exec
is not packaged for Gentoo), Config → Hyprsunset (night light is shell-driven) and XCompose
(systemd restart).
Not ported, user chose "none for now" (may be asked later): agents, dropbox, fingerprint,
local-models, tailscale. Menu entries not ported: Windows → Transparency (needs Omarchy's theme system), Font, Icons, Branding, Workspace Layout, Animations.

## Known limits (no action unless the user asks)

- Omarchy's per-monitor workspace groups are unavailable (they live in Omarchy's
  Hyprland config, which is not loaded).
- Bluetooth "off" does not survive a reboot on OpenRC.
- A copy made within 2 s of a sensitive copy also stays out of clipboard history.
- Recheck the `Unrecognized pragma "OmarchyLoadPatch"` warning after Quickshell upgrades.
