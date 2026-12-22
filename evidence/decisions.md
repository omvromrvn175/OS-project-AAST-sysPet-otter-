# Decision Log – nubii

This document explains the main technical and design decisions made during the development of our project.

## Decision 1: Project Character

**Options:** Cat, robot, or otter.

**Our Choice:** Otter.

**Reason:** We wanted a friendly and unique character that could express different emotions through facial expressions, animations, and sounds.

## Decision 2: Main Programming Language

**Options:** Bash, Python, or Node.js.

**Our Choice:** Bash and AWK.

**Reason:** Bash is suitable for operating system tasks, system monitoring, file management, and automation. It also matches the concepts covered in our Operating Systems course.

## Decision 3: System Monitoring Environment

**Options:** Monitoring WSL or monitoring the Windows host.

**Our Choice:** Windows host monitoring using PowerShell through Bash.

**Reason:** WSL measurements were different from Windows Task Manager. We wanted nubii to react to the actual resources of the computer instead of only monitoring the virtual Linux environment.

## Decision 4: Data Storage Format

**Options:** CSV, JSON, or a database.

**Our Choice:** CSV.

**Reason:** CSV is lightweight, easy to read, and easy to process using Bash and AWK. It allows us to store historical measurements without requiring a database.

## Decision 5: Brain Prediction Method

**Options:** Moving average, linear regression, or machine learning.

**Our Choice:** Moving averages combined with trend analysis.

**Reason:** This method is simple, lightweight, and easy to explain. The brain compares two recent averages to estimate whether CPU, memory, or disk measurements may reach a warning threshold within the next 30 minutes.

## Decision 6: CPU Temperature Monitoring

**Options:** Linux hardware sensors, Windows system tools, or LibreHardwareMonitor.

**Our Choice:** LibreHardwareMonitor.

**Reason:** WSL could not directly access the physical CPU temperature sensors. LibreHardwareMonitor allowed us to collect the actual temperature from Windows.

We also provided Processor Queue Length as an alternative activity metric when temperature readings are unavailable.

## Decision 7: Security Monitoring

**Options:** Port monitoring, file integrity monitoring, or external security software.

**Our Choice:** Port monitoring and SHA-256 file integrity checks.

**Reason:** These methods allow us to detect new listening ports and unexpected file changes without installing a complex security system.

## Decision 8: Mood Thresholds

**Our Choice:**

| Metric | Threshold |
|---|---|
| CPU Usage | 60% |
| Memory Usage | 80% |
| Free Disk Space | 10% |
| CPU Temperature | 85°C |
| Processor Queue Length | 15 |
| Low CPU Activity | Below 20% |
| Sleeping Duration | 2 minutes |

**Reason:** We selected configurable starting thresholds to distinguish normal system activity from potential problems. These values can be adjusted based on actual stress-test results.

## Decision 9: Project Architecture

**Options:** Docker containers or direct execution using Bash.

**Our Choice:** Direct execution using Bash.

**Reason:** After the updated project instructions, we removed Docker. This reduced external dependencies and allowed us to start the project directly through WSL and VS Code.

## Decision 10: Dashboard and Report

**Options:** Terminal interface or web dashboard.

**Our Choice:** HTML, CSS, and JavaScript web dashboard.

**Reason:** A web dashboard provides a clear and interactive way to display live measurements, mood changes, security alerts, predictions, and the last-hour report.

## Decision 11: Mood Testing

**Options:** Real system stress, manual mood selection, or temporary threshold adjustment.

**Our Choice:** Real system stress tests and controlled threshold testing.

**Reason:** Temporary threshold adjustment allows us to test the actual conditional logic using real Windows measurements without overheating the CPU or filling the disk. The original thresholds are restored after testing.

## Decision 12: Mood Sounds

**Options:** Silent animations or different sounds for each mood.

**Our Choice:** A unique sound for each of the seven moods.

**Reason:** Sounds make the pet more interactive and help users notice mood changes without continuously watching the dashboard. This also implements an optional bonus feature.

## Conclusion

Our decisions focused on simplicity, real system monitoring, safe testing, low resource consumption, and a friendly user experience. We aimed to build a project that is easy to run, maintain, and explain.
