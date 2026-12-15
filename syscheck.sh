#!/bin/bash
# Name: Tejwant Lilboy
# Date: 12/15/2026
# CET 2390 - Final Project
# Program: syscheck.sh
# Description: Checks the health of this Linux VM (disk, memory and
# folder sizes) and warns when a value passes a limit. For anyone who
# wants a quick check that their machine is not running out of space.
# Run: chmod u+x syscheck.sh
#      ./syscheck.sh

# === 1. SETTINGS ===
# declare -r makes a name read-only (a constant): if a line later tries
# to change it, bash prints an error instead of quietly changing it

# The playground folder sits inside the lab folder, next to this script,
# so the program and everything it writes stay in one place
declare -r LAB_DIR="$HOME/Documents/projects/Linux-final-lab"
declare -r PROJECT_DIR="$LAB_DIR/cet2390_playground/project"
# The files the program writes: the report (option 5), the warning log
# (option 6) and a scratch file for df's output (option 2)
declare -r REPORT_FILE="$PROJECT_DIR/report.txt"
declare -r LOG_FILE="$PROJECT_DIR/warnings.log"
declare -r DF_FILE="$PROJECT_DIR/df_output.txt"
# Percent of memory in use at which option 3 prints a WARNING
declare -r MEMORY_LIMIT=80
# The folders option 4 measures, separated by spaces
declare -r FOLDERS="$HOME/Documents $HOME/Downloads $HOME/Desktop"
# A scratch file for the output of sensors, and the full path of the
# sensors program, so option 8 can check that it is installed
declare -r SENSORS_FILE="$PROJECT_DIR/sensors_output.txt"
declare -r SENSORS_CMD="/usr/bin/sensors"
# The * matches every graphics card the amdgpu driver has set up
declare -r GPU_BUSY_FILES="/sys/class/drm/card*/device/gpu_busy_percent"
# How many seconds the live monitor waits before it redraws the screen
declare -r REFRESH_SECONDS=2
# Percent of / in use at which option 2 prints a WARNING. Not read-only,
# because option 7 lets the user change it; lowercase because it is a
# variable, not a constant
disk_limit=80

# === 2. FUNCTIONS ===

# show_menu: prints the menu choices
show_menu () {
    # echo with nothing after it prints an empty line above the menu
    echo
    echo "=== System Health Checker ==="
    echo "1. System summary"
    echo "2. Disk check"
    echo "3. Memory check"
    echo "4. Folder sizes"
    echo "5. Full report"
    echo "6. Warning log"
    echo "7. Change disk limit"
    echo "8. Live CPU and GPU monitor"
    echo "0. Quit"
}

# system_summary: shows the computer name, user, date and uptime
system_summary () {
    # $(command) runs the command and puts its output into the text.
    # USER is set by the shell when you log in, so it needs no command
    echo "Computer name: $(hostname)"
    echo "User:          $USER"
    echo "Date:          $(date)"
    # -p (pretty) prints the uptime in words: "up 2 hours, 5 minutes"
    echo "Uptime:        $(uptime -p)"
}

# disk_check: works out the percent of / in use and compares it to the limit
disk_check () {
    # local keeps these variables inside this function, so they cannot
    # clash with a variable of the same name somewhere else.
    # One name for each of df's six columns, in the order df prints them
    local filesystem blocks used available capacity mount
    local disk_used=0
    local disk_free=0
    local percent

    # -P (POSIX format) keeps each filesystem on one line, so the six
    # columns always line up. Save the output in a file so the while
    # loop can read it line by line
    df -P / > "$DF_FILE"
    # read splits each line at the spaces: the first word goes into
    # filesystem, the second into blocks, and so on. -r keeps any
    # backslash as a normal character. < feeds the file into the loop
    while read -r filesystem blocks used available capacity mount; do
        # The first line is the column headings; only the / line has numbers
        if [[ "$mount" == "/" ]]; then
            disk_used="$used"
            disk_free="$available"
        fi
    done < "$DF_FILE"
    # The scratch file is no longer needed; delete it so the project
    # folder holds only the report and the log
    rm "$DF_FILE"

    # df's own capacity column has a % sign stuck to it, so the percent
    # is worked out from the two numbers instead. $(( )) only does whole
    # numbers, so the result is rounded down
    percent=$(( disk_used * 100 / (disk_used + disk_free) ))
    echo "Disk use of /: $percent% (limit $disk_limit%)"
    # -ge means "greater than or equal to" for numbers
    if [[ "$percent" -ge "$disk_limit" ]]; then
        echo "WARNING: disk use is at or above the limit"
        # >> adds a line to the end of the log; > would wipe it first
        echo "$(date) WARNING disk $percent%" >> "$LOG_FILE"
    else
        echo "OK"
    fi
}

