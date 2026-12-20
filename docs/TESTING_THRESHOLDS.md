> The active profile is now `measured` (CPU >= 60%, Feverish queue >= 15, Sleeping CPU < 20% for 2 min). The values below describe the older **test** profile, kept in `config/settings.test.json`. See `config/THRESHOLD_PROFILES.md`.

# Windows live testing thresholds

Temporary demonstration settings shared by the dashboard, Brain, and Windows host collector:

- CPU >= 45%: Tired
- Memory >= 78%: Worried
- Free disk <= 70%: Hungry
- Windows Processor Queue Length >= 1: Feverish fallback when CPU temperature is unavailable
- Windows Security events 4625 (failed sign-in) or 1102 (audit log cleared): Scared, when the current PowerShell session can read the Security log
- CPU < 15% for one sample (10 seconds): Sleeping during this short demonstration configuration

The Windows collector writes the processor queue length into the existing `cpu_runnable_processes` extra-metric column. This is a Windows activity proxy, not a temperature reading. The collector attempts to read the Windows Security log; run PowerShell as Administrator for access. `scripts/test-scared.ps1` writes an explicitly synthetic event to verify the dashboard only; it is not a real security incident.

These are temporary demonstration thresholds, not team-approved final thresholds. Restore the values chosen from the team's stress diary after the demonstration.
