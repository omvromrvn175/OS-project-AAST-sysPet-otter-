# Senses / Collector Module

**Branch suggestion:** `senses`  
**Owner:** TBD  
**Status:** Implemented; runtime and stress-diary verification pending.

## Purpose
Record real CPU, memory, disk, network, load, temperature-if-exposed, and VM fallback measurements as CSV. Append warning alerts only when a metric first crosses its configured level.

## Files
- `scripts/collect_metrics.sh` — one sample, including one-second CPU/network deltas.
- `scripts/collector_loop.sh` — repeated collection, CSV initialization, and crossing alerts.
- `Dockerfile` — minimal Alpine collector image, running as UID 10001.

## Inputs and outputs
- Reads `/proc/stat`, `/proc/meminfo`, `/proc/net/dev`, `/proc/loadavg`, thermal sysfs files, and `df`.
- Appends `history.csv` and JSON-lines `alerts.log` under `$DATA_DIR` (default `/data`). Contract: `../docs/DATA_CONTRACT.md`.
- Empty `temp_c` means the sensor is unavailable. `cpu_runnable_processes` is used as a VM activity proxy; it is not temperature.
- Row `scope` is `docker-container` in the all-container Compose mode or `wsl-vm` when Collector runs natively in Ubuntu WSL. WSL metrics describe the Ubuntu VM, not Windows-wide hardware.

## Configuration
Compose reads `../config/defaults.env`. Defaults are provisional and must be replaced based on the team's measurements. Override values with environment variables.

## Run
From the repository root, `docker compose up --build collector` starts the container-scoped service. For a native WSL-VM integrated run (Collector, Brain, and Guard natively, with web in an unprivileged container), use `bash scripts/start-wsl-host.sh`. A single native sample can be printed with `DATA_DIR=data SYSPET_SCOPE=wsl-vm bash collector/scripts/collect_metrics.sh`.

## Limitations
WSL may not expose hardware temperature. Container `/proc` and network views can differ from the complete Linux/Windows host. Collection is read-only and does not require root.

## Handoff checklist
- [ ] Assign an owner and review the schema.
- [ ] Capture real baseline and CPU/disk/memory stress samples with timestamps.
- [ ] Choose and document thresholds from the team's diary.
- [ ] Run the module checks and record actual output before marking it tested.
