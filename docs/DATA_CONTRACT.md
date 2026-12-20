# Shared Data Contract — Draft for Team Approval

This file defines proposed interfaces so modules can be developed separately. Team must approve and freeze the schema before parallel implementation. If the implementation changes, update this document and all module READMEs together.

## 1. Metrics history — `history.csv`

Proposed header:

```csv
timestamp,scope,cpu_percent,mem_used_percent,disk_free_percent,net_rx_bytes_per_sec,net_tx_bytes_per_sec,load_1m,temp_c,extra_metric_name,extra_metric_value
```

Rules:
- `timestamp`: UTC ISO-8601, e.g. `2026-12-15T19:00:00Z`.
- `scope`: `wsl-vm` for native collection inside Ubuntu WSL, `linux-host` for native collection on Linux, or `docker-container` for the all-container Compose demo. WSL metrics describe the Ubuntu VM, not all of Windows. Never describe container-scoped metrics as Windows-wide host values.
- Percentages are numeric values from 0 to 100.
- Network rates are bytes per second, non-negative.
- `load_1m` is the Linux 1-minute load average, not a percentage.
- `temp_c` is Celsius; empty means unavailable, never zero as a substitute.
- Extra metric fields document the VM fallback selected by the team. The starter uses `cpu_runnable_processes` from `/proc/stat` `procs_running` when CPU temperature is not exposed. It is an activity proxy, not a temperature measurement; the team must record limitations and select a measured warning level.
- CSV fields must be escaped correctly. Header order is fixed for this starter; update every module together if the team approves a schema change.
- Collector appends one row every configured N seconds.

## 2. Alert records — `alerts.log` (JSON Lines)

One JSON object per line:

```json
{"timestamp":"2026-12-15T19:00:00Z","source":"collector","severity":"warning","metric":"cpu_percent","value":82.4,"threshold":75,"message":"CPU usage crossed the team warning threshold."}
```

Allowed source values should be documented by the team (`collector`, `brain`, `guard`). Keep message text safe for display.

## 3. Security events — `security_events.jsonl`

```json
{"timestamp":"2026-12-15T19:00:00Z","check":"listening_ports","severity":"warning","event_type":"new_listener","subject":"127.0.0.1:8080","message":"A listening endpoint not present in the baseline was detected."}
```

Do not store passwords, tokens, private message contents, or unnecessary personal data. Keep checks defensive and read-only.

## 4. Brain prediction — `prediction.json`

```json
{
  "generated_at": "2026-12-15T19:00:00Z",
  "horizon_minutes": 30,
  "predicted_mood": "worried",
  "signal": "rising_cpu",
  "reason": "CPU usage has risen across the latest recorded samples.",
  "method": "moving_average_and_trend",
  "based_on_samples": 30
}
```

This is an illustrative schema only. `based_on_samples` and `signal` must reflect actual calculations. Do not invent confidence percentages.

## 5. Current state — optional `current_state.json`

Web may derive current state from the newest history row plus current alerts/events/prediction. If a cached state file is used, document who writes it and how stale data is detected.

## 6. Freshness and failure behavior
- If no valid history row exists, show “Waiting for system data”.
- If the newest row is stale, show “Data may be stale” and its timestamp.
- If a metric is unavailable, show “N/A” and explain why where practical.
- If a source file is malformed, report a readable error; do not silently display fabricated defaults.
- Use a shared configured interval and stale timeout.

## 7. Versioning
If a schema changes, update this document, module READMEs, test fixtures, and integration tests in the same pull request. Avoid breaking changes late in the project.
