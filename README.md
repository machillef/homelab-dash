# Home Lab

*Personal Blood desktop experiment — no support or maintenance commitment.*

A read-only desktop dashboard showing the live state of up to three Linux machines: CPU, memory, disks,
systemd services, optional k3s, Hermes, T3 threads, Grove worktrees, and scheduled automations.
Written in Blood with its own `pkg/ui`.

![Home Lab — Issues & Telemetry Board (Dark)](docs/live.png)

<details>
<summary>More screenshots (Light theme, Services &amp; k3s, Automations)</summary>

| Light Theme | Services &amp; k3s |
|---|---|
| ![Light Theme](docs/light.png) | ![Services & k3s](docs/services.png) |

![Automations](docs/automations.png)

</details>

## Quick Start (2 minutes)

1. Build and install (per-user, no root required):
   ```sh
   ./install.sh
   ```
   Pass `./install.sh --with-service` to also install the optional `systemd --user` background collector unit.
2. Generate a starter configuration:
   ```sh
   homelab-dash --init
   ```
   This writes `~/.config/homelab-dash/config.toml` (see `config.example.toml` for all options).
3. Edit `~/.config/homelab-dash/config.toml` with your SSH host aliases and optional watched systemd units — or try the UI immediately without SSH:
   ```sh
   homelab-dash --demo
   ```
4. Verify SSH connectivity and available collectors:
   ```sh
   homelab-dash --doctor
   ```
5. Launch **Home Lab** from your application menu, or run `homelab-dash` (`./install.sh` links `~/.local/bin/homelab-dash`; if `~/.local/bin` is not in `PATH`, run `~/.local/share/homelab-dash/homelab-dash`).

SSH uses your own `~/.ssh/config` and keys and never prompts for passwords.

## Overview

- **Tabs:** **Issues** (`1`), **Worktrees** (`2`), **Services** (`3`, including k3s), **Activity** (`4`, T3 and Hermes), **Automations** (`5`, labeled **Jobs** on narrow screens) and **Mission Control** (`6`).
- **Sticky header:** The verdict and tabs stay pinned while each tab scrolls underneath. Machine cards live on the **Issues** tab.
- **Shared timeline:** All machines share one time axis. Hover over a plot or use arrow keys to inspect every machine at the same past moment; `Escape` returns to live view.
- **Responsive layout:** Issues opens with CPU, RAM and disks for each machine. Below 1160 px columns stack into rows. **Details** adds load averages and the worktree link. Wider windows show the five-minute change in percentage points when both samples are available.

## Mission Control

Press `6` or launch `homelab-dash --demo --tab mission`. Press `1` to return to the resource board.

- **Needs you** counts runs with an unresolved input or approval request on the current run in a fresh T3 reading. Old readings, generic waiting states and long runtimes cannot trigger it. A missing request table falls back to basic activity and marks request status unavailable.
- **Hosts** show idle CPU share, available RAM and free space on the fullest data disk. Each segment represents 10% free. An old reading keeps its timestamp and loses its status colors. Active T3 runs and Hermes tasks appear below the gauges. **Quiet** means the latest recorded run item is at least 15 minutes old. A background job can still be healthy.
- **Finished** shows up to six recent successes or failures from the latest runs of non-archived T3 threads within 24 hours. Settled failures stay out of the list. Project, branch and the first linked PR come from thread metadata when available. Quota is unavailable without a safe local source.

The optional last playable build comes from a local playtest report at `$XDG_STATE_HOME/homelab-dash/verified-playable.json` (default under `~/.local/state`). A playtest process can write the following record after verifying a build. Use Unix seconds for `verified_at` and 7–64 hexadecimal digits for the revision.

```json
{"project":"Atlas","revision":"a71d8f2","verified_at":1797974580,"playable":true}
```

The dashboard reads at most 4 KiB during the background scan. A missing, invalid, future-dated or unsuccessful report shows as unavailable. The dashboard never starts a build or changes an agent.

## Background Collector Service & 1-Hour History

`homelab-dash` persists up to 1 hour of CPU and RAM history in a compact binary CRC32C format at `$XDG_STATE_HOME/homelab-dash/history.bin` (default `~/.local/state/homelab-dash/history.bin`), written atomically under a lock and auto-migrated from legacy `history.json`.

- **Background daemon:** Collected by the standalone pure-`std` `homelab-collector` binary (zero UI/GPU dependencies). Run `homelab-collector --daemon` or enable the user service installed by `./install.sh --with-service`:
  ```sh
  systemctl --user enable --now homelab-dash-collector.service
  ```
  When the collector runs in the background, opening the dashboard window immediately shows the last hour of real history instead of starting from a blank chart.
