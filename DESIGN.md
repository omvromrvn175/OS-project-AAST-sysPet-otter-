# DESIGN.md — Team Design Choices

This file records the team's design choices. Cells still marked TBD are decisions only the team can make. The course brief asks the team to decide these points and keep changes visible in Git history.

## A. Log format
- Format: CSV with a header for metrics history (`data/history.csv`); JSON Lines for alerts (`alerts.log`) and security events (`security_events.jsonl`).
- Fields, in order: `timestamp,scope,cpu_percent,mem_used_percent,disk_free_percent,net_rx_bytes_per_sec,net_tx_bytes_per_sec,load_1m,temp_c,extra_metric_name,extra_metric_value`.
- Separator: comma; numeric fields use a dot as decimal separator; empty field = not available (shown as N/A on the page). Quoted fields are supported by the browser parser.
- Timestamp: UTC ISO-8601, `YYYY-MM-DDTHH:MM:SSZ`.
- Collection interval: 10 seconds (`sample_interval_seconds` in `config/settings.json`, `SAMPLE_INTERVAL_SECONDS` in `config/defaults.env`). `settings.test.json` uses 5 seconds for quick tests.
- Why this format fits: CSV can be inspected with `awk`/`cut`/`tail` (the brain is bash + awk); JSON Lines keeps alert and event records extensible; one `scope` column keeps Docker, WSL and Windows-host rows distinguishable.
- Status: team to confirm (write the date and who agreed here).

## B. Thresholds from our stress diary
Source: 718 real samples from one Windows laptop (`evidence/stress-diary/analysis-windows-host.md`, raw data `evidence/stress-diary/history-windows-host-2026-12-20.csv`). Baseline = samples outside CPU stress periods.

| Metric | Observed idle/baseline | Observed stress | Chosen warning threshold | Reason |
|---|---:|---:|---:|---|
| CPU % | median 14, p95 39, max 49 | peaks 89-100 | **>= 60** (Tired) | above the highest baseline sample (49) and below every real stress peak |
| Free disk % | 67.14 (constant) | not stressed yet | **<= 10** (Hungry) | conventional low-space point; **needs a disk experiment** |
| Temperature / extra metric | temp not available; processor queue median 0, max 10 | queue peaks 29-60 | queue **>= 15** (Feverish) | above baseline max (10), below observed stress peaks |
| Load average | not available on Windows | - | not used | Windows has no load average |
| Memory % | median 62.4, p95 67.6 | 72.4 max seen (small test) | **>= 80** (Worried) | ~12 points above baseline p95; **not yet reached by a real run** |
| Sleeping rule | median CPU 14, p75 22 | - | CPU < 20 for 2 minutes | lowest limit actually reached for 2 minutes in this log; needs a true idle recording |

Thresholds are still flagged `thresholds_are_provisional: true` in `settings.json` until memory, disk and a true idle period have been measured. Every member should add their own machine's numbers here.

## C. Otter personality
- Otter name: TBD - **register with the TA (first come, first served).**
- Personality: a curious river otter who reacts gently to the computer's real system signals.
- How it speaks: short, encouraging otter-and-river themed lines; no alarmist language.
- One recurring habit: its tail swishes while the system is active; it curls up when the machine stays quiet.
- Seven mood sentences and seven ASCII faces are implemented in `web/js/app.js` (`MOODS`). The ASCII faces are starter drawings: each member must replace or own at least one and record it in the face table below.
- Originality statement: the mascot is a project-created SVG illustration with custom expressions and animation; it does not reproduce a known cartoon character.

## D. Extra metric
- Metric: runnable-process count (`cpu_runnable_processes`). On Linux/WSL/Docker it comes from `/proc/stat` `procs_running`; on the Windows host it is the Windows processor queue length (`Win32_PerfFormattedData_PerfOS_System.ProcessorQueueLength`).
- Why: the collectors expose no CPU temperature (a VM, WSL, and Windows without a sensor reader). The brief allows an extra metric for Feverish in that case.
- Mood: **Feverish** when the extra metric >= 15 (`fever_use_activity_proxy: true`). It is an activity proxy, not a temperature, and the dashboard says so.
- Threshold basis: baseline max 10, stress peaks 29-60 (see section B).
- Confirm the fallback with the course staff.

## E. Report style
- Layout: `web/report.html`, same otter theme as the dashboard, light and dark mode, a page header and a summary line with the generation time.
- Table: one row per recorded sample from the last 60 minutes with time, scope, CPU, memory, free disk, network RX/TX, load and temperature; a "Download this report" button saves it.
- Chart: TBD - the brief asks for at least one chart or table; the table is done, add a small CPU chart if time allows.
- Timezone: UTC (the same as the log).
- Last-hour definition: rows whose timestamp is within 60 minutes of the page load.
- Missing/stale samples: empty values are shown as N/A; stale data is labelled and never presented as live.

## Mood priority
Order: Scared → Feverish → Hungry → Tired → Worried (brain forecast) → Sleeping → Happy. Security events affect the mood for five minutes (`security_recent_seconds: 300`) and remain in the alert history afterward.

## Face artwork ownership
Every member must draw at least one mood face. Record actual contributors.

| Member | Mood face(s) drawn | File path |
|---|---|---|
| TBD | TBD | TBD |

## Module owners

| Module | Owner | Backup / reviewer |
|---|---|---|
| Senses | TBD | TBD |
| Face | TBD | TBD |
| Brain | TBD | TBD |
| Guard Dog | TBD | TBD |
