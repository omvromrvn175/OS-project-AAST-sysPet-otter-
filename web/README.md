# Face / Web Module

**Branch suggestion:** `face`  
**Owner:** TBD  
**Status:** Implemented; browser demonstration pending.

## Purpose
Show an original, gently animated otter whose seven expressions follow shared metrics, alert, security-event, and Brain data.

## Files
- `index.html` — live dashboard and original inline SVG artwork for the mood gallery.
- `css/styles.css`, `css/expressions.css`, `css/river-themes.css` — responsive layout, otter expressions, animated river/forest atmosphere, and light/dark themes.
- `js/app.js` — file readers, stale-data handling, deterministic mood priority, alerts, report rendering, and saved theme switching.
- `js/otter-3d.js` — original procedural Three.js otter model, fur details, facial features, and gentle animation.
- `js/vendor/three.module.js` and `js/vendor/three.core.js` — locally bundled Three.js ES modules (MIT); no build step or CDN required.
- `js/vendor/THREE-LICENSE.txt` — Three.js license notice.
- `report.html` — styled last-hour HTML report with downloadable standalone snapshot.
- `nginx.conf` — read-only data/config routes for Compose.

## Inputs
Reads `/data/history.csv`, JSON-lines `/data/alerts.log`, `/data/security_events.jsonl`, `/data/prediction.json`, and `/config/settings.json` from same-origin Nginx routes. Missing files or measurements remain waiting/N/A; numbers are never fabricated.

## Moods and priority
Scared (recent security event) → Feverish (temperature or configured VM activity proxy) → Hungry (low free disk) → Tired (high CPU) → Worried (Brain prediction or high memory) → Sleeping (sustained low CPU for the configured time) → Happy. Each mood has its own SVG face and otter sentence. Security events affect mood for five minutes while remaining in alert history.

## Previewing moods
Use the **Live** selector in the pet card to preview any of the seven moods. A preview changes only the otter display; it does not change metric values, create alerts, or pretend that the laptop is in danger. Choose **Live** again to return to readings.

Each mood also recolors the pet stage, water, highlight, border, and status badge: happy green, tired gray, sleeping sky blue, hungry yellow, feverish red, scared dark purple, and worried amber. The same mood colors have darker versions in dark mode.

For live thresholds, the starter settings are CPU ≥80% (Tired), memory ≥90% (Worried), free disk ≤10% (Hungry), CPU temperature ≥85°C or the configured runnable-process proxy ≥6 (Feverish), and a recent Guard security event (Scared). Sleeping needs CPU below 5% for five minutes. These defaults are provisional. Temperature may be unavailable, and Compose mode reports the Linux environment visible to Docker rather than a complete Windows-wide view.

## Scope and run
The app binds to `http://localhost:8080` and labels each sample's scope. The all-container Compose mode reads the collector container's Linux view; the WSL-host mode reads metrics from the Ubuntu WSL VM and serves the page from an unprivileged Nginx container. Neither represents all Windows hardware. From the project root, use `bash scripts/start-wsl-host.sh` for native WSL VM mode, or `docker compose up --build` for the all-container mode. Open `/report.html` for the last-hour table. Only one mode can use port 8080 at a time.

## Accessibility
Responsive layout, text labels, non-color status cues, and `prefers-reduced-motion` support are included. The ambient scene animates trees, mist, water reflections, and fireflies; the header theme button switches between daylight and moonlit palettes and remembers the choice in local storage. The main mascot is an original 3D model built from a unified sculpted body mesh, procedural fur texture, expressive eyes, and animated limbs, inspired by the user's reference image. The small mood gallery keeps the lightweight SVG expression set.

## Handoff checklist
- [ ] Assign an owner and review every sentence/art expression.
- [ ] Browser-demonstrate all seven moods using real project data.
- [ ] Check no-data, stale, unavailable sensor, alert, and report behavior.
- [ ] Capture genuine project screenshots; do not use generated metric data as evidence.