- **Single-shot collection:** Run `homelab-collector --collect-once` to sample once and update `history.bin` (useful for cron/timers or testing).

## Configuration

The primary configuration file is `~/.config/homelab-dash/config.toml`. Reference `config.example.toml` for the full schema (host aliases, display labels, optional watched systemd units, and optional collector toggles).

Environment overrides are also supported for quick host switching:

- `HOMELAB_HOST=<ssh-host>` — primary remote host
- `HOMELAB_SECOND=<ssh-host>` — secondary remote host

If a source fails or is unreachable, the dashboard keeps its last good reading greyed out with a timestamp and expires stale readings after 35 seconds (185 seconds for Grove). A disconnected server raises one consolidated issue.

## Colors and Motion

The window ships with built-in dark and light palettes, supports `~/.config/homelab-dash/theme.toml`, and optionally auto-syncs with the active [Omarchy](https://omarchy.org) theme while open. Text colors that would be hard to read are adjusted automatically.

Precedence from strongest to weakest:

1. CLI flags: `--no-omarchy-theme` uses the built-in colors (`--light` for the light palette); `--omarchy-theme` forces live Omarchy sync.
2. `~/.config/homelab-dash/theme.toml`: `follow_omarchy = false` opts out permanently; `follow_omarchy = true` layers your overrides on top of Omarchy; omitting `follow_omarchy` replaces Omarchy with your file. Accepts standard keys such as `background`, `foreground`, `accent`, `red`, or `color1`.
3. Default: Omarchy theme if present, otherwise built-in dark colors.

Animations stop with `--reduced-motion` or when desktop animations are disabled.

## What It Reads

All checks are read-only and run at low priority. Core metrics refresh every 10 seconds; Grove and Automations refresh once a minute.

| Panel | Source (read-only) |
|---|---|
| Machines | `/proc/stat`, `/proc/loadavg`, `/proc/uptime`, `/proc/meminfo`, `nproc`, `df -l` |
| Services | `systemctl show` for configured units, `systemctl list-units --failed` |
| k3s (optional) | `kubectl get nodes`, `kubectl get pods -A` |
| Hermes (optional) | `systemctl --user show hermes-gateway`, `gateway_state.json`, `kanban.db` |
| T3 (optional) | `~/.t3/userdata/statev2.sqlite` (thread metadata, latest run, pending request and activity timestamps) |
| Worktrees (optional) | `~/.local/bin/grove --json` from [Grove](https://github.com/machillef/grove) |
| Automations (optional) | `systemctl list-timers`, `crontab -l`, optional `kubectl get cronjobs` |

CPU is the busy share of aggregate ticks between readings (excluding idle and I/O wait), with a half-second initial sample. Disk warnings start at 85% (errors at 93%); RAM warnings start at 88% (errors at 95%); sustained load is evaluated over 15 minutes against logical CPU count.

Missing optional tools (k3s, Hermes, T3, Grove) leave the remaining panels working. The entire dashboard and collector are 100% Blood, running read-only commands directly over SSH with no remote install required, and never exporting prompts, cron commands, task outputs, or webhook URLs.

## Prerequisites & Development

- **Linux** with [Blood](https://blood-lang.org) `0.0.28+`, `libwgpu_native.so` (on the library path or via `WGPU_LIB=/path/to/libwgpu_native.so`), and `ssh` (for remote hosts).
- Layout: `core/` (`homelab_core`: pure-`std` config, 4-byte ring buffer, binary CRC32C store, metrics), `collector/` (`homelab-collector`: standalone pure-`std` daemon), and `app/` (`homelab-dash`: GUI). Tests use sanitized fixtures and the `sqlite3` CLI with a temporary database. No T3 installation is needed.

```sh
blood test                                                   # full workspace unit tests
```

Headless checks need no window, network, or live hosts and exit non-zero on findings:

```sh
homelab-dash --headless-render /tmp/frames --omarchy-theme   # every tab, pressure, outage and recovery + lint gates
homelab-dash --motion-trace                                  # animations at 120 Hz against limits
homelab-dash --demo --inspect --omarchy-theme                # rects and findings for one page
```

If running a binary built outside `./install.sh` and `libwgpu_native.so` is not on your system library path, set `LD_LIBRARY_PATH` to the directory containing `libwgpu_native.so`.

## License

MIT — see [LICENSE](LICENSE).
