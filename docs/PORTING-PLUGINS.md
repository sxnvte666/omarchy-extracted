# Porting plugins

Four of Omarchy's built-in plugins are **not ported**: `omarchy.dropbox`, `omarchy.tailscale`,
`omarchy.fingerprint` and `omarchy.local-models` (plus `omarchy.system-update`, which is pacman
and ditched for good). The maintainer has no way to test them and does not use them, so they stay
refused by `port/omarchy`. If you have the hardware or the service, you can port one yourself, by
hand or with an AI coding agent (Claude Code, Codex, ...). This page is the brief to give it.

The agents plugin (`omarchy.agents`) went through exactly this process; use it as the worked
example (see "How agents was ported" below).

Third-party plugins (`omarchy plugin add <git-url>`) are written for Omarchy on Arch too; see
"Third-party plugins" for what breaks on Gentoo. Working with an AI agent? Paste the prompt under
"Prompt for your AI agent" first.

## Rules (from AGENTS.md)

- **Port, don't rewrite.** Link audited upstream scripts from `bin/` into `port/bin/`; when one must
  change, copy it into `port/bin/` with the smallest diff and a `Gentoo port:` comment saying why.
  Edit QML in place only when unavoidable, with the same comment.
- **Never edit `bin/`, `default/`, `config/`** (untouched upstream copies) and never run them
  directly: they assume Arch, pacman, systemd and UWSM.
- **The port never installs software.** A path that would install (pacman, `omarchy-pkg-add*`,
  `omarchy-install-*`) must refuse with a message; `port/bin/omarchy-pkg-add-curated` already does.
- **Ask the user** before anything system-wide: PAM, `/etc`, services, sudoers, udev rules.
- Test in `port/try-nested` or with a copied `OMARCHY_PORT_CONFIG`; record what was tested, and
  where, in `docs/PORT-STATUS.md`.

## Steps

1. **List every command the plugin runs**: `grep -rhoE '\bomarchy-[a-z0-9-]+' shell/plugins/<plugin>`
   plus the plain programs in its QML (`command: [...]`, `Util.execArgv`, `execDetached`) and any
   Python helper beside it. Follow each `omarchy-*` script in `bin/` the same way, recursively.
