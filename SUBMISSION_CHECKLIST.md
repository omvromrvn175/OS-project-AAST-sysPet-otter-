# Submission checklist (from Project12_SysPet.pdf)

Done in this package: four parts (collector, brain, web, guard) in Compose with read-only containers, dashboard with face, live numbers and alerts, last-hour report, brain prediction with a reason, two guard checks, ASCII face + sentence for seven moods, measured threshold profile, DESIGN.md sections A/B/D/E, real-test script, AI_LOG entry.

## Only the team can do these (not fabricated here)
- [ ] **Register the otter name + sketch with your TA** (first come, first served). Fill DESIGN.md section C.
- [ ] **Owners:** names in the README ownership table and DESIGN.md module-owners table. Each member owns at least one part.
- [ ] **Faces:** each member draws at least one of the seven faces; record who drew which in DESIGN.md. Replace the starter ASCII faces in `web/js/app.js` (`MOODS`).
- [ ] **Stress diary, every member:** CPU, Disk, Memory experiments with commands, times, a screenshot with username + hostname visible, and matching history lines. Use `evidence/stress-diary/MEMBER_TEMPLATE.md`. Ask the TA whether Windows-host measurements are accepted or whether Ubuntu/WSL/VM is required.
- [ ] **Measure what is missing:** memory (reach 80%), disk, a true idle period. Then update DESIGN.md section B and set `thresholds_are_provisional` to false.
- [ ] **3 bug stories** with the real error screenshot (`evidence/bug-stories.md`). Do not invent them - use real errors you hit (for example the missing `three.core.js`, noted in AI_LOG.md).
- [ ] **Decision log** in your own words for collector log format, thresholds, personality, extra metric, report style (`evidence/decisions.md`).
- [ ] **Git:** one repo shared with the TA; branches `senses`, `face`, `brain`, `guard-dog`; each merged into `main` by a pull request reviewed by another member; at least 15 meaningful commits over at least 3 weeks. A single big commit at the end loses the Git marks.
- [ ] **AI_LOG.md:** fill the TBD fields of the entries; log every other AI use honestly.
- [ ] **Clean-machine test:** `docker compose up --build` on a machine that has never run the project (README explains the two start options).
- [ ] **Run `scripts/test-real-moods.ps1 -Case All`** on Windows and fix whatever it reports (it was only syntax-checked).
- [ ] **Report:** add one small chart if you can (a table already exists).
- [ ] **Prepare for the discussion (13/20 marks):** be able to explain every line and change something small live (a threshold, the log interval, a new mood, an alert on a new metric). Code you cannot explain scores zero.

Deadline: Week 14. After it the project is graded zero.
