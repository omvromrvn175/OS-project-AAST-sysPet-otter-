# Guard Dog / Defensive Checks Module

**Branch suggestion:** `guard-dog`  
**Owner:** TBD  
**Status:** Implemented; runtime verification pending.

## Purpose
Perform two read-only checks and append security events for the otter: visible listening-socket changes and watched-file hash changes.

## Files
- `scripts/check_listeners.sh` — records a baseline and detects a changed listener set.
- `scripts/check_file_integrity.sh` — records/checks SHA-256 hashes for configured readable files.
- `scripts/guard_loop.sh` — repeats checks on the configured interval.
- `Dockerfile` — Alpine image with `iproute2`, running as UID 10001.

## Inputs and outputs
- Reads `ss -lntu` output and configured `$GUARD_WATCH_PATHS` (default `/etc/passwd /etc/group`). No file contents are copied into event logs.
- Writes baselines and appends `/data/security_events.jsonl` using the shared schema.
- In Compose, checks are confined to the Guard container's network namespace and files, not the Windows host. State this scope in the demo.
- Baselines are created on first run; changes after that produce warning events. Review a baseline before using this check as evidence.

## Safety and limitations
The checks are read-only, need no root, and do not kill processes or alter settings. The Compose container has no network and sees only its own listeners. To inspect a host, run only on a machine the team owns and explicitly configure paths/log sources; do not mount broad host paths into the container.

## Run
From the repository root, `docker compose up --build guard` starts the checks. `docker compose logs -f guard` shows runtime errors.

## Handoff checklist
- [ ] Assign an owner and confirm the authorized scope.
- [ ] Review saved baselines and document expected listeners/files.
- [ ] Demonstrate both checks with safe, controlled changes on a team-owned test machine.
- [ ] Run the module checks and record actual output before marking it tested.