2. **Sort them**:
   - safe as is (reads state, calls the service's own CLI): link into `port/bin/`;
   - uses `systemd-run`, `uwsm-app`, `systemctl --user`: port a copy (`setsid -f`, OpenRC user
     services, `setpriv --pdeathsig`; see `port/bin/omarchy-launch-browser` and `port/bin/systemctl`);
   - installs (pacman, `omarchy-pkg-add`, `omarchy-install-*`): leave it unlinked or stub it to refuse;
   - root (sudo, pkexec, PAM, `/etc`): explain to the user what it changes and ask first.
3. **Check what it reads and sends**: credentials, network endpoints, files it writes. Say so in the docs.
4. **Unlock it**: remove its id from the refusal list in `port/omarchy`, and from
   `disabledPlugins` in `port/session.default.json` only if it should be on for everyone (hardware
   or service plugins stay off by default).
5. **Test** nested or with a copied config, then on the live desktop only with the user.
6. **Document**: `docs/README.LLM.md` (behaviour and differences from upstream), `docs/PORT-STATUS.md`
   (tests), `docs/TODO.md` (Decisions), `README.md` if users see it.

## Prompt for your AI agent

Start the agent (Claude Code, Codex, ...) in the clone's folder, so it also reads `AGENTS.md`, and give it
this, with the first line filled in. For a third-party plugin, add `~/.config/omarchy/plugins/<id>` to the
folders the agent may work in (Claude Code: `/add-dir`).

```text
Port the Omarchy shell plugin <omarchy.tailscale | the third-party plugin in ~/.config/omarchy/plugins/<id>>
to this Gentoo/OpenRC port of Omarchy's shell. It runs on my live desktop.

Read first: AGENTS.md, docs/PORTING-PLUGINS.md (all of it), docs/README.LLM.md, and docs/TODO.md
("Decisions": never port what is ditched there).

Rules:
- Port, don't rewrite. Link audited upstream scripts from bin/ into port/bin/; copy one into port/bin/
  only when it must change, with the smallest diff and a "Gentoo port:" comment saying why. Keep the
  upstream "# omarchy:" header lines in a copy; `omarchy commands --check` must still pass.
- Never edit or run bin/, default/ or config/ directly. Never edit an upstream Omarchy checkout.
- Never install software (pacman, AUR, omarchy-pkg-add*, omarchy-install-*): refuse with a message
  instead. Tell me the Gentoo package to emerge; I install it.
- No systemd, UWSM or pacman here: OpenRC + elogind, setsid / setpriv --pdeathsig instead of
  systemd-run and user units, loginctl, rc-service, at(1) for timers. Don't extend port/bin/systemctl.
- Hyprland 0.57 with a Lua config and without Omarchy's own config: dispatch Lua expressions
  (hl.dsp.*), no o.* functions, no `hyprctl dispatch workspace 1` syntax.
- Run commands with `bash -c`, never `bash -lc`: Gentoo's login profile resets PATH and drops port/bin.
- No extras: behave as upstream does, apart from what Gentoo forces.

How to work:
1. List every command the plugin runs (QML, scripts, Python helpers), following each omarchy-* script
   in bin/ recursively, and sort them as docs/PORTING-PLUGINS.md "Steps" says. Show me that list, what
   each part needs (packages, services, root, credentials, network) and your plan, then WAIT for my go.
2. Ask before anything system-wide: /etc, PAM, sudoers, udev, services.
3. Test with stand-ins first: port/try-nested or a copied OMARCHY_PORT_CONFIG, a scratch HOME, stub
   notify-send and omarchy-notification-send. Never restart my shell with pkill -f; use the exact-PID
   restart from AGENTS.md, and only after I agree. Don't commit.
4. Report what you tested and where (scratch, nested, live) and what you did not. Update
   docs/PORT-STATUS.md, docs/README.LLM.md, docs/TODO.md and README.md for a built-in plugin.
```

## Third-party plugins

They live in `~/.config/omarchy/plugins/<id>`, outside the repo, and run unsandboxed inside the shell.
`port/omarchy` does not check them. What usually breaks on Gentoo:

- **Commands missing from `port/bin`**: the shell's PATH is `port/bin` plus yours. A plugin that calls an
  `omarchy-*` helper the port has not linked fails; `omarchy commands` lists what is there. Link the
  upstream helper only after reading it, as for a built-in plugin.
- **`bash -lc`** in the plugin's QML or scripts: Gentoo's `/etc/profile` resets PATH, so port helpers
  vanish. Change it to `bash -c` in your copy of the plugin.
- **systemd, UWSM, pacman**: `systemctl --user`, `systemd-run`, `uwsm-app`, `pacman -Q`. Replace with
  `setsid -f`, a plain command check or nothing, in your copy.
- **Omarchy's Hyprland config**: `o.*` Lua functions, old `hyprctl dispatch` syntax, binds the plugin's
  README expects. Put binds in your own Hyprland config with `hl.dsp.*`.
- **IPC**: `omarchy-shell <target> <method>` and `omarchy shell ...` work as upstream documents.

`omarchy plugin validate ~/.config/omarchy/plugins/<id>` checks the manifest. `omarchy plugin update` only
fast-forwards (git), so your edits make it fail once the author changes the same files: send changes
that are not Gentoo-only to the plugin's author.

## Notes per plugin (from a first audit, 2026-12-07)

### tailscale (`shell/plugins/panels/tailscale`)

Needs `net-vpn/tailscale` and its daemon running (OpenRC: `rc-service tailscale start`).
The panel mostly calls the `tailscale` CLI; it runs `pkexec tailscale set --operator=<you>` once
so that you can control Tailscale without root (a system change: ask). Helpers:
`omarchy-tailscale-send` / `-receive` (Taildrop), `omarchy-launch-browser` (already ported).
`omarchy-install-service-tailscale` / `omarchy-remove-service-tailscale` install with pacman and
enable systemd units: refuse them or port them to Portage + OpenRC instructions.
Probably the smallest of the four.

### dropbox (`shell/plugins/panels/dropbox`)

Needs the Dropbox client (`net-misc/dropbox`). `status.py` reads `~/.dropbox/info.json` and runs
the `dropbox` CLI for status; that part should work as is. `omarchy-install-service-dropbox`,
`omarchy-remove-service-dropbox` and `omarchy-runs-dropbox` install and manage it through pacman
and systemd: port them (OpenRC user service or autostart) or refuse.

### fingerprint (`shell/plugins/panels/fingerprint`)

Needs a fingerprint reader, `sys-auth/fprintd` and **PAM changes**: `omarchy-setup-security-fingerprint`,
`-enroll` and `omarchy-apply-fingerprint-pam` install `fprintd` with pacman and add `pam_fprintd`
to `/etc/pam.d` files with sudo. On Gentoo the PAM stack differs (`system-local-login`,
`system-auth`); a mistake can lock you out of sudo or login, so test with a root shell open and
`pam_faillock` in mind. The port's lock screen uses PAM too (`port/tests/lock-check.sh`).

### local-models (`shell/plugins/local-models`)

Runs local AI models (also lines in the agents panel). Built on `omarchy-models`, which installs
runtimes with pacman, uses sudo/pkexec and runs each model as a **systemd user unit**. The
biggest of the four: it needs an OpenRC (or `setsid` + pid file) design for the model services.
Today `port/bin/omarchy-models` is a stub: status answers nothing and every other call refuses.

## How agents was ported (2026-12-07)

- Audited: the panel runs `omarchy-agent-usage-update`, which runs one collector per provider
  (`bin/omarchy-agent-usage-<id>`). Claude's reads `~/.claude` and asks Anthropic's usage endpoint
  with Claude Code's own sign-in token; Codex's asks the `codex app-server` (read-only sandbox).
  Neither installs or writes outside `~/.local/state/omarchy/agents` and `~/.cache`.
- Linked as is: the agent, account, default-agent and usage helpers, `omarchy-cmd-browser-handoff`,
  `omarchy-hyprland-focus-app`.
- Ported: `omarchy-launch-browser` (`setsid -f` instead of `systemd-run uwsm-app`).
- Stubbed: `omarchy-pkg-present` (no Omarchy packages: always no), `omarchy-models` (local models
  not ported), and installs end in `port/bin/omarchy-pkg-add-curated`, which refuses.
- Not ported: `omarchy-install-chromium-claude` (sudoers), OpenClaw/Hermes installers, `omarchy-agent-resume` (systemctl).
- Providers you don't use are switched off in the widget's settings (`providers.<id>.enabled: false`),
  which upstream turns into `--except <id>`, so their collectors never run.

## Ported one? Send it home 🐧

Got Tailscale talking to OpenRC, or taught fprintd to behave on Gentoo? Then you know something
this repo doesn't, and we'd love a pull request.

- Keep the diff small and mark every change with a `Gentoo port:` comment.
- Say in the PR what you tested, where (nested, live, which hardware), and what you couldn't.
- Agent-made work is welcome (this whole port is). Just tell us which agent helped, and check its
  work before you send it.

Every plugin ported is one less "not ported" line in the README, and one more Gentoo desktop that
works. Thanks for compiling along. ✨