# memory_check: works out the percent of memory in use from /proc/meminfo
memory_check () {
    local name value unit
    local total=0
    local available=0
    local used
    local percent

    # /proc/meminfo is already a file, so it can be read line by line.
    # Each line looks like "MemTotal:   16318480 kB", so read splits it
    # into name, value and unit
    while read -r name value unit; do
        if [[ "$name" == "MemTotal:" ]]; then
            total="$value"
        elif [[ "$name" == "MemAvailable:" ]]; then
            available="$value"
        fi
    done < /proc/meminfo

    # MemAvailable counts memory Linux can free up for programs (like
    # its file cache), so it gives a truer picture than MemFree
    used=$(( total - available ))
    # used + available is the total; this is the formula the project
    # guidelines give
    percent=$(( used * 100 / (used + available) ))
    echo "Memory in use: $percent% (limit $MEMORY_LIMIT%)"
    if [[ "$percent" -ge "$MEMORY_LIMIT" ]]; then
        echo "WARNING: memory use is at or above the limit"
        echo "$(date) WARNING memory $percent%" >> "$LOG_FILE"
    else
        echo "OK"
    fi
}

# folder_sizes: shows the size of each folder listed in FOLDERS
folder_sizes () {
    local folder

    # FOLDERS is not quoted here so the shell splits it into one name per pass
    for folder in $FOLDERS; do
        # -d is true when the name exists and is a folder
        if [[ -d "$folder" ]]; then
            # -s gives one total for the folder instead of a line for
            # every folder inside it; -h shows the size as K, M or G
            du -sh "$folder"
        else
            echo "$folder: folder does not exist"
        fi
    done
}

# full_report: runs options 1 to 4 and saves their output in REPORT_FILE
full_report () {
    # > creates the file, or empties an old one, so each report starts
    # fresh; >> then adds each function's output below it. Everything
    # those functions echo goes into the file instead of onto the screen
    echo "=== System Health Report ===" > "$REPORT_FILE"
    system_summary >> "$REPORT_FILE"
    disk_check >> "$REPORT_FILE"
    memory_check >> "$REPORT_FILE"
    folder_sizes >> "$REPORT_FILE"
    echo "Report saved in $REPORT_FILE"
}

# show_warning_log: prints every line of the log and the number of warnings
show_warning_log () {
    local line
    local count=0

    # -f is true when the file exists. The log is only made by the first
    # WARNING, so without this check read would give a bash error
    if [[ -f "$LOG_FILE" ]]; then
        # Each line of the log is one warning, so counting lines
        # counts warnings
        while read -r line; do
            echo "$line"
            count=$(( count + 1 ))
        done < "$LOG_FILE"
        echo "Number of warnings: $count"
    else
        echo "No warnings logged yet."
    fi
}

# change_disk_limit: asks for a new disk limit, a whole number from 1 to 99
change_disk_limit () {
    local new_limit

    # -p prints the prompt and waits for the answer on the same line
    read -r -p "Enter a new disk limit (1 to 99) > " new_limit
    # =~ checks the answer against a pattern. ^ is the start and $ the
    # end, so nothing else may be typed. One digit 1-9, then an optional
    # (?) second digit: allows only 1 to 99. Enter alone, 0, 100, -5,
    # 5.5 and abc all fail
    if [[ "$new_limit" =~ ^[1-9][0-9]?$ ]]; then
        disk_limit="$new_limit"
        echo "The disk limit is now $disk_limit%"
    else
        echo "Please enter a whole number from 1 to 99."
    fi
}

# show_temperatures: shows the CPU and GPU temperatures that sensors reads
show_temperatures () {
    local label value rest
    local found=0

    # sensors comes from the lm-sensors package, which may not be installed.
    # -x is true when the file exists and can be run; ! turns it around
    if [[ ! -x "$SENSORS_CMD" ]]; then
        echo "Temperatures:  not available (install lm-sensors)"
        # return leaves this function early; the monitor keeps going
        return
    fi
    # 2> /dev/null throws away any error messages (2 is the error
    # output; /dev/null is a file that discards whatever goes into it)
    "$SENSORS_CMD" > "$SENSORS_FILE" 2> /dev/null
    # A line looks like "Tctl:   +45.0°C": label gets "Tctl:", value
    # gets "+45.0°C", and rest catches anything after that
    while read -r label value rest; do
        # Tctl is the AMD CPU's temperature; edge is the AMD GPU's
        if [[ "$label" == "Tctl:" ]]; then
            echo "CPU temp:      $value"
            found=$(( found + 1 ))
        elif [[ "$label" == "edge:" ]]; then
            echo "GPU temp:      $value"
            found=$(( found + 1 ))
        fi
    done < "$SENSORS_FILE"
    rm "$SENSORS_FILE"
    # A VM or WSL does not pass the real sensors through to Linux
    if [[ "$found" -eq 0 ]]; then
        echo "Temperatures:  no sensors found on this machine"
    fi
}

