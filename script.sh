#!/bin/bash

# Codes for color and styling
RESET=$'\033[0m'
BOLD=$'\033[1m'
DIM=$'\033[2m'

RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'
CYAN=$'\033[36m'
WHITE=$'\033[37m'

B_CYAN=$'\033[1;36m'
B_BLUE=$'\033[1;34m'
B_GREEN=$'\033[1;32m'
B_YELLOW=$'\033[1;33m'
B_RED=$'\033[1;31m'
B_WHITE=$'\033[1;37m'

trap "tput cnorm; echo ''; exit" INT TERM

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


note="Note: fullscreen for best output result. This message will go away in 10 seconds"
row=$(( $(tput lines) / 2 ))
col=$(( ($(tput cols) - note) / 2 ))
tput cup "$row" "$col"
printf "${B_CYAN}%s${RESET}\n" "$msg"
sleep 10
clear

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

    local bar_color="$B_GREEN"
    if (( pct >= 80 )); then
        bar_color="$B_RED"
    elif (( pct >= 50 )); then
        bar_color="$B_YELLOW"
    fi

    local filled=$(( pct * width / 100 ))
    local empty=$(( width - filled ))
    local bar=""

    for (( i=0; i<filled; i++ )); do bar+="■"; done
    for (( i=0; i<empty; i++ )); do bar+=" "; done

    printf "${DIM}[${RESET}${bar_color}%s${RESET}${DIM}]${RESET}" "$bar"
}

format_arrow() {
    case "$1" in
        "^") printf "${B_RED}^${RESET}" ;;
        "v") printf "${B_GREEN}v${RESET}" ;;
        "=") printf "${DIM}=${RESET}" ;;
        *)   printf "${DIM}...${RESET}" ;;
    esac
}

while true; do
    tput cup 0 0

    # Banner
    print_line "${B_CYAN}▀█▀ █▀█ █▀▀ █ █ █▀▀ █ █ ▀█▀ █▀▀ █ █ █▀▀ █▀█${RESET}"
    print_line "${B_CYAN} █  █▀█ ▀▀█ █▀▄ ▀▀█ █▄█  █  █▀  ███ █▀  █▀▄${RESET}"
    print_line "${CYAN} ▀  ▀ ▀ ▀▀▀ ▀ ▀ ▀▀▀  ▀  ▀▀▀ ▀▀▀ ▀ ▀ ▀▀▀ ▀ ▀${RESET}"


    # CPU Information
    print_line "${B_BLUE}━━━ CPU STATS ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    top_output=$(top -bn1)
    cpu_line=$(echo "$top_output" | grep "%Cpu(s)")
    idle=$(echo "$cpu_line" | grep -oE "[0-9.]+ id" | grep -oE "[0-9.]+")

    idle_cpu_value=${idle/./}
    raw_cpu_used_value=$((1000 - 10#$idle_cpu_value))
    cpu_used_value="$((raw_cpu_used_value / 10)).$((raw_cpu_used_value % 10))"

    if [[ -z "$prev_cpu_value" ]]; then 
        arrow="..."
    elif [[ "$raw_cpu_used_value" -gt "$prev_cpu_value" ]]; then
        arrow="^"
    elif [[ "$raw_cpu_used_value" -lt "$prev_cpu_value" ]]; then
        arrow="v"
    else
        arrow="="
    fi

    print_line "${WHITE}Usage:${RESET}     $(draw_bar "$cpu_used_value") ${B_WHITE}${cpu_used_value}%${RESET} ($(format_arrow "$arrow"))"
    print_line "${WHITE}Model:${RESET}     ${CYAN}${cpu_model}${RESET}"
    print_line "${WHITE}Cores:${RESET}     ${B_WHITE}${cpu_cores}${RESET}"
    prev_cpu_value=$raw_cpu_used_value
    print_line ""

    # RAM information
    print_line "${B_BLUE}━━━ RAM STATS ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"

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
        print_line "${WHITE}RAM Used:${RESET}  $(draw_bar "$mem_percent") ${B_WHITE}${mem_used_mb} MB${RESET} ${DIM}/${RESET} ${WHITE}${mem_total_mb} MB${RESET} (${B_WHITE}${mem_percent}%${RESET}) ($(format_arrow "$mem_arrow"))"
    prev_mem_value=$raw_mem_percent
    print_line ""
    # GPU information
    
    print_line "${B_BLUE}━━━ GPU STATS ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    print_line "${WHITE}GPU model: ${RESET}${gpu_model}"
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
        vram_pct=$(( gpu_mem * 100 / gpu_mem_total ))



        gpu_mem_used=$((vram_used_bytes / 1048576))
        gpu_mem_total=$((vram_total_bytes / 1048576))
    else
        print_line "${YELLOW}Dedicated GPU stats could not be found... (Are GPU drivers installed?)${RESET}"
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

        print_line "${WHITE}GPU utilization:${RESET} ${B_WHITE} ${draw_bar "$gpu_util"} ${gpu_util}% ${RESET} (${gpu_arrow})"
        print_line "${WHITE}VRAM used:${RESET} ${draw_bar "$vram_pct"}${B_WHITE} ${gpu_mem_used} MB / ${gpu_mem_total} MB ${RESET}"
        prev_gpu_value=$gpu_util

        # Check vram stats, because it might be getting percents from the amount of memory
    fi


    # Uptime Information

        print_line "${B_BLUE}━━━ SYSTEM ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"    

    read -r uptime_secs _ < /proc/uptime
    read -r load1 load5 load15 _ < /proc/loadavg

    uptime_int=${uptime_secs%.*}
    up_days=$(( uptime_int / 86400 ))
    up_hours=$(( (uptime_int % 86400) / 3600 ))
    up_mins=$(( (uptime_int % 3600) / 60 ))
    up_secs=$(( uptime_int % 60 ))

    if (( up_days > 0 )); then
        uptime_str="${up_days}d ${up_hours}h ${up_mins}m ${up_secs}s"
    elif (( up_hours > 0 )); then
        uptime_str="${up_hours}h ${up_mins}m ${up_secs}s"
    else
        uptime_str="${up_mins}m ${up_secs}s"
    fi

    print_line ${WHITE}"Uptime:${RESET}${B_GREEN} ${uptime_str}${RESET}${RESET}${WHITE} | Load: ${RESET}${B_YELLOW}${load1}${RESET}${YELLOW} ${load5}${RESET}${DIM} ${load15}${RESET}"
    print_line ""

    print_line "${B_BLUE}━━━ TOP PROCESSES ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"

    printf -v header "${B_WHITE}%-7s %-7s %-7s %s${RESET}"
        "PID" "CPU(%)" "RAM(%)" "Command"

    while read -r pid cpu mem comm; do
        printf -v row "${DIM}%-7s${RESET} ${B_YELLOW}%-7s${RESET} ${CYAN}%-7s${RESET} ${CYAN}%-7s${RESET} ${B_WHITE}%s${RESET}" "$pid" "$cpu" "$mem" "$comm"
        print_line "$row"
    done < <(ps -eo pid=,pcpu=,pmem=,comm= --sort=-pcpu | head -n 5)

    tput ed
    sleep 1


done