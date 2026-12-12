# AGENTS.md

Guidance for AI coding agents working in this repository.

## What this is

Omarchy's Quickshell desktop shell (bar, dock, app grid, menu, notifications, lock,
clipboard history, wallpaper, plugins), extracted from Omarchy revision `8351a1450`
and ported to **Gentoo with OpenRC and elogind**, without systemd, UWSM or pacman.
Target stack: Hyprland 0.57 with a **Lua** config, Quickshell 0.3.2 (GURU), Qt 6.11,
NetworkManager, PipeWire.

It is somebody's live desktop shell. Treat every change as one that lands on a running
desktop.

## Read first

Start with **`docs/README.LLM.md`**: it is the README written for AI agents, with the detailed
behaviour of every ported feature and how it differs from upstream. The root `README.md` is the
human-readable front page (overview and installation); read it only for those.

| File | What it holds |
|---|---|
| `docs/README.LLM.md` | **The agent README**: detailed usage and behaviour notes for every ported feature |
| `docs/TODO.md` | Remaining work, in order, and the **Decisions** section (what is ported, off, or ditched for good) |
| `docs/PORT-STATUS.md` | What was tested, how (nested or live), and what was not |
| `docs/PORTING-PLUGINS.md` | How to port the plugins that are still refused (dropbox, tailscale, fingerprint, local-models) and third-party plugins, with a prompt users give their AI agent |
| `README.md` | Human-facing overview, requirements and installation steps |

Check `docs/TODO.md` → "Decisions" before proposing work: ditched items are not to be
ported or suggested again.

## Rules

- **Port, don't rewrite.** Reuse upstream files. When one must change, copy it into
  `port/bin/` (scripts) or edit the QML in place with the smallest diff, and mark the
  change with a `Gentoo port:` comment saying why.
- **`bin/`, `default/`, `config/` are untouched upstream copies.** They are not on PATH
  and many assume Arch, pacman, systemd or UWSM. Never run them on the machine; never
  edit them.
- **`port/bin/` is the only PATH the shell gets**: symlinks to audited `bin/` scripts,
  or ported copies. Add a helper there only after reading what it runs.
- **The port never installs software.** Menus list only installed programs; any upstream
  path that would install (pacman, AUR, `omarchy-pkg-add`) must refuse with a message.
- **Explain a feature before building it** and ask before installing packages or changing
  anything system-wide (PAM, services, `/etc`).
