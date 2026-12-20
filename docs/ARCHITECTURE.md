# Architecture — SysPet Otter

## 1. Design principle

Four independently owned modules, one shared data contract, one integrated application. The full system is developed on one laptop. Each module remains portable enough to hand to a teammate later.

## 2. High-level data flow

```text
Linux host interfaces and commands
  /proc, /sys, df, free, ss, uptime, sensors
             |
             v
      [Collector / Senses]
             |
      metrics history (CSV)
             |
       +-----+--------------------+
       |                          |
       v                          v
 [Brain / prediction]      [Guard Dog / checks]
       |                          |
 prediction.json             security_events.jsonl
       |                          |
       +-------------+------------+
                     |
                     v
             [Mood / shared rules]
                     |
                     v
              [Web / Otter Face]
          live metrics, face, alerts
                     |
                     v
             [Last-hour report]
```

## 3. Module responsibilities

### Collector
Owns reading metrics, normalization, timestamping, writing history, and threshold alerts. It must not own the web UI or prediction algorithm.

### Brain
Reads the documented history format, calculates a baseline/trend, and writes a prediction with a timestamp, predicted condition, confidence/strength explanation if supportable, and human-readable reason. It must not rewrite collector history.

### Guard Dog
Runs defensive read-only checks and appends security events. It must not kill processes, modify system configuration, or inspect machines without authorization.

### Web / Face
Reads the shared data outputs, selects/displays the current mood, renders the otter's seven expressions, shows live values and the last five alerts, and generates the last-hour report. It must not fabricate metrics when a source is unavailable.

## 4. Docker and metric scope

The course requires at least `collector`, `brain`, and `web` Compose services. Guard can be a fourth service or an explicitly integrated process, with the decision recorded.

Important: a container's `/proc`, network namespace, and filesystem view may describe the container rather than the physical host. The all-container Compose implementation stamps rows `docker-container`, and the web UI repeats that scope. `scripts/start-wsl-host.sh` runs Collector, Brain, and Guard natively in Ubuntu and serves the web page from an unprivileged Nginx container; it stamps rows `wsl-vm`. Those readings describe Ubuntu, not Windows-wide host data. Do not use broad privileged mode or mount the host root filesystem just to make a demo work.

Compose defines four restricted services (`collector`, `brain`, `guard`, `web`). The first three run as UID 10001, with read-only container filesystems, dropped Linux capabilities, no network access, and only the named shared data volume writable. The web service is unprivileged and binds only to Windows loopback port 8080.

WSL and VMs may expose different sensors and host interfaces. Mark unsupported metrics as unavailable and use the course-approved extra metric for a VM when CPU temperature cannot be read.

## 5. Integration rules
- Modules communicate through files/contracts in `shared/`, not undocumented private paths.
- All persistent data locations are configurable.
- Use UTC ISO-8601 timestamps in machine-readable records; display local time in the UI if desired.
- Write files atomically where practical so the web page does not read half-written JSON.
- Handle missing, stale, and malformed data gracefully.
- Keep sample fixtures separate from real evidence.
- Keep logs and evidence out of the container image; mount persistent storage explicitly.

## 6. Mood resolution

All seven moods must exist. Define a documented priority order because multiple conditions may be true simultaneously. Suggested starting priority for discussion (team must approve and document): Scared → Feverish → Hungry → Tired → Worried → Sleeping → Happy. This is a design proposal, not a threshold or rule mandated by the brief. Confirm how Sleeping interacts with warnings so that an idle machine is not shown as sleeping while a security event is active.

## 7. Quality attributes
- Beginner-readable and explainable.
- Modular and testable.
- Safe by default.
- Resilient to unavailable metrics.
- Clear provenance for every displayed value.
- Reproducible setup on a clean supported machine.
