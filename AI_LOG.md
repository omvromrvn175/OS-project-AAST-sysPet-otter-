# AI Use Log

The course permits AI tools for learning, but requires honest documentation of what was asked, what was kept, and what the team changed. Add one entry for every meaningful AI-assisted contribution. Do not claim AI output was independently written.

## Entry template

### Date: YYYY-MM-DD
- Tool:
- What we asked:
- What AI suggested:
- What we kept:
- What we changed:
- How we verified it:
- Team member who reviewed/understands it:

---

## Initial project planning
- Tool: ChatGPT
- What we asked: Help organize the official SysPet course requirements into a modular otter-themed project plan and reusable handoff documentation.
- What we kept: Documentation structure, requirement mapping, proposed module boundaries, and draft data contracts.
- What we changed: The team must approve thresholds, data schema, otter personality, design decisions, module ownership, and all implementation details.
- How we verified it: Compared the planning checklist with the supplied AAST project brief. This entry documents planning assistance only; it does not claim implementation.

### Date: 2026-12-15
- Tool: Codex desktop project session
- What we asked: Continue from the reusable handoff, inspect the supplied starter kit and official requirements, and prepare the local development environment.
- What AI suggested: Treat the supplied PDF as authoritative; preserve the four module boundaries; verify Windows, WSL/Ubuntu, VS Code, Git, Docker, and the remote repository before implementation.
- What we kept: Extracted the supplied scaffold into the project root, initialized local Git on `main`, configured `origin` to the URL supplied directly in the earlier chat, installed the official VS Code Remote - WSL extension (v1.104.7), and installed Docker Desktop 4.103.0 in per-user mode. No implementation code was added.
- What we changed: Corrected the README repository link to match the supplied URL. Added verified environment, requirement, blocker, and continuation details to `docs/PROJECT_STATE.md`.
- How we verified it: Reviewed the extracted README, master prompt, state, architecture, data contract, traceability, all module READMEs, and visually inspected all seven pages of the official PDF. Confirmed the GitHub page showed an empty repository; checked Windows 11 Pro build 26200, Git 2.56.0, VS Code 1.147.0, Acer Aspire A715-76G with 15.7 GiB RAM, WSL status/list, and Docker CLI availability. Installed VS Code's WSL extension (v1.104.7). Downloaded Docker Desktop from Docker's official host, verified its Authenticode signature (`Valid`, Docker Inc.), and checked its install log (`Installation succeeded`); `docker --version` returned 29.10.2 and `docker compose version` returned v5.8.1. Ubuntu installation did not complete; no distro was registered. Windows reports firmware virtualization and SLAT unavailable; optional-feature inspection requires elevation and the tool environment rejected escalation under its `Never` approval policy. The computer-use review rejected interaction with the Docker installer window, stating it was not approved for use. Docker Desktop was not launched and its license agreement was not accepted. Winget's separate Microsoft Store source agreement and region disclosure were not accepted. No tests or stress experiments were run.
- Team member who reviewed/understands it: Student review pending.

### Date: 2026-12-16 — Native WSL metric mode
- Tool: Codex desktop project session.
- What we asked: Make the pet use system measurements in the working Ubuntu environment without pretending isolated Docker metrics represent Windows hardware.
- What AI output was kept: Added `scripts/start-wsl-host.sh`, which runs Collector, Brain, and Guard as the current Ubuntu user and uses an unprivileged Nginx container for the page. Rows use `scope=wsl-vm`; the all-container Compose mode remains separately available as `docker-container`.
- Verification: Reviewed the source and handoff docs. No Bash syntax check, Docker startup, browser observation, or runtime metric was performed.
- Team member who reviewed/understands it: Student review pending.

### Date: 2026-12-16 — Started the project
- Tool: Codex desktop project session.
- What we asked: Run the project and provide the link.
- What AI output was kept: Started Docker Desktop and the all-container Compose mode after Ubuntu's Docker integration was unavailable. WSL-native mode remains available once Docker integration for Ubuntu is enabled.
- Verification: Engine version `29.10.2`; all four Compose services reported Up; dashboard, report, and history endpoints returned HTTP 200. Five real container-scope rows existed at check time. Latest observed metrics and limitations are recorded in `docs/PROJECT_STATE.md`.
- Not done: No visual browser review, stress evidence, automated tests, commit, or push.
- Team member who reviewed/understands it: Student review pending.

### Date: 2026-12-15 — WSL error persists
- Tool: Codex desktop project session
- What we asked: Continue after the user reported the same WSL error following the suggested setup steps.
- What AI suggested: Recheck current WSL state, host virtualization indicators, optional-feature state, and `.wslconfig`; avoid another distro reinstall.
- What we kept: Ubuntu-24.04 remains registered as WSL2; firmware virtualization/VM monitor/SLAT indicators still read false; WSL shutdown did not clear E_UNEXPECTED; no `.wslconfig` is present.
- What we changed: Added the current checks and the DISM elevation limitation to `docs/PROJECT_STATE.md`. No distro or feature changes were made.
- How we verified it: Read-only WSL status/version/list and CIM checks; attempted `DISM /Online /Get-FeatureInfo` for both WSL features, which returned error 740 (elevated permissions required); `wsl --shutdown` followed by a harmless Ubuntu launch still returned E_UNEXPECTED.
- Team member who reviewed/understands it: Student review pending.

