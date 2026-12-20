# Synthetic metric demo

Use this during a presentation to show how the dashboard reacts to sample metrics without stressing the laptop.

## Start

From the repository root in the VS Code PowerShell terminal:

```powershell
.\scripts\demo-synthetic-metrics.ps1 -Action Start
```

Open `http://localhost:8081/?case=happy`. Change the `case` value in the address bar to one of these; the dashboard refreshes within five seconds:

| URL | Fake sample | Expected mood |
| --- | --- | --- |
| `http://localhost:8081/?case=happy` | CPU 20%, memory 45%, 80% disk free | Happy |
| `http://localhost:8081/?case=cpu` | CPU 88% | Tired |
| `http://localhost:8081/?case=memory` | Memory 95% | Worried |
| `http://localhost:8081/?case=disk` | 5% disk free | Hungry |
| `http://localhost:8081/?case=temperature` | Synthetic 90°C reading | Feverish |
| `http://localhost:8081/?case=scared` | Synthetic Guard event | Scared |
| `http://localhost:8081/?case=sleeping` | 30 samples at 2% CPU across five minutes | Sleeping |

The dashboard labels these as `synthetic-test`. The fixtures live in a temporary directory under `%TEMP%`; a small isolated Nginx container serves them on `127.0.0.1:8081`. The project's actual page and its real metric volume are not modified. The demo does not increase CPU or memory use intentionally, fill the disk, or change device temperature.

## Stop and delete the demo

Run this from the repository root:

```powershell
.\scripts\demo-synthetic-metrics.ps1 -Action Stop
```

This stops and removes only the named synthetic-demo container and its verified temporary fixture folder. The ordinary SysPet app on port 8080 remains separate.
