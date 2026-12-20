# Demo and Test Plan

## Automated / repeatable checks
- `bash -n` for every Bash script.
- Unit tests for CSV parsing, missing metrics, mood priority, trend calculation, and event parsing.
- Schema tests for JSON Lines and prediction output.
- `docker compose config` to validate Compose syntax.
- Clean startup test on a supported machine.
- Browser check for all seven moods, stale data, unavailable metrics, and last five alerts.
- Report test using a known time window and at least one chart or table.

## Live demo sequence (course discussion)
1. Run `docker compose up` and show all required services healthy.
2. Open the web page and explain the otter's current mood and live numbers.
3. Generate a controlled CPU load on the team's own machine and show the mood transition.
4. Show the matching history row and alert.
5. Show a brain prediction and its reason.
6. Demonstrate at least two Guard Dog checks and explain their safe/read-only behavior.
7. Open the last-hour report.

Only run stress commands on the team's own test machine. Monitor the machine and stop the test safely.

## Live-change practice
Practice small changes that the brief may ask for:
- Change the collection interval.
- Change a team-selected threshold.
- Add a new metric alert.
- Add a mood rule or adjust sleeping behavior.
- Change the sleep schedule to after midnight.

For each practice, identify the exact file, make the smallest edit, run a test, and demonstrate the result.

## Explain-a-line preparation
Every member should be able to explain:
- how CPU usage is calculated (including sampling interval);
- how memory and free disk are calculated;
- why load average is not the same as CPU percentage;
- how timestamps and CSV escaping work;
- how mood priority is resolved;
- how the brain's baseline/trend is calculated;
- what each Guard Dog check observes and its limitations;
- why containers may see container metrics instead of host metrics;
- how the web page detects stale or missing data.