### Date: 2026-12-15 — WSL E_UNEXPECTED follow-up
- Tool: Codex desktop project session
- What we asked: Explain the latest `Catastrophic failure / Wsl/Service/E_UNEXPECTED` after the distro reinstall.
- What AI suggested: Recheck WSL registration/version and Windows virtualization flags before proposing another repair.
- What we kept: Ubuntu-24.04 is registered as WSL2; Windows currently reports firmware virtualization, VM monitor extensions, and SLAT as false. This host prerequisite is the main verified blocker; the error code itself is generic.
- What we changed: Updated `docs/PROJECT_STATE.md` with the corrected current diagnosis. No distro reset or other destructive action was taken.
- How we verified it: Read-only `wsl --version`, `wsl --status`, and `wsl --list --verbose`; repeated CIM query of CPU virtualization flags. No tests were run.
- Team member who reviewed/understands it: Student review pending.

### Date: 2026-12-15 — Ubuntu replacement and WSL VM error
- Tool: Codex desktop project session
- What we asked: Replace the confirmed partial Ubuntu-24.04 distro and continue verifying WSL setup.
- What AI suggested: After explicit user approval, remove only the incomplete distro, reinstall Ubuntu through WSL's official web-download path, then test startup with a harmless executable.
- What we kept: The distro unregister operation succeeded after confirmation; web-download installation then reported success.
- What we changed: Replaced the old 20 KB WSL skeleton with a fresh Ubuntu-24.04 WSL2 registration. Updated `docs/PROJECT_STATE.md` with current WSL state.
- How we verified it: `wsl --install --web-download --no-launch -d Ubuntu-24.04` reported successful installation; `wsl -l -v` shows Ubuntu-24.04, version 2; its VHDX is 717,225,984 bytes. Launch test fails with WSL error 6 / `Wsl/Service/CreateInstance/E_FAIL` before Linux shell startup. `vmcompute` and `hns` services are running. WMI virtualization fields are false while `HypervisorPresent` is true; Windows optional-feature inspection needs elevation, unavailable under the current `Never` approval policy. No Docker daemon was started.
- Team member who reviewed/understands it: Student review pending.

### Date: 2026-12-15 — WSL startup diagnosis
- Tool: Codex desktop project session
- What we asked: Explain the WSL errors shown by the user and continue setup safely.
- What AI suggested: Identify the registered distro and WSL version, then use a harmless command to check whether the distro's root filesystem can run; preserve data before any repair.
- What we kept: WSL 3.0.5 and the Ubuntu-24.04 registration are present, but this distro cannot execute even `/bin/true`. The user-provided `WSL1 is not supported` warning does not apply to the registered WSL2 distro.
- What we changed: Updated `docs/PROJECT_STATE.md` with the later WSL outputs and the safe export inspection. No distro was unregistered or modified.
- How we verified it: `wsl -d Ubuntu-24.04 --exec /bin/true` exited 1 with missing root lookup, mount/path translation errors, and missing executable. Read the distro registration (version 2, default UID 0) and confirmed its VHDX size is 188,743,680 bytes. `wsl --export` succeeded to a 20,480-byte Temp archive; its listing contains only WSL skeleton directories, `/init`, and WSL helpers, with no Ubuntu root filesystem or user files. No destructive repair was attempted.
- Team member who reviewed/understands it: Student review pending.
### Date: 2026-12-16 — First integrated Otter implementation
- Tool: Codex desktop project session.
- What we asked: Build the SysPet OS course project in a modular format with an original, cute animated otter; preserve a reusable handoff prompt and explanatory READMEs.
- What AI output was kept: Implementations for the Bash collector, 30-minute trend predictor, two read-only Guard checks, plain HTML/CSS/JavaScript dashboard and report, Nginx routes, Docker Compose integration, and setup/configuration documentation.
- What was changed or kept provisional: Used an original SVG otter and seven distinct expressions. Added explicit `scope` to metric rows; Compose scope is labeled `docker-container`. Thresholds, interval, mood priority, and VM fallback remain provisional until the team records and reviews its own evidence.
- Verification: Read the local project docs and official course brief context; reopened the supplied GitHub repository, which displayed “This repository is empty”; created branch `codex/otter-full-stack`. No tests, build, Docker startup, browser demo, stress run, commit, or push was performed. The user reports Ubuntu first-run setup completed.
- Team member who reviewed/understands it: Student review pending.


