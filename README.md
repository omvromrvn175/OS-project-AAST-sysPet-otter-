# SysPet — Otter Edition

For the test thresholds and one command per mood, read [the Arabic test guide](docs/TESTS_AR.md). The Windows test instance uses `http://localhost:8083`.

**Your computer has feelings. Meet your otter.**

SysPet is an Operating Systems course project for AAST. It turns real computer-health measurements into a living otter character with seven moods, alerts, short-term prediction, and defensive security checks.

> **Project status:** The first full-stack implementation is now in the workspace. It has not yet been built or demonstrated, so treat all runtime claims as pending until they are observed on this laptop.

## Project goals

Build one integrated project locally, but keep the implementation modular so the four technical parts can later be assigned to different teammates and merged through pull requests.

The four required parts are:

1. **Senses / Collector** — collect and log system metrics.
2. **Face / Web** — render the otter, moods, live metrics, alerts, and HTML report.
3. **Brain** — learn a baseline from recorded history and predict likely mood/trouble over the next 30 minutes.
4. **Guard Dog** — perform defensive checks on the team's own machine and publish security events.

The required stack from the course brief is Bash, `awk`, Linux interfaces/tools, Git, Docker Compose, CSV or JSON Lines, and plain HTML/CSS/JavaScript (no framework required).

## Course minimum checklist

- [x] Collector implementation writes a CSV history row every configured interval; runtime verification pending.
- [x] Web implementation reads the live data files, displays the pet and last five alerts; browser demonstration pending.
- [x] Collector threshold crossings are appended to JSON-lines `alerts.log` and shown in the web page; runtime verification pending.
- [x] Brain implementation prints and writes a trend prediction with a reason; runtime verification pending.
- [x] Two read-only Guard Dog checks are implemented; controlled demonstration pending.
- [x] `docker compose up --build` starts all four services on this laptop; clean-machine startup still needs a separate check.
- [x] Styled HTML report page summarizes the last hour and can be downloaded as a standalone HTML snapshot; browser verification pending.
- [x] Seven original SVG mood expressions and individual otter sentences are implemented; browser verification pending.
- [ ] Team chooses and documents its own thresholds from stress-diary measurements.
- [ ] Evidence pack is complete.
- [ ] Four work branches and reviewed pull requests are used.
- [ ] AI use is honestly recorded in `AI_LOG.md`.

See [`docs/REQUIREMENTS_TRACEABILITY.md`](docs/REQUIREMENTS_TRACEABILITY.md) for the full mapping.

## Repository structure

```text
syspet-otter/
├── collector/scripts/         # Senses: metric collection and logging
├── brain/scripts/             # Baseline, trend, 30-minute prediction
├── guard/scripts/             # Defensive checks and security events
├── web/                       # Otter UI, animation, report, CSS, JavaScript
├── shared/                    # Shared data contract
├── scripts/                   # Compose and native WSL startup helpers
├── config/                    # Provisional thresholds and intervals
├── evidence/
│   ├── stress-diary/
│   ├── screenshots/
│   ├── bug-stories.md
│   └── decisions.md
├── docs/                      # Architecture, handoff, requirements, runbooks
├── docker-compose.yml
├── docker-compose.wsl.yml
├── DESIGN.md
├── AI_LOG.md
└── README.md
```

Each module owns its own implementation and README. The shared contract is documented in `shared/README.md` and must be agreed before parallel development.

## Start here

1. Read [`docs/MASTER_PROMPT.md`](docs/MASTER_PROMPT.md) when continuing with an AI assistant.
2. Read [`docs/PROJECT_STATE.md`](docs/PROJECT_STATE.md) for the current verified state.
3. Read [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) and [`docs/DATA_CONTRACT.md`](docs/DATA_CONTRACT.md) before coding.
4. Complete [`DESIGN.md`](DESIGN.md) using real team decisions.
5. Follow [`docs/DEVELOPMENT_WORKFLOW.md`](docs/DEVELOPMENT_WORKFLOW.md) for modular development and Git handoffs.

