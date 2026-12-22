# Measured baseline and stress analysis (Windows host collector)

Source: `history-windows-host-2026-12-20.csv` - 718 real samples from `2026-12-20T18:57:11Z` to `2026-12-20T20:32:51Z` (scope `windows-host`, written by `scripts/windows-host-collector.ps1`).

**Who/where:** TBD (member name, username, hostname). **Environment:** Windows host, not Ubuntu/WSL/VM - the requester reports the TA approved the native Windows alternative; confirm the evidence format.

How the split was made: a sample is *stress* if CPU >= 50% or it is within 2 samples of such a sample; everything else is *baseline*. The stress periods come from the helper scripts in `scripts/` (`test-live-metrics.ps1`, `test-real-cpu.ps1`, `test-mood.ps1 -Case CPU`) plus normal use; the exact command and time of each run was not logged, so the per-member diary must still record them.

## Distribution

| Metric | Baseline median | Baseline p95 | Baseline max | Stress peak (all data) |
|---|---:|---:|---:|---:|
| CPU % | 14 | 39 | 49 | 100 |
| Memory used % | 62.37 | 67.56 | 72.42 | 72.42 |
| Processor queue (runnable) | 0 | 0 | 10 | 60 |
| Free disk % | 67.14 (constant) | 67.15 | 67.15 | lowest seen 66.77 |

Stress runs detected: **29**. Eight highest:

| Start (UTC) | End (UTC) | Samples | Peak CPU % | Peak queue | Peak memory % |
|---|---|---:|---:|---:|---:|
| 2026-12-20T19:12:16Z | 2026-12-20T19:12:45Z | 6 | 100 | 35 | 64.45 |
| 2026-12-20T19:17:07Z | 2026-12-20T19:17:31Z | 5 | 89 | 5 | 62.91 |
| 2026-12-20T19:56:33Z | 2026-12-20T19:57:32Z | 11 | 100 | 2 | 63.5 |
| 2026-12-20T20:11:03Z | 2026-12-20T20:13:40Z | 24 | 100 | 60 | 67.38 |
| 2026-12-20T20:15:00Z | 2026-12-20T20:16:26Z | 15 | 92 | 8 | 67.93 |
| 2026-12-20T20:21:28Z | 2026-12-20T20:22:00Z | 6 | 100 | 29 | 67.49 |
| 2026-12-20T20:22:31Z | 2026-12-20T20:23:08Z | 7 | 90 | 1 | 70.24 |
| 2026-12-20T20:24:58Z | 2026-12-20T20:25:22Z | 5 | 89 | 2 | 68.26 |

## Idle check for the Sleeping rule

Share of consecutive-sample windows in this log whose CPU stayed below a limit for the whole window:

| CPU limit | 12 samples | 18 samples |
|---:|---:|---:|
| < 5% | 0/707 (0%) | 0/701 (0%) |
| < 10% | 0/707 (0%) | 0/701 (0%) |
| < 15% | 0/707 (0%) | 0/701 (0%) |
| < 20% | 26/707 (4%) | 12/701 (2%) |

This log was recorded while the laptop was in active use and being tested, so it is not a true idle recording: in no window did CPU stay below 15% for 12 samples, and only 4% of windows stayed below 20%. The suggested 'below 5% for 5 minutes' rule would never fire on this machine (median CPU is ~14%). The chosen rule is therefore **below 20% for 2 minutes** - the lowest limit actually reached in this log. Record a real idle period (leave nubii running at idle) and tighten the rule if the laptop idles lower.

## Not yet measured on this machine

- **Memory:** the log never went above ~72%; the 80% warning is a margin above the baseline p95/p99 (~68%) and has not been reached by a real stress run. Open ordinary programs gradually and use `scripts/record_evidence.cjs` and add the result.
- **Disk:** free space was a constant 67.14%; no disk stress was run. 10% free is the conventional low-space point; run `node scripts/stress_disk.cjs` and record it.
- **Temperature:** the Windows collector does not read a CPU temperature (`temp_c` is empty), so Feverish uses the extra metric (processor queue length).
