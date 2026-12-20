# Threshold profiles

Two profiles ship with the project. `settings.json` and `defaults.env` hold the **active** profile (currently `measured`).

| Setting | measured (active) | test (fast demos) | basis of `measured` |
| --- | --- | --- | --- |
| CPU warning | 60% | 35% | baseline max 49%, stress peaks 89-100% |
| Memory warning | 80% | 80% | baseline p95 67.6%; not yet stress-tested |
| Free disk warning | 10% | 10% | conventional low-space point; not yet stress-tested |
| Feverish (processor queue) | >= 15 | >= 8 | baseline max 10, stress peaks 29-60 |
| Sleeping | CPU < 20% for 2 min | CPU < 20% for 1 min | lowest limit reached for 2 min in the log |
| Sample interval | 10 s | 5 s | |
| Stale after | 30 s | 20 s | |
| Recent security event | 300 s | 60 s | |

Evidence: `evidence/stress-diary/analysis-windows-host.md`.

Switch to the fast test profile (PowerShell, then recreate Compose containers for the `.env` change):

    Copy-Item config\settings.test.json config\settings.json -Force
    Copy-Item config\defaults.test.env config\defaults.env -Force

Switch back to the measured profile by restoring those two files from your Git history (`git checkout -- config/settings.json config/defaults.env`) or by re-copying the values in the table.

The Windows collector re-reads `settings.json` every cycle; the dashboard re-reads it on each refresh; Compose services read `defaults.env` when their containers are created.

The Windows collector reads no CPU temperature, so Feverish uses the processor-queue activity proxy (`fever_use_activity_proxy: true`). It is not a temperature.
