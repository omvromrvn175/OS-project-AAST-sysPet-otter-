# Project State — SysPet Otter

**Last updated:** 2026-12-16  
**Status:** The all-container stack is running on this laptop from `codex/otter-full-stack`; dashboard and report HTTP endpoints respond. Browser appearance is not yet reviewed. The WSL-native mode needs Docker's Ubuntu integration enabled.

## Verified facts and historical baseline

The following 2026-12-15 WSL notes describe the earlier failure state. The user later reported that the fresh Ubuntu OOBE completed; see the 2026-12-16 checkpoint below for the current handoff.
- The user supplied the official 7-page AAST `Project12_SysPet.pdf`.
- The supplied GitHub URL was opened on 2026-12-15. GitHub displayed: **“This repository is empty.”**
- The starter-kit ZIP was extracted into the workspace root. The workspace is now an initialized local Git repository on `main`, with `origin` set to the supplied GitHub URL. No commit has been created and nothing has been pushed.
- The official PDF has 7 pages and was visually reviewed page by page. It confirms: 3–4 team members; four parts; seven moods; at least 3 Compose services; CSV/JSON Lines history; evidence requirements; 15 meaningful commits over at least 3 weeks; and Week 14 deadline.
- At the initial 2026-12-15 review, the starter package had no implementation code. The first code was added on 2026-12-16; see the implementation checkpoint below.
- Windows is Windows 11 Pro, build 26200. Git 2.56.0 and VS Code 1.147.0 are available.
- The device identifies as an Acer Aspire A715-76G with 15.7 GiB RAM. Windows WMI previously returned `VirtualizationFirmwareEnabled=False`, `VMMonitorModeExtensions=False`, and `SecondLevelAddressTranslationExtensions=False`; the user's later output confirms WSL 3.0.5 with kernel 6.18.58.1 and a registered version-2 distro. Recheck firmware/feature state only if WSL2 still fails after repairing the distro; the WMI values alone did not explain this startup error.
- The user's screenshot shows `Ubuntu-24.04` registered as `Stopped`, version `2`, with WSL default version `2`. `wsl --version` reports WSL 3.0.5 and kernel 6.18.58.1. The `WSL1 is not supported` warning is not relevant to this WSL2 distro.
- The original incomplete Ubuntu registration had a small VHDX and a non-destructive export showed only a minimal WSL skeleton, without a normal Ubuntu root filesystem or user files.
- After the user explicitly approved replacement, the old incomplete distro was unregistered. `wsl --install --web-download --no-launch -d Ubuntu-24.04` then reported `Distribution successfully installed`. The new registration is WSL version 2 and its `ext4.vhdx` is 717,225,984 bytes.
- Starting the new distro with `wsl -d Ubuntu-24.04 --exec /bin/true` now fails earlier with `The distribution failed to start. Error code: 6, failure step: 2; Wsl/Service/CreateInstance/E_FAIL` (exit -1). This is distinct from the previous incomplete-rootfs error.
- Current Windows checks show `vmcompute` and `hns` services running. WMI reports `HypervisorPresent=True` but `VirtualizationFirmwareEnabled=False`, `VMMonitorModeExtensions=False`, and `SLAT=False`; these conflicting signals mean Windows firmware/virtualization prerequisites still need checking. Optional-feature inspection requires elevation, which this session cannot obtain.
- Querying Windows optional-feature states requires elevation. This session's command approval policy rejected elevated command requests, so I cannot enable Windows optional features from this shell.
- The official VS Code Remote - WSL extension v1.104.7 was installed successfully.
- Docker Desktop 4.103.0 installed in per-user mode from Docker's official download. The installer Authenticode signature was `Valid` and signed by Docker Inc.; the install log says `Installation succeeded`. Docker CLI reports 29.10.2 and Compose reports v5.8.1. The app has not been launched, so no Docker Subscription Service Agreement was accepted. The install window remains open; desktop control review rejected interaction with that installer window.
- `winget list` separately asked to accept Microsoft Store source terms and disclose the machine's two-letter region; neither was accepted. Docker Desktop was installed using Docker's direct official installer instead.
- At the initial review, the local repository had no existing history or code. The starter-kit documentation contained a second, inconsistent GitHub URL spelling; `origin` uses the exact URL supplied directly by the user.
- The project creature requested by the user is an otter.
- The user intends to build and integrate the whole project on one laptop, then divide module folders among teammates for pushing/reviewing.
- At initial review, this was a planning-only starter. The current modules and deployment are described in the later implementation checkpoint and remain runtime-unverified.

