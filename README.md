# TasksViewer
A simple system statistics and processes viewer coded in Bash. 

![Screenshot](Screenshot.png)

## Features

* CPU Monitoring: This program shows the CPU usage percentage and shows a bar graph showing the current usage.
* RAM Tracking: Shows used vs. total memory in MB and percentage used.
* GPU Support: Automatically detects NVIDIA (using nvidia-smi) and AMD (using /sys/class/drm) GPUs to display GPU utilization and VRAM usage.
* System Overview: Tracks system uptime and 1, 5, and 15minute averages.
• Top Processes: Lists the top 5 CPU-consuming processes with PID, CPU%, RAM%, and command name.

## Prerequisites

This script is designed for Linux and uses:
* bash 4.0
* coreutils, procps -> top, ps, nproc
* lscpu
* tput/ncurses
* (IF you have a GPU) nvidia-smi for NVIDIA GPUs or pciutils / lspci, amdgpu, sysfs for AMD GPUs

## Installation 

1. Save the script:
Save the code to a file named ```tasksystemer.sh```.
2. Make it executable
```
chmod +x tasksystemer.sh
```
4. Run the monitor in terminal
```
./tasksystemer.sh
```

Note: fullscreen for proper alignment
