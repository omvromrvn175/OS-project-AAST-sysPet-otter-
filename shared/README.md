# Shared Contracts and Configuration

This folder contains interfaces used by multiple modules. Keep shared schemas in `../docs/DATA_CONTRACT.md` and non-secret defaults in `../config/`.

## Responsibilities
- Maintain the approved metrics, alerts, security-event, and prediction schemas.
- Keep test fixtures clearly labeled as synthetic test data.
- Version schema changes and update all affected modules in one reviewed PR.
- Avoid module-private implementation details here.

See `../docs/DATA_CONTRACT.md`. The starter schema is implemented, but the team should review and freeze it before splitting work.