## Still needs team or user input
- Team member names and actual module owners.
- Whether the team has registered the otter name and sketch with the TA.
- Docker Desktop first launch and acceptance of its Subscription Service Agreement (user action).
- Whether WSL VM measurements satisfy the course's host-metric requirement, or whether a separate Linux host is expected.
- Team-selected thresholds, sample interval, log schema final approval, and otter personality copy.
- Stress-diary measurements, Guard demonstration observations, bug stories, decision records, and screenshots.

## Next steps
1. Open `http://localhost:8080` to review the live dashboard; the all-container stack is detached and running.
2. If WSL VM metrics are preferred, enable Ubuntu under Docker Desktop **Settings → Resources → WSL Integration**, Apply & Restart, then run `bash scripts/start-wsl-host.sh` from the project folder in Ubuntu.
3. Confirm team members, owners, mascot registration, and starter design choices in `DESIGN.md`.
4. Record real baseline and stress-diary measurements, then replace provisional thresholds.
5. Review the VM fallback with course staff and confirm whether WSL VM scope meets the course's host-metric requirement.
6. Create teammate branches and reviewed PRs from this integrated branch. Preserve meaningful commit history and do not fabricate evidence or dates.

## Current setup plan

Ubuntu first-run setup is user-reported as completed. Docker Desktop Engine is running. The all-container Compose demo is detached on port 8080 and has returned live measurement rows. The separate WSL-native mode needs Ubuntu integration enabled in Docker Desktop. Source code is modular on `codex/otter-full-stack`; browser appearance and team evidence still need review.

## 2026-12-15 session checkpoint

- **Verified:** package contents extracted; core docs, all module READMEs, and the 7-page official PDF reviewed; GitHub page showed empty repository; local Git initialized on `main`; remote configured; Windows/Git/VS Code versions checked; VS Code Remote - WSL extension v1.104.7 installed; memory 15.7 GiB; Docker Desktop 4.103.0 installed per user and signed by Docker Inc.; CLI 29.10.2 and Compose v5.8.1 run. User output confirms WSL 3.0.5/kernel 6.18.58.1 and Ubuntu-24.04 registered as WSL2.
- **Not done:** no code, no commit, no push, no threshold choices, no synthetic or real evidence, no working Ubuntu shell, no Docker daemon start.
- **Commands and outcomes:** user approved removal of the blank distro; `wsl --unregister Ubuntu-24.04` succeeded; web-download reinstall reported success; `wsl -l -v` lists Ubuntu-24.04 as version 2; new VHDX is 717,225,984 bytes; `/bin/true` launch fails with error 6, failure step 2, `Wsl/Service/CreateInstance/E_FAIL`; `vmcompute` and `hns` are running; firmware virtualization WMI flags remain false while `HypervisorPresent=True`; Docker CLI 29.10.2 and Compose v5.8.1 remain installed.
- **Next exact step:** resolve WSL2 VM creation by enabling/verifying Intel virtualization in BIOS and Windows optional features using administrator access, then start Ubuntu and complete its first-run account setup privately. Docker Desktop first launch still needs the user's agreement acceptance.
- **AI log:** this session's review and environment findings are recorded in `AI_LOG.md`.

## 2026-12-15 WSL follow-up

