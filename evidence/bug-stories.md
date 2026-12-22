Bug Stories – nubii

During the development of nubii, we faced several technical problems related to system monitoring, mood testing, and hardware sensors. This document explains the problems, their causes, and how we handled them.
## Bug Story 1: CPU Temperature Unavailable

**Problem:**
The dashboard displayed "N/A" instead of the actual CPU temperature, which affected the Feverish mood.

**Initial Assumption:**
At first, we thought there was an error in the temperature collection code.

**Actual Cause:**
WSL could not directly access the physical CPU temperature sensors. Also, the LibreHardwareMonitor web server was not responding on port 8085.

**Solution:**
We used LibreHardwareMonitor to access the CPU temperature sensors on Windows. We configured the local web server and connected it to our Bash collector through PowerShell.

**Result:**
The problem was successfully resolved. The dashboard now displays the actual CPU temperature from Windows and uses it to determine the Feverish mood based on the configured threshold of 85°C.

**Lesson Learned:**
We learned how to access physical hardware sensors from Windows while using Bash through WSL. We also learned the importance of checking communication between different system components.
<img width="2048" height="1117" alt="image" src="https://github.com/user-attachments/assets/00f3c9a2-941b-46e5-a361-3bda5320581e" />



## Bug Story 2: Mood Testing Failure

**Problem:**
Some moods did not appear during testing, and the terminal displayed a "No such file or directory" error.

**Initial Assumption:**
We thought that the mood conditions or dashboard were not working correctly.

**Actual Cause:**
The testing commands depended on a backup configuration file called settings.backup.json, which had not been created. Also, testing some moods using their original thresholds was difficult without putting unnecessary stress on the computer.

**Solution:**
We created a Bash testing script called test-mood.sh. It temporarily changes the thresholds while keeping the actual Windows measurements unchanged. It is designed to restore the original thresholds after each test.

**Result:**
The testing method allows us to check the actual mood conditions, animations, and sounds without manually forcing a mood or putting unnecessary stress on the computer.

**Lesson Learned:**

Testing should be safe, controlled, and repeatable. Original configuration values should always be backed up before making temporary changes.
<img width="1003" height="427" alt="mood-testing-missing-backup" src="https://github.com/user-attachments/assets/8a3f7523-4b3a-4ca7-aa6c-8a17b640e17f" />


## Bug Story 3: WSL and Windows Reading Differences

**Problem:**
The CPU, memory, and disk readings displayed on the dashboard were different from the values displayed in Windows Task Manager.

**Initial Assumption:**
We thought that the collector was calculating incorrect values.

**Actual Cause:**
The collector was reading system information from WSL instead of the Windows host. WSL has its own Linux environment, resource usage, and virtual storage.

**Solution:**
We modified the collector to execute PowerShell commands through Bash. This allows the project to collect actual Windows system measurements while keeping Bash as the main scripting language.

**Result:**
The project was changed to monitor Windows resources instead of only monitoring the WSL environment, without requiring Docker, Python, or Node.js.

**Lesson Learned:**
The environment in which a monitoring script runs is important. We learned the difference between monitoring a virtual environment and monitoring the actual host operating system.

<img width="1407" height="616" alt="wsl-history-readings" src="https://github.com/user-attachments/assets/ed333f52-e271-4c39-b84f-6f4677f0c299" />

## After 
<img width="1263" height="693" alt="image" src="https://github.com/user-attachments/assets/bbe9fdab-a595-4afa-b539-bdf967c15360" />
