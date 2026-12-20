# Threshold test results

The Windows collector and Docker services ran together at `http://localhost:8083`. The served dashboard logic was checked against the served settings, history and active test cases.

| Case | Result | Input |
| --- | --- | --- |
| CPU | Tired | 50% measured CPU peak, threshold 35% |
| Memory | Worried | Simulated value above 80% |
| Disk | Hungry | Simulated free space below 10% |
| Temperature | Feverish | Simulated temperature above 65°C |
| Scared | Scared | Simulated security event |
| Sleeping | Sleeping | Simulated low CPU history |
| Happy | Happy | Simulated normal readings |
| Network | Happy | Simulated network rates, no mood threshold |

The test mode was cleared afterward. The Windows collector continued writing live samples and the dashboard and history endpoints returned HTTP 200. Browser visual verification timed out during this run.
