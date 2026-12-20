# Requirements Traceability — Official AAST SysPet Brief

This checklist maps the supplied `Project12_SysPet.pdf` to planned modules and evidence. The PDF is authoritative; this document is a working checklist, not proof of completion.

| Brief requirement | Planned location | Verification / evidence |
|---|---|---|
| Bash collectors read CPU, memory, disk, network, load, temperature or a documented VM extra metric | `collector/` | Real metric rows and command output; implementation present, runtime pending |
| `/proc`, `/sys`, `df`, `free`, `ss`, `sensors` used appropriately | `collector/` | Code walkthrough and metric provenance |
| Log lines in team-defined format | `shared/`, `collector/` | Header/schema and sample real rows |
| Collector image | `collector/`, Compose | Image builds and service runs |
| HTML/CSS/JS pet page with original animated otter | `web/` | Browser demo; implementation present, runtime pending |
| All seven mood faces and sentences | `web/` | Mood gallery and live transitions |
| Live numbers, alerts, last five alerts | `web/` | Browser demo |
| Brain learns normal from recorded history | `brain/` | Baseline output based on real diary |
| Predicts mood/trouble next 30 minutes | `brain/` | Prediction plus reason |
| Guard Dog failed-login / listener / process / file-integrity checks | `guard/` | At least two checks with safe evidence |
| Non-root, read-only containers | Compose and module Dockerfiles | Inspect runtime user and mounts |
| At least three services: collector, brain, web | `docker-compose.yml` | `docker compose config` and clean startup; four services are defined, runtime pending |
| CSV or JSON Lines history | `shared/` | Contract and generated data |
| Alert on threshold crossing, screen + `alerts.log` | collector/web | Trigger test and log entry |
| Last-hour styled HTML report with chart/table | `web/` | Generated report |
| Team selects thresholds from own measurements | `DESIGN.md`, evidence | Stress diary and threshold rationale |
| Five team design decisions documented | `DESIGN.md` | Completed design record |
| Each member draws at least one mood face | `DESIGN.md`, evidence | Contributor attribution |
| Stress diary: CPU, disk, memory, at least three experiments per member | `evidence/stress-diary/` | Commands, times, screenshot, history |
| Three bug stories per team | `evidence/bug-stories.md` | Real errors, causes, fixes |
| Decision log | `evidence/decisions.md` | Alternatives and reasons |
| AI-use log | `AI_LOG.md` | Honest prompt/kept/changed record |
| One branch per part; reviewed PRs | GitHub | Branches and PR history |
| At least 15 meaningful commits over at least 3 weeks | Git history | Actual commit history |
| 5-minute demo; live mood change | Demo runbook | Observed live change |
| 10-minute live code change | Team practice | Small change performed live |
| Individual explain-a-line | Team practice | Every member explains code |
| Week 14 deadline and attendance | Team schedule | Confirm official course calendar |

## Course grading summary (20 marks)
- Discussion: 13 marks — demo 3, live change 5, explain-a-line 5.
- Submission: 7 marks — four parts 3, evidence pack 2, Git 1, creativity 1.

The brief says late submission/discussion after Week 14 receives zero and missing the discussion receives zero. Confirm the exact calendar date with the course staff; do not infer it from this checklist.