## Current workspace status

- The GitHub repository URL supplied by the team was checked on 16 December 2026 and still showed an **empty repository**. No code has been pushed.
- Work is on local branch `codex/otter-full-stack`; no commits have been created.
- Code exists for Collector, Brain, Guard Dog, the animated web UI, and Compose. The all-container stack has been built and started on this laptop; the UI has not yet been visually reviewed in a browser.
- The Compose demo labels readings `docker-container`. Those measurements must not be presented as Windows-wide host metrics.
- Thresholds use the `measured` profile derived from a real 718-sample log (`evidence/stress-diary/analysis-windows-host.md`); they stay provisional until memory, disk and idle are measured on the team's machines. The fast `test` profile is kept in `config/settings.test.json`. The Feverish fallback (processor queue) must be confirmed with course staff.
- See [`SUBMISSION_CHECKLIST.md`](SUBMISSION_CHECKLIST.md) for everything still open. Team-specific evidence, owners, TA registration of the otter name, reviewed part branches, 15 meaningful commits across at least three weeks, and the live demo remain outstanding.
- The official course brief is `Project12_SysPet.pdf` (keep the original PDF in the project or make it available to every contributor).

Repository: https://github.com/omvromrvn175/OS-project-AAST-sysPet-otter-/

## Start the local demo

1. Start Docker Desktop and complete its first-run prompts yourself if it asks.
2. For the all-container demo (works without Docker's Ubuntu integration), open PowerShell in the project folder and run:

   ```powershell
   docker compose up --build
   ```

   Open `http://localhost:8080`. The readings are labeled `docker-container`; they are not Windows-wide host readings. Press `Ctrl+C` in that PowerShell window to stop.

3. For readings from the Ubuntu WSL VM, first enable Ubuntu under Docker Desktop **Settings → Resources → WSL Integration**, apply/restart Docker Desktop, then in Ubuntu run:

   ```bash
   cd "/mnt/c/Users/<WindowsUser>/OneDrive/Desktop/os project"
   bash scripts/start-wsl-host.sh
   ```

   Replace `<WindowsUser>` with the Windows account folder name. These readings describe the Ubuntu VM, not all Windows hardware. Press `Ctrl+C` in the Ubuntu window to stop. Only run one mode at a time; both use port 8080.

Open the last-hour report at `http://localhost:8080/report.html`.

For a presentation of the mood thresholds using **synthetic data only** (no actual hardware stress), follow [docs/SYNTHETIC_DEMO.md](docs/SYNTHETIC_DEMO.md). It starts an isolated test page on port 8081 and includes a cleanup command.

To briefly raise actual CPU usage inside Docker's Linux environment and check the normal collector, open `http://localhost:8080` and run `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force` followed by `.\scripts\test-real-cpu.ps1` in PowerShell. The workload ends after 15 seconds; details are in the script.

To remove the all-container services while preserving their named data volume, run `docker compose down`. The data volume is persistent; use `docker compose down -v` only if you intentionally want to delete history, alerts, predictions, and Guard baselines.

The first build downloads the declared container images. The data volume is persistent; use `docker compose down -v` only if you intentionally want to delete collected history, alerts, predictions, and Guard baselines.

## Team ownership

Fill this table with actual names and keep it updated.

| Part | Git branch | Owner(s) | Status |
|---|---|---|---|
| Senses / Collector | `senses` | TBD | Implemented; runtime check pending |
| Face / Web | `face` | TBD | Implemented; browser check pending |
| Brain | `brain` | TBD | Implemented; runtime check pending |
| Guard Dog | `guard-dog` | TBD | Implemented; runtime check pending |
| Integration / release | `main` | Team | Not started |

## Academic integrity and demo readiness

The course brief requires original work, real measurements from team machines, meaningful Git history, and the ability to explain every line. Use this kit as a plan, not as fabricated evidence. Record actual experiments, bugs, decisions, AI assistance, and commits.
