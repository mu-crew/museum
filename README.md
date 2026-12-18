# museum

> "We talked about this before. What did we decide?"

Across a fleet of laptops, devservers, and throwaway worktrees, the session you
need is on a host you've forgotten — or one that no longer exists.

**museum** is a central, append-only backup of agent sessions from every
machine (**pi**, **Claude Code**, **Codex**, **Grok Build**, and **Muse Code**;
historical `cursor-agent` archives stay searchable), searchable by agents with
the `museum` skill.

## Install

Requirements per machine: Python 3.11+, rsync 3 (`brew install python rsync` on
macOS), and non-interactive ssh to an ssh store host (which needs rsync and any
`python3`; `rg` makes search faster).

```sh
npm i -g @mu-crew/museum         # or: nix profile add github:mu-crew/museum
museum init devbox:/data/museum  # ssh host:/path, or local /path (optional: MACHINE)
pi install npm:@mu-crew/museum   # pi: extension + skill (Nix: share/pi/museum)
```

`museum init` writes `~/.config/museum/config.toml`, installs `SessionStart`
hooks and skill links for detected harnesses (Muse Code's skill is added via
`muse skills`), runs the first sync, and installs a 5-minute launchd/systemd
timer. Run `museum doctor` anytime to verify the setup and see fixes.

## Use

Agents search with the `museum` skill. By hand:

```sh
S=$(npm root -g)/@mu-crew/museum/skills/museum/scripts/museum-search
$S find stalwart hail          # sessions mentioning TERM, in folders matching *hail*
$S show FILE --users           # one session's arc: its user turns
$S show FILE stalwart          # turns about TERM, with neighbours
$S stats hail --since 2026-10-01 --by 6h   # model, tool, and wait time by role
$S calls hail --tool bash --min-secs 30    # the tool calls behind it

museum sync       # sync now, and show any error
museum status     # this machine's last sync, and every machine's version
museum doctor     # check config, store, timer, hooks, and PATH
museum version    # this machine's museum version
```

For an ssh store, `museum-search` runs on the store host in one ssh call.

## How it works

- **Per-machine, append-only store.** Each machine writes only
  `<store>/<machine>/<harness>/<project>/…` via rsync without `--delete`, so
  no store locking is needed and locally deleted sessions stay archived.
- **One trigger outside sandboxes.** `museum tick` (from the timer or tmux)
  syncs at most every 10 minutes and only when sessions changed since the last
  good sync. Harness hooks only record repo and `mu` metadata at session start.
- **Filtered copies.** Claude Code, Codex, Grok Build (`session.sqlite`), and
  Muse Code (`session.jsonl`) transcripts are staged append-only with
  bulk/system-prompt noise stripped and tool outputs capped at 64 KB.
- **Fast search.** `find` queries `.museum-turns.sqlite` (an FTS5 index of
  conversation text at the store root, safe to delete) and falls back to tool
  output scans when needed.

Snapshot the store (e.g. restic) and put it on a compressing filesystem (such
as btrfs `compress-force=zstd:3`).

## Docs

- **[Reference](docs/reference.md)** — `init` flags, updates/removal, checkout dev setup, tmux/linger, configuration, env vars, and search details
- **[Design](docs/design.md)** — architecture decisions and trade-offs
- **[Releasing](RELEASING.md)** — npm/GitHub release and rollout procedure

## Develop

Single-file, stdlib-only Python (`install.sh` is sh). `make check` runs
shellcheck, ruff, ty, unittests, and format checks via `uvx` (needs only
[uv](https://docs.astral.sh/uv/)); `make hooks` installs it as a pre-commit
hook.

Part of [mu-crew](https://github.com/mu-crew). Written mostly by AI coding
agents, with a human reviewing what ships, and built for running them.
