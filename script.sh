#!/bin/bash

trap "tput cnorm; echo ''; exit" INT TERM

echo "System monitor outline:"
echo "1. get the system usage values, stats etc."
echo "2. display on screen"
echo "3. clear screen"
echo "4. repeat these steps"

prev_cpu_value=""
prev_mem_value=""
prev_gpu_value=""

cpu_cores=$(nproc)
cpu_model=$(lscpu | grep "Model name:" | sed 's/Model name:[[:space:]]*//')

if command -v nvidia-smi &> /dev/null; then
    gpu_type="nvidia"
    gpu_model=$(nvidia-smi --query-gpu=name --format=csv,noheader | head -n 1)
elif [[ -f /sys/class/drm/card0/device/gpu_busy_percent ]]; then
    gpu_type="amd"
    gpu_model=$(lspci | grep -iE "vga|3d|display" | head -n 1 | sed 's/.*: //')
else
    gpu_type="none"
    gpu_model="Not detected"
fi

clear
tput civis

print_line() {
    printf "%s\033[K\n" "$1"
}

draw_bar() {
    local pct=${1%.*}
    local width=15

    [[ ! "$pct" =~ ^[0-9]+$ ]] && pct=0

    (( pct < 0 )) && pct=0
    (( pct > 100 )) && pct=100

    local filled=$(( pct * width / 100 ))
    local empty=$(( width - filled )) # check if it is only 0 and doesnt change
    local bar=""

    for(( i=0; i<filled; i++ )); do bar+="#"; done
    for(( i=0; i<empty; i++ )); do bar+="-"; done

    printf "[%s]" "$bar $bar"
}

while true; do
    tput cup 0 0

    print_line "▀█▀ █▀█ █▀▀ █ █ █▀▀ █ █ ▀█▀ █▀▀ █ █ █▀▀ █▀█"
    print_line " █  █▀█ ▀▀█ █▀▄ ▀▀█ █▄█  █  █▀  ███ █▀  █▀▄"
    print_line " ▀  ▀ ▀ ▀▀▀ ▀ ▀ ▀▀▀  ▀  ▀▀▀ ▀▀▀ ▀ ▀ ▀▀▀ ▀ ▀"

    # CPU information
    print_line "CPU STATS"
    top_output=$(top -bn1)
    cpu_line=$(echo "$top_output" | grep "%Cpu(s)")
    idle=$(echo "$cpu_line" | grep -oE "[0-9.]+ id" | grep -oE "[0-9.]+")

    # converting number to whole number by taking out ".".
    idle_cpu_value=${idle/./}
    # subtracting from 1000 to get value to be used as percentage
    raw_cpu_used_value=$((1000 - 10#$idle_cpu_value))
    cpu_used_value="$((raw_cpu_used_value / 10)).$((raw_cpu_used_value % 10))"
    #                        ^ whole number part      ^ point    ^ decimal part

    if [[ -z "$prev_cpu_value" ]]; then 
        arrow="..."
    elif [[ "$raw_cpu_used_value" -gt "$prev_cpu_value" ]]; then
        arrow="^"
    elif [[ "$raw_cpu_used_value" -lt "$prev_cpu_value" ]]; then
        arrow="v"
    else
        arrow="="
    fi

    print_line "Used CPU percent: ${cpu_used_value} % $(draw_bar "$cpu_used_value") (${arrow})"
    print_line "CPU Model: ${cpu_model}"
    print_line "CPU cores: ${cpu_cores}"
    prev_cpu_value=$raw_cpu_used_value
    

    # RAM information
    print_line "RAM Stats:"

    mem_total=$(grep "MemTotal:" /proc/meminfo | grep -oE "[0-9]+")
    mem_avail=$(grep "MemAvailable:" /proc/meminfo | grep -oE "[0-9]+")

    mem_used_mb=$(((mem_total - mem_avail) / 1024)) #answer in mb
    mem_total_mb=$((mem_total / 1024))

    raw_mem_percent=$(((mem_total - mem_avail) * 1000 / mem_total))
    mem_percent="$((raw_mem_percent / 10)).$((raw_mem_percent % 10))"
    
    if [[ -z "$prev_mem_value" ]]; then
        mem_arrow="..."
    elif [[ "$raw_mem_percent" -gt "$prev_mem_value" ]]; then
        mem_arrow="^"
    elif [[ "$raw_mem_percent" -lt "$prev_mem_value" ]]; then
        mem_arrow="v"
    else
        mem_arrow="="
    fi
        print_line "RAM Used: $(draw_bar "$mem_percent") ${mem_used_mb} MB / ${mem_total_mb} MB (${mem_percent}%) (${mem_arrow})"
    prev_mem_value=$raw_mem_percent
    # GPU information
    
    print_line "GPU stats"
    print_line "GPU model: ${gpu_model}"
    # used AI here to help with detection of GPU stats, etc (for Nvidia gpu part)
    # If NVIDIA GPU:
    if [[ "$gpu_type" == "nvidia" ]]; then
        gpu_data=$(nvidia-smi --query-gpu=utilization.gpu,memory.used,memory.total --format=csv,noheader,nounits | head -n 1)
        
        IFS=',' read -r gpu_util gpu_mem_used gpu_mem_total <<< "$gpu_data"

        gpu_util=$(echo "$gpu_util" | xargs)
        gpu_mem_used=$(echo "$gpu_mem_used" | xargs)
        gpu_mem_total=$(echo "$gpu_mem_total" | xargs)
        

    elif [[ "$gpu_type" == "amd" ]]; then
        gpu_util=$(cat /sys/class/drm/card0/device/gpu_busy_percent)

        vram_used_bytes=$(cat /sys/class/drm/card0/device/mem_info_vram_used)
        vram_total_bytes=$(cat /sys/class/drm/card0/device/mem_info_vram_total)

        gpu_mem_used=$((vram_used_bytes / 1048576))
        gpu_mem_total=$((vram_total_bytes / 1048576))
    else
        print_line "Dedicated GPU stats could not be found... (Are GPU drivers installed?)"
    fi

    if [[ "$gpu_type" != "none" ]]; then
        if [[ -z "$prev_gpu_value" ]]; then
            gpu_arrow="..."
        elif [[ "$prev_gpu_value" -lt "$gpu_util" ]]; then
            gpu_arrow="^"
        elif [[ "$prev_gpu_value" -gt "$gpu_util" ]]; then 
            gpu_arrow="v"
        else
            gpu_arrow="="
        fi

        print_line "GPU utilization: ${draw_bar "$gpu_util"} ${gpu_util}% (${gpu_arrow})"
        print_line "VRAM used: ${draw_bar "$gpu_mem_used"} ${gpu_mem_used} MB / ${gpu_mem_total} MB"
        prev_gpu_value=$gpu_util
    fi

    tput ed
    sleep 0.5

done