- **Hardware the maintainer lacks is still ported** for other users, but stays disabled
  (`disabledPlugins` in the user's `port/session.json`; unported ones also in `port/session.default.json`) or hidden by its menu guard.
- **No extras.** The port is Omarchy on Gentoo, not "Omarchy plus". Its one custom setting is
  `nightlight.temperature` in `port/session.json` (no UI); don't add features or settings upstream
  lacks unless the user asks.
- Report honestly what was tested and where; never claim a live check that was not done.
- Do not commit unless asked. Never `git clean` or reset.

## Layout

| Path | What |
|---|---|
| `shell/` | The Quickshell config (upstream QML, a few `Gentoo port:` edits) |
| `port/bin/` | Commands the shell can run |
| `install.sh` | Installer for README's steps; dry run unless `--apply`. **Agents only dry-run it**, with a scratch `HOME` |
| `port/launch` | Starts the shell; `--standalone` is the real profile. Supervises the lock-before-suspend monitor |
| `port/session.json` | The user's standalone profile config: bar layout, dock pins, idle, `disabledPlugins`. Gitignored; the shell rewrites it |
| `port/session.default.json` | Omarchy's default config (`config/omarchy/shell.json`) with the unported plugins disabled and no screensaver; `port/launch` copies it to `session.json` on first launch. Disable new hardware-only or unported plugins here |
| `port/shell.json` | Side-by-side preview profile |
| `port/menu.jsonc` | The menu; ids follow upstream `default/omarchy/omarchy-menu.jsonc` |
| `port/theme`, `port/background` | Links to the selected theme and wallpaper (`port/theme-set`, `port/wallpaper-set`) |
| `port/theme-sync` | Renders upstream's app theme templates into `~/.local/state/omarchy/current/theme` on every theme switch (off: `port/state/theme-sync-off`). Never edits app configs |
| `port/state/` | Private notification, clipboard and stay-awake state (gitignored). Never read or log clipboard contents |
| `port/omarchy-ipc` | IPC helper: `apps`, `menu`, `clipboard`, `ping`, `call <target> <method> [args]`. Linked as `omarchy-shell`, it is upstream's `omarchy-shell` command unchanged |
| `port/run` | Runs one `port/bin` command with the port's environment (for Hyprland bindings) |
| `port/omarchy` | The `omarchy` command: upstream's dispatcher (`port/bin/omarchy` → `bin/omarchy`) over `port/bin` only, so `omarchy <group> <command>` reaches only audited helpers. Refuses unported plugins and says why. A ported copy in `port/bin` keeps upstream's `# omarchy:` header lines (`omarchy commands --check` must pass) |
| `port/hypr/` | Lua snippets users load from their own Hyprland config (`shell.lua`: start, keys and the others; monitor settings, menu toggles incl. window opacity and animations, workspace layouts, webcam overlay) |
| `icons/` | Upstream icon sets for Appearance → Icons |
| `port/openrc/` | OpenRC user-service scripts for the camera relay and watchdog |
| `port/try-nested` | Nested Hyprland window on a private D-Bus, running the standalone profile |
| `port/tests/` | Focused tests |
| `port/menu-user.jsonc` | Optional personal menu entries merged over `port/menu.jsonc` by id (gitignored) |
| `applications/` | Upstream desktop entries: the editor (installed by the default-editor setting), Terminal and Browser (installed by `port/dock-entries` on first launch) |
| `themes/` | Upstream themes plus `noir` and `pistachio-noir` |
| `backgrounds/` | Git submodule: Omarchy's theme wallpapers (omacom/omarchy-themes-backgrounds). Keep it untouched; `port/backgrounds-convert` writes JPEG copies to `~/.cache/omarchy/backgrounds/` for Qt builds without WebP |

## Testing

- Prefer `port/try-nested`. It has its own clipboard and session bus but uses the host's
  PipeWire, NetworkManager, Bluetooth and elogind: actions there affect the real machine.
  Find its instance with `hyprctl instances -j`; close it with
  `HYPRLAND_INSTANCE_SIGNATURE=<nested> hyprctl dispatch 'hl.dsp.exit()'`.
- Pass `OMARCHY_PORT_CONFIG=<copy of session.json>` to test a plugin without enabling it
  in the real config.
- Tests in `port/tests/`: `theme-test.sh`, `wallpaper-test.sh`, `paste-test.sh`,
  `theme-sync-test.sh`, `reminder-test.sh`, `timedatectl-test.sh`, `camera-systemctl-test.sh`, `terminal-test.sh`, `power-test.sh` (stub loginctl),
  `launch-test.sh`, `omarchy-test.sh`, `omarchy-shell-test.sh`, `install-dryrun-test.sh`, `idle-test.sh`, `lock-crash-test.sh` (needs no other Quickshell running).
  `lock-check.sh` is manual and uses the real PAM stack.
- Never trigger a real reboot, shutdown or suspend, a DNS change, or Bluetooth pairing
  without the user. `pam_faillock` may lock the account after 3 wrong passwords: never
  type or log a password.
- Test helpers that open windows or notifications with stand-ins (a scratch `HOME`,
  stub commands first on PATH) so nothing pops up on the live screen.
- Restart the live shell only by exact PID, never with `pkill -f` on a pattern that also
  appears in your own command line:
  ```bash
  pid=$(pgrep -xf "quickshell -n -p $PWD/shell"); kill $pid
  hyprctl dispatch "hl.dsp.exec_cmd(\"$PWD/port/launch --standalone\")"
  port/omarchy-ipc ping
  ```
  Afterwards check that the shell owns `org.freedesktop.Notifications`, that the log says
  `omarchy polkit agent registered`, and that `elogind-inhibit --list` shows one
  `Lock screen before suspend`.

## Gentoo gotchas already solved (don't re-break)

- **Login shells drop `port/bin`**: Gentoo's `/etc/profile` resets PATH, so the shell runs
  commands with `bash -c`, not upstream's `bash -lc`.
- **Hyprland 0.57 Lua**: dispatch Lua expressions (`hyprctl dispatch 'hl.dsp.focus({ workspace = 3 })'`).
  The old `dispatch workspace 1` syntax fails. Omarchy's own Hyprland config (`o.*`
  functions) is not loaded, so code calling `o.workspaces...` etc. must use plain `hl.dsp`.
- **wl-clipboard 2.2.1** lacks `--sensitive`: `port/bin/wl-copy` drops it and leaves a
  2 s marker that clipboard history treats as sensitive.
- **No wtype, gum or xdg-terminal-exec on Gentoo**: paste goes through
  `port/bin/omarchy-paste-shortcut`, `port/bin/gum` covers the prompts the scripts use,
  terminal programs open in the default terminal (Setup → Defaults → Terminal, else Kitty)
  through the `port/bin/xdg-terminal-exec` stand-in.
- **Lua**: Gentoo's default `lua` is 5.1; `port/bin/lua` runs 5.4.
- **systemctl**: `port/bin/systemctl` is a stand-in that answers only the camera scripts'
  `systemctl --user` calls, as OpenRC user services (`port/openrc/`). Don't extend it into a
  general systemd emulation; port the caller instead.
- **Shell config**: `omarchy-bar` / `omarchy-dock` edit `$OMARCHY_PORT_CONFIG` through
  `port/bin/omarchy-shell-config`. Hyprland toggles from the menu apply only when the user's
  config loads `port/hypr/toggles.lua`.
- **systemd → OpenRC/elogind**: `loginctl` for power, `elogind-inhibit`, `rc-service`,
  `setsid` / `setpriv --pdeathsig` for what upstream starts as user units, `at` for
  reminder timers.
- **State paths** go under `port/state/`, not `~/.local/state/omarchy`.
- Gentoo's Quickshell warns `Unrecognized pragma "OmarchyLoadPatch"`; recheck after upgrades.
