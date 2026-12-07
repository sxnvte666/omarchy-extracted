# Omarchy shell, ported to Gentoo/OpenRC

Guidance for Claude Code. The general rules, layout, testing and Gentoo gotchas are in
AGENTS.md, imported here:

@AGENTS.md

Start with `docs/README.LLM.md` (detailed behaviour of every ported feature), then
`docs/TODO.md` (remaining work and the **Decisions** section) and `docs/PORT-STATUS.md`
(what was tested, how, and what was not). The root `README.md` is the human front page; keep
it in step with the docs, but don't treat it as the working reference.

Machine-specific notes (local paths, the maintainer's Hyprland config, what runs on their
desktop) belong in `CLAUDE.local.md`, which Claude Code also reads and which is gitignored.
Never put them in `CLAUDE.md`, `AGENTS.md`, `README.md` or `docs/`.

## Working on someone's live desktop

The shell is usually the user's running desktop. Before touching it:

- Restart it only by its exact PID, launched through Hyprland so it gets the session
  environment (run from the repo root):
  ```bash
  pid=$(pgrep -xf "quickshell -n -p $PWD/shell"); kill $pid
  hyprctl dispatch "hl.dsp.exec_cmd(\"$PWD/port/launch --standalone\")"
  port/omarchy-ipc ping
  ```
  Never `pkill -f` a pattern that also appears in your own command line: it kills the
  tool shell and can leave the desktop without a shell.
- After a restart check: the shell owns `org.freedesktop.Notifications`
  (`busctl --user status org.freedesktop.Notifications`), the newest
  `$XDG_RUNTIME_DIR/quickshell/by-id/*/log.qslog` says `omarchy polkit agent registered`
  (read it with `qs log <file>`), and `elogind-inhibit --list` shows one
  `Lock screen before suspend`.
- The user's windows are private: crop live screenshots tightly to the shell's overlay
  (`grim -g "x,y wxh"`), and never read or log clipboard history (`port/state/`).
- Find the live and nested Hyprland instances with `hyprctl instances -j`; pass
  `HYPRLAND_INSTANCE_SIGNATURE` and `WAYLAND_DISPLAY` explicitly to every command aimed at
  a nested session.
- Hyprland config edits are outside the repo: back the file up first
  (`*.bak-omarchy-<timestamp>` next to it) and check `hyprctl configerrors` after
  `hyprctl reload`.

## Claude Code tips

- Foreground `sleep` is blocked in the tool shell. Wait with
  `timeout N bash -c 'until <condition>; do sleep 0.3; done'` (`read -t` on a process
  substitution returns at once; it is not a wait).
- Long-running helpers (`port/try-nested`, a nested Hyprland) must be started detached
  (`setsid -f ... </dev/null >log 2>&1`), or the tool call hangs until its timeout.
- `grim` never returns when the live monitor is off (DPMS) or locked, and a nested window
  then renders no frames either. For screenshots, start a nested Hyprland with
  `AQ_BACKENDS=wayland,headless`, run `hyprctl output create headless`, start the shell there
  (`dbus-run-session -- port/launch --standalone` with a copied `OMARCHY_PORT_CONFIG`), focus
  `HEADLESS-1` and use `grim -o HEADLESS-1`. Headless alone fails to start.
- `notify-send` and `omarchy-notification-send` from the tool shell reach the live desktop.
  Test helpers that notify or open windows with stand-ins first on PATH and a scratch `HOME`
  or `XDG_*` directory.
- `omarchy-toggle` (Hide Bar and other shell toggles) writes `~/.local/state/omarchy/toggles/`
  under the real home and ignores `XDG_STATE_HOME`: a nested test of it changes the live
  desktop's flag. Undo it straight after.
- Report what was tested and where (scratch, nested, headless, live) and what was not.