- The fresh `Ubuntu-24.04` distro remains registered as WSL2 and stopped. WSL runtime reports 3.0.5.0 / kernel 6.18.58.1-1; default WSL version is 2. The WSL1 unsupported message does not apply to this distro.
- A new `wsl` attempt displays `Catastrophic failure / Wsl/Service/E_UNEXPECTED`.
- Rechecked Windows processor flags: `VirtualizationFirmwareEnabled=False`, `VMMonitorModeExtensions=False`, `SLAT=False`. This is the main verified prerequisite gap for the WSL2 VM startup. Do not reinstall Ubuntu again; the next action is to enable/check firmware virtualization and Virtual Machine Platform/WSL Windows features, then restart and retry.
- `wsl --shutdown` did not clear the error. No `.wslconfig` exists. WSL is 3.0.5.0 / kernel 6.18.58.1-1; `docker-desktop` is now also registered as WSL2. Windows optional-feature state cannot be read here: DISM returns error 740 (elevation required). A Microsoft WSL report documents the same 3.0.5/kernel E_UNEXPECTED symptom; if host prerequisites are confirmed enabled and the clean distro still fails, collect WSL diagnostics instead of reinstalling Ubuntu again.
- No new distro reset or destructive action was taken. No Docker daemon was started and no Docker agreement was accepted.

## Update protocol
After each meaningful work session, update this file. Use explicit statuses:
- `Not started`
- `In progress`
- `Implemented`
- `Tested`
- `Demonstrated`
- `Evidence collected`

Never mark a feature `Tested` or `Demonstrated` without actual output or observation.

## 2026-12-16 implementation checkpoint

- **User-reported environment update:** After removing/reinstalling WSL and Ubuntu, Ubuntu initially displayed `Waiting for OOBE command to complete`. The user reported that the retry worked and then confirmed completing first-run account setup. A working shell is therefore user-reported, not independently verified by this workspace session.
- **Repository:** The exact supplied GitHub URL was opened again on 2026-12-16 and GitHub still showed an empty repository. The local `origin` is the matching `...sysPet-otter-` URL. No commit or push has been made.
- **Branch:** Created local `codex/otter-full-stack`; all implementation changes remain uncommitted on this branch.
- **Implemented in files:** Bash collector with CPU/memory/disk/network/load/temp and runnable-process fallback; CSV history and JSONL threshold alerts; AWK trend predictor; two read-only Guard Dog checks; responsive plain HTML/CSS/JS dashboard with original animated SVG otter and seven expressions; last-hour report; four-service Compose setup with non-root/restricted services and persistent named volume.
- **Important scope limitation:** All-container Compose rows are labeled `docker-container`. The added WSL mode runs Collector/Brain/Guard natively and labels rows `wsl-vm`; those describe Ubuntu, not Windows-wide hardware. Container Guard checks inspect their own isolated namespace/files.
- **Provisional only:** Numeric thresholds, collection interval, mood priority, and the `cpu_runnable_processes` VM proxy are starter choices in config/design docs. They need team measurements and review. No team evidence has been generated.
- **At this checkpoint:** Docker build/start and browser review had not yet been performed. See the later live-run checkpoint for current service state and endpoint results.
- **Next step at this checkpoint:** Start Docker Desktop and try WSL-native mode. Superseded by the later live-run checkpoint.

## 2026-12-16 live run checkpoint

- Docker Desktop was launched visibly; Docker Engine reported server version `29.10.2`.
- The WSL-native startup attempt stopped with Docker's message that the `docker` command is unavailable in Ubuntu and WSL integration must be enabled. Its launcher exited; no WSL-native web service remained running.
- To deliver a working link immediately, `docker compose up --build` was started from the Windows project folder. Docker pulled the unprivileged Nginx image, built the three module images, and started `collector`, `brain`, `guard`, and `web`; `docker compose ps` showed all four `Up` and web bound at `127.0.0.1:8080`.
- HTTP checks: `/` returned 200, `/report.html` returned 200, `/data/history.csv` returned 200 with five measurements at check time. Latest observed row was container-scoped and contained CPU 0.08%, memory 11.60%, free disk 94.76%, load 0.37, temperature unavailable, and runnable-process count 1. Values describe this container runtime and are not Windows-wide measurements.
- No browser visual review or automated tests were run. The all-container stack is running detached for the user.

## 2026-12-16 river atmosphere and theme checkpoint