# show_cpu_usage: works out the percent of CPU in use from /proc/stat
show_cpu_usage () {
    local label user nice system idle iowait irq softirq steal rest
    local busy_before idle_before busy_after idle_after
    local busy idle

    # The first line of /proc/stat counts the CPU's busy and idle time
    # since boot, so two readings one second apart give the current use.
    # It looks like "cpu  4705 0 1150 86340 ...": one number per kind of
    # work, in that order. read with < reads only that first line, and
    # the \ at the end of a line carries the command on to the next line
    read -r label user nice system idle iowait irq softirq steal rest \
        < /proc/stat
    # Time spent running programs and the kernel counts as busy;
    # time spent waiting for the disk (iowait) counts as idle
    busy_before=$(( user + nice + system + irq + softirq + steal ))
    idle_before=$(( idle + iowait ))
    sleep 1
    read -r label user nice system idle iowait irq softirq steal rest \
        < /proc/stat
    busy_after=$(( user + nice + system + irq + softirq + steal ))
    idle_after=$(( idle + iowait ))

    # Only the change during that one second matters
    busy=$(( busy_after - busy_before ))
    idle=$(( idle_after - idle_before ))
    echo "CPU usage:     $(( busy * 100 / (busy + idle) ))%"
}

# show_gpu_usage: shows how busy each GPU is, from the amdgpu driver's file
show_gpu_usage () {
    local busy_file
    local busy
    local found=0

    # GPU_BUSY_FILES is not quoted so the shell expands the * into files
    for busy_file in $GPU_BUSY_FILES; do
        # When nothing matches, the shell leaves the * as it is, so check
        # that the file is really there before reading it
        if [[ -f "$busy_file" ]]; then
            # The file holds one number: how busy the GPU is, in percent
            read -r busy < "$busy_file"
            echo "GPU usage:     $busy%"
            found=$(( found + 1 ))
        fi
    done
    if [[ "$found" -eq 0 ]]; then
        echo "GPU usage:     not available on this machine"
    fi
}

# live_monitor: my own feature, shows CPU and GPU temperature and usage,
# refreshed every few seconds until the user presses a key
live_monitor () {
    # key holds the key the user presses; only the fact that a key
    # was pressed matters, not which one
    local key

    while true; do
        # clear wipes the screen so each refresh draws in the same place
        clear
        echo "=== Live CPU and GPU Monitor (press any key to stop) ==="
        # Shows when this reading was taken
        date
        show_temperatures
        show_cpu_usage
        show_gpu_usage
        # read waits REFRESH_SECONDS for one key and succeeds only if a key
        # was pressed; when time runs out it fails and the loop refreshes.
        # -s hides the key, -n 1 takes one key without Enter, -t is the
        # time limit in seconds
        if read -r -s -n 1 -t "$REFRESH_SECONDS" key; then
            # break ends the while loop, and the program goes back
            # to the menu
            break
        fi
    done
}

# === 3. MAIN ===
main () {
    local choice

    # Every file the program writes goes in PROJECT_DIR, so make sure it
    # exists first; -p means no error if it is already there
    mkdir -p "$PROJECT_DIR"
    # while true repeats the menu until the user picks 0
    while true; do
        show_menu
        # read fails when there is no more input (Ctrl+D). Without this
        # check, choice stays empty and the menu loops forever
        if ! read -r -p "Enter selection [0-8] > " choice; then
            echo
            echo "Goodbye."
            break
        fi
        # case sends each choice to one function. The * catches every
        # other answer, Enter alone included
        case "$choice" in
            1) system_summary ;;
            2) disk_check ;;
            3) memory_check ;;
            4) folder_sizes ;;
            5) full_report ;;
            6) show_warning_log ;;
            7) change_disk_limit ;;
            8) live_monitor ;;
            # break leaves the while loop, so main ends
            0) echo "Goodbye."
               break ;;
            *) echo "Please enter a number from 0 to 8." ;;
        esac
    done
}

# === 4. RUN ===
# Start the program. When main returns, exit 0 tells the shell the
# program ended without an error
main
exit 0