### Date: 2026-12-16 — River ambience and theme toggle
- Tool: Codex desktop project session.
- What we asked: Add advanced animations with a river-in-the-forest atmosphere and a light/dark mode switch.
- What AI output was kept: Layered forest silhouettes, drifting mist, animated water glimmers, daytime sun/night moon, fireflies, and a responsive theme toggle with saved preference and reduced-motion support.
- Files: `web/css/river-themes.css`, `web/index.html`, `web/report.html`, `web/js/app.js`, and `web/README.md`.
- Verification: Endpoint and asset availability check pending; no automated tests or browser visual review run.

### Date: 2026-12-16 — Realistic otter portrait
- Tool: Codex desktop project session.
- What we asked: Replace the flat website otter with a more realistic, detailed look based on the supplied reference.
- What AI output was kept: The supplied realistic otter image is now the main dashboard mascot; the seven SVG mood illustrations remain in the compact mood gallery. Added responsive portrait framing and subtle mood filters.
- Asset: `web/images/otter-portrait.png`.
- Verification: The portrait image, app script, and theme stylesheet returned HTTP 200; no automated tests or browser visual review run.

### Date: 2026-12-16 — Correction: original 3D otter model
- The earlier response misread the reference image and temporarily copied it into the dashboard. After the user clarified, that copied image was removed from the website.
- Implemented an original procedural Three.js otter model inspired by the reference instead. The model includes a seated silhouette, eyes with catchlights, muzzle, whiskers, paws, curled tail, fine instanced fur, gentle idle motion, blinking, and mood-aware eyelids. Existing SVG mood tiles remain.
- Three.js is bundled locally with its MIT license; no CDN or build step is required.
- Runtime/browser visual verification pending; no tests run.

- Runtime issue found after user reported the pet was missing: Three.js r180 imports 	hree.core.js; it was initially not bundled. Added the missing local dependency, now served at HTTP 200. Browser visual review pending.


### Date: 2026-12-16 — Model polish and mood preview controls
- Replaced the prickly instanced-fur draft with a single profiled body/head mesh, procedural fur color/bump textures, warmer face lighting, contact shadow, wider proportions, and a closer portrait framing. Sleeping mood now draws closed eyelids instead of flattening the whole eye.
- Added a dashboard dropdown to preview all seven moods; it marks previews and keeps live measurements unchanged. Selecting Live returns to actual metric-based moods.
- Verification: Compose services are running; latest web files are served. No automated tests run; final visual review pending.


### Date: 2026-12-16 — Distinct mood actions
- Added separate animated poses for Happy, Tired, Hungry, Feverish, Scared, Worried, and Sleeping. The mood dropdown previews each action without changing the actual metric feed. Reduced-motion mode holds static mood poses.
- Ran JavaScript syntax checks; all server files were served successfully. No automated tests run.


### Date: 2026-12-16 — Mood color themes
- Implemented status-specific colors across the pet stage, water animation, highlights, card border, and status badge; added dark-mode variants.
- Mapping: Happy green, Tired gray, Sleeping baby blue, Hungry yellow, Feverish red, Scared dark purple, Worried amber.
- Verification: JS syntax check passed; dashboard and updated assets return HTTP 200; Compose stack remains running.

### Date: 2026-12-16 — Synthetic metric reaction check
- Exercised the dashboard with isolated synthetic fixtures for Happy, Tired/CPU 88%, Hungry/5% free disk, Feverish/90°C, Scared/synthetic Guard event, Worried/memory 95%, and Sleeping/30 low-CPU samples.
- The frontend rendered each expected mood and marked the samples as synthetic. JavaScript syntax check passed.
- Removed the temporary Nginx test container and fixture directory; confirmed port 8081 closed and the normal app on port 8080 returned HTTP 200. No actual resource stress or temperature manipulation was performed.


### Date: 2026-12-20 - Test scripts, requirements review, measured thresholds
- Tool: Claude (Anthropic)
- What we asked: What `test-mood.ps1` does; whether the test cases are real or simulated; a script with real test cases for every mood; a comparison of the project against the course brief; fill in what could be completed.
- What AI suggested / produced: explained that only the CPU case creates real load while the others overlay simulated values in the dashboard; wrote `scripts/test-real-moods.ps1`; listed the missing deliverables; computed baseline and stress statistics from our own `history.csv` (`evidence/stress-diary/analysis-windows-host.md`); proposed the `measured` threshold profile; added ASCII faces for the seven moods; filled DESIGN.md sections A, B, D, E and `config/THRESHOLD_PROFILES.md`.
- What we kept: TBD - the team must review and record it.
- What we changed: TBD.
- How we verified it: the AI only syntax-checked `test-real-moods.ps1` (PowerShell parser) and `app.js` (`node --check`) on Linux. **It was not run on Windows.** Thresholds come from one laptop's log; memory, disk and a true idle period are not yet measured.
- Team member who reviewed/understands it: TBD
