# Development and Team Handoff Workflow

## Build together, split later

The whole integrated project stays on the main laptop during development. Modularity is achieved through folder boundaries and stable contracts, not by maintaining four disconnected projects.

## Branch model
- `main`: integrated, reviewed, demo-ready code.
- `senses`: collector module.
- `face`: web/otter UI.
- `brain`: prediction module.
- `guard-dog`: defensive security checks.

Each contributor works in the relevant branch and opens a pull request to `main`. Another team member reviews it. Never fabricate review activity or commits.

## Ownership boundaries

| Module | Owns | Must not own |
|---|---|---|
| `collector/` | Reading metrics, history, collector alerts | UI rendering, prediction |
| `web/` | Otter visuals, browser behavior, report | Reading privileged host files directly |
| `brain/` | Baseline and forecast | Collecting raw host metrics |
| `guard/` | Defensive checks and security event log | Killing processes or changing host security settings |
| `shared/` | Schemas, common config, fixtures | Private module implementation |

## Module handoff package
When a module is assigned to a teammate, share:
1. The complete module folder.
2. Required files from `shared/` and relevant `config/` defaults.
3. The module README and this workflow.
4. Any test fixture needed to run the module.
5. A clear issue/task with expected behavior and acceptance criteria.

Do not share secrets, private host logs, or another member's evidence.

## Pull request checklist
- [ ] Scope is limited to the module or agreed shared contract.
- [ ] README and comments updated.
- [ ] Tests run and actual output included.
- [ ] No secrets or personal logs committed.
- [ ] No unrelated files changed.
- [ ] Data contract remains compatible, or all affected modules updated.
- [ ] Another member reviewed it.
- [ ] Integration tested before merge.

## Integration sequence
1. Agree/freeze `shared/` contracts.
2. Collector writes real history and alerts.
3. Web reads history and renders the pet.
4. Brain reads history and writes prediction.
5. Guard writes security events.
6. Web/mood resolver consumes prediction and security events.
7. Compose starts all required services.
8. Report, evidence, and demo are validated.

## Useful commands

```bash
git status
git switch -c senses
git add collector/
git commit -m "Add CPU and memory collection"
git push -u origin senses
```

Use meaningful messages that describe actual changes. The example commit message is illustrative; only use it if that change really happened.
