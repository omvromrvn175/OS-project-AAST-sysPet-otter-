# Shared Configuration

Store non-secret settings here. `defaults.env` supplies Bash/Compose starting values; `settings.json` supplies matching browser values for mood and stale-data handling.

The included thresholds, interval, and VM fallback threshold are provisional examples so the first run has usable settings. Replace them with decisions based on the team's recorded stress diary and keep the env and JSON copies in sync.

Do not commit personal paths, credentials, tokens, private log content, or machine-specific secrets. Thresholds must be chosen from the team's real stress diary and recorded in `DESIGN.md`.