- **Implemented:** Added a layered forest and river ambience to the dashboard and report: gently swaying pines, drifting mist, flowing water highlights, sun/moon lighting, and fireflies in the night palette. Added a keyboard-accessible light/dark toggle to both pages; the preference is saved in local storage, with the system preference used on first visit. The ambient animations honor reduced-motion settings.
- **Files:** `web/css/river-themes.css`, `web/index.html`, `web/report.html`, `web/js/app.js`, and `web/README.md`.
- **Status:** Implemented. Verified `/`, `/report.html`, `/css/river-themes.css`, and `/js/app.js` each return HTTP 200 from the running Compose stack. No tests or browser visual review were run.

## 2026-12-16 original 3D otter model checkpoint

- **Correction:** The user clarified that the supplied picture is a visual reference, not an asset to place on the website. The copied portrait has been removed from `web/`.
- **Implemented:** Built an original procedural Three.js otter model inspired by the reference: seated body, ears, detailed eyes and catchlights, muzzle, paws, curled tail, whiskers, and procedural fur textures. The model gently bobs, blinks, and reacts to the current mood. The existing seven SVG mood tiles remain. Three.js is bundled locally with its MIT license, so the website needs no build step or CDN.
- **Files:** `web/js/otter-3d.js`, `web/js/vendor/three.module.js`, `web/js/vendor/three.core.js`, `web/js/vendor/THREE-LICENSE.txt`, `web/index.html`, `web/css/river-themes.css`, and `web/js/app.js`.
- **Status:** Implemented; the Three.js modules return HTTP 200. No automated tests run.

## 2026-12-16 otter polish and mood preview

- **Implemented:** Replaced the separate body/head ellipsoids with one smoothly profiled body/head mesh; added procedural fur-color/bump textures, warmer fill lighting, a grounded shadow, and cleaner sleeping eyelids. Removed the spiky instanced-fur look. Added a mood-preview selector for all seven expressions; it labels the preview and leaves live measurements untouched. Returning to **Live** restores metric-driven behavior.
- **How live moods are selected:** Scared = recent Guard event; Feverish = CPU temperature at/above 85°C or configured runnable-process proxy at/above 6; Hungry = free disk at/below 10%; Tired = CPU at/above 80%; Worried = memory at/above 90% or Brain prediction; Sleeping = CPU below 5% for five minutes; otherwise Happy. Thresholds remain provisional and Docker Compose scope describes its Linux environment.
- **Status:** Implemented; no automated tests run. Final visual review remains pending.

- **Runtime fix:** Added Three.js r180 companion module `three.core.js`; its missing 404 previously prevented the pet from rendering. The companion now returns HTTP 200. JavaScript syntax has been checked.

- **Distinct 3D actions:** Happy waves; Tired yawns and rubs an eye; Hungry alternates paw-to-mouth/belly motions; Feverish wipes its brow with a sweat drop and pants; Scared recoils and raises its paws; Worried fidgets and glances around; Sleeping breathes slowly with closed eyes and floating Zs.

## 2026-12-16 mood color themes

- **Implemented:** Added distinct status palettes to the pet stage, animated water, sparkles, pet-card border, and mood badge. Happy is green, tired gray, sleeping baby blue, hungry yellow, feverish red, scared dark purple, and worried amber. Dark mode uses coordinated darker shades.
- **Verification:** `app.js` syntax check passed; `/`, the mood-theme stylesheet, and app script return HTTP 200. Compose services remain up.

## 2026-12-16 synthetic metric reaction check

- **Purpose:** Verify that the dashboard maps incoming metrics/events to the expected mood without generating real hardware load.
- **Method:** Ran the real frontend against an isolated temporary Nginx server on `localhost:8081`, with separate synthetic CSV/JSON fixtures selected by test case. Exercised Happy, Tired (CPU 88%), Hungry (5% free disk), Feverish (90°C), Scared (synthetic Guard event), Worried (memory 95%), and Sleeping (30 low-CPU samples). The UI identified the source as synthetic test data.
- **Results:** All seven moods and the synthetic alert were observed in the dashboard. `node --check web/js/app.js` passed. The regular project stack on `localhost:8080` continued returning HTTP 200.
- **Cleanup:** Removed the temporary test container and its isolated fixture directory. Port 8081 is closed; the project's Compose services and real metric history were left intact. No real CPU stress, memory allocation, disk filling, or temperature manipulation was performed.
