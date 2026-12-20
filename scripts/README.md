# Project Helper Scripts

Place cross-module developer helpers here, such as local startup, health checks, fixture generation, and demo reset scripts.

## Current helpers
- `start-project.sh` builds and runs the Compose stack in the foreground. It requires Docker Desktop to be running; it does not create fake sample metrics.
- `start-wsl-host.sh` runs Collector, Brain, and Guard as the Ubuntu user and serves the UI from an unprivileged container. Its measurements are scoped to the WSL VM. Press `Ctrl+C` in its terminal to stop the native loops and web container.
- `stop-project.sh` runs `docker compose down` and preserves the named history volume.

Keep module-specific scripts inside their module. Clearly label any synthetic fixture generator so its output is never confused with real evidence. Document destructive effects before adding any cleanup/reset helper. There is no data-clearing helper; `docker compose down -v` permanently removes the named runtime data volume.

## Windows test scripts
- `test-mood.ps1 -Case <CPU|Memory|Disk|Temperature|Scared|Sleeping|Happy|Network|All|Reset>` - only **CPU** creates real load; the other cases overlay simulated values on the dashboard (a "TEST MODE" banner is shown, nothing is written to the history). Use it to check the dashboard's mood rules.
- `test-real-moods.ps1 -Case <CPU|Memory|Disk|Feverish|Sleeping|Scared|Happy|All>` - **real** tests: it creates real load or a real failed-sign-in event, waits for the collector to record it, then prints PASS/FAIL against `config/settings.json`. Scared needs the collector window to run as Administrator. Disk needs `-UseTemporaryThreshold` unless a safe real fill is possible. Not run on a Windows machine by its author - run it and fix anything it reports.
- `test-live-metrics.ps1`, `test-real-cpu.ps1`, `test-scared.ps1` - older single-purpose helpers.
