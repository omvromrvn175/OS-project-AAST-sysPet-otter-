# Brain / Prediction Module

**Branch suggestion:** `brain`  
**Owner:** TBD  
**Status:** Implemented; runtime verification pending.

## Purpose
Compare the latest three valid samples with the preceding three and publish a transparent 30-minute trend prediction.

## Files
- `scripts/predict_once.sh` — reads history and atomically writes `prediction.json`.
- `scripts/predict_loop.sh` — refreshes the prediction on a configurable interval.
- `Dockerfile` — small Alpine image running as UID 10001.

## Inputs and outputs
- Reads `/data/history.csv` using the shared CSV contract.
- Writes `/data/prediction.json`; output includes method, sample count, signal, and an evidence-based reason.
- Fewer than six valid samples or stale data produces `predicted_mood: unknown`.

## Method and limits
The latest three-sample average is compared to the preceding three-sample average. A rising CPU, memory, or falling free-disk trend near its configured threshold can predict a likely mood. This is an explainable heuristic, not trained machine learning; it makes no accuracy or confidence claim. Thresholds remain provisional until the team uses its own diary.

## Run
From the repository root, `docker compose up --build brain` starts the service after the collector writes shared history. `docker compose logs -f brain` shows runtime errors.

## Handoff checklist
- [ ] Assign an owner and review the chosen method.
- [ ] Compare predictions against the team's collected stress diary.
- [ ] Explain what the heuristic can and cannot predict.
- [ ] Run the module checks and record actual output before marking it tested.
