#!/bin/bash
# Name: Tejwant Lilboy
# Date: 12/18/2026
# CET 2390 - Final Project
# Program: syscheck.sh
# Description: Checks the health of this Linux VM (disk, memory and
#              folder sizes) and warns when a value passes a limit. For
#              anyone who wants a quick check that their machine is not
#              running out of storage.

# Run: chmod u+x syscheck.sh
#      ./syscheck.sh

# === 1. SETTINGS ===
# declare -r makes a name read-only (a constant): if a later line tries
# to change it, bash prints an error instead of quietly changing it

# --- Folders ---
# The playground folder sits inside the lab folder, next to this script,
# so the program and everything it writes stay in one place
declare -r LAB_DIR="$HOME/Documents/projects/Linux-final-lab-cet-2390"
declare -r PROJECT_DIR="$LAB_DIR/cet2390_playground/project"

# The folders option 4 measures, separated by spaces
declare -r FOLDERS="$HOME/Documents $HOME/Downloads $HOME/Desktop"

# --- Files the program writes ---
declare -r REPORT_FILE="$PROJECT_DIR/report.txt"          # option 5
declare -r LOG_FILE="$PROJECT_DIR/warnings.log"           # option 6
declare -r DF_FILE="$PROJECT_DIR/df_output.txt"           # option 2

# --- Limits ---
# Percent of memory in use at which option 3 prints a WARNING
declare -r MEMORY_LIMIT=80

# Percent of / in use at which option 2 prints a WARNING. Not read-only,
# because option 7 lets the user change it; lowercase because it is a
# variable, not a constant
disk_limit=80

# --- Live monitor (option 8) ---
# Seconds between refreshes, and rows in each top-process table
declare -r REFRESH_SECONDS=2
declare -r TOP_COUNT=5

# === 2. FUNCTIONS ===

# show_menu: prints the menu choices
show_menu () {
    echo
    echo "=== System Health Checker ==="
    echo "1. System summary"
    echo "2. Disk check"
    echo "3. Memory check"
    echo "4. Folder sizes"
    echo "5. Full report"
    echo "6. Warning log"
    echo "7. Change disk limit"
    echo "8. Live system monitor"
    echo "9. Delete old logs and warnings"
    echo "0. Quit"
}

# system_summary: shows the computer name, user, date and uptime
system_summary () {
    # $(command) puts a command's output into the text. USER is a
    # variable the shell sets at login, so it needs no command.
    # uptime -p (pretty) prints the uptime in words: "up 2 hours, 5 minutes"
    echo "Computer name: $(hostname)"
    echo "User:          $USER"
    echo "Date:          $(date)"
    echo "Uptime:        $(uptime -p)"
}

# disk_check: works out the percent of / in use and compares it to the limit
disk_check () {
    # One name for each of df's six columns, in the order df prints them
    local filesystem blocks used available capacity mount
    local disk_used=0
    local disk_free=0
    local percent

    # -P (POSIX format) keeps each filesystem on one line, so the columns
    # always line up. Saved to a file so the while loop can read it
    df -P / > "$DF_FILE"

    # read splits each line at the spaces, one word per name. On the
    # heading line, mount gets "Mounted on", so only the / line passes
    # the if
    while read -r filesystem blocks used available capacity mount; do
        if [[ "$mount" == "/" ]]; then
            disk_used="$used"
            disk_free="$available"
        fi
    done < "$DF_FILE"

    # Delete the scratch file so the project folder holds only the
    # report and the log
    rm "$DF_FILE"

    # df's capacity column has a % sign stuck to it, so the percent is
    # worked out from the two numbers instead (rounded down)
    percent=$(( disk_used * 100 / (disk_used + disk_free) ))
    echo "Disk use of /: $percent% (limit $disk_limit%)"

    if [[ "$percent" -ge "$disk_limit" ]]; then
        echo "WARNING: disk use is at or above the limit"
        # >> adds to the end of the log; > would wipe it first
        echo "$(date) WARNING disk $percent%" >> "$LOG_FILE"
    else
        echo "OK"
    fi
}

# memory_percent: prints the percent of memory in use, from /proc/meminfo,
# so memory_check and the live monitor can both use $(memory_percent)
memory_percent () {
    local name value unit
    local total=0
    local available=0
    local used

    # /proc/meminfo is already a file. Each line looks like
    # "MemTotal:   16318480 kB", so read splits it into three names
    while read -r name value unit; do
        if [[ "$name" == "MemTotal:" ]]; then
            total="$value"
        elif [[ "$name" == "MemAvailable:" ]]; then
            available="$value"
        fi
    done < /proc/meminfo

    # MemAvailable is the memory programs can still get, counting file
    # cache Linux can free, so it gives a truer picture than MemFree.
    # used + available is the total: the formula the guidelines give
    used=$(( total - available ))
    echo "$(( used * 100 / (used + available) ))"
}

# memory_check: compares the percent of memory in use to the limit
memory_check () {
    local percent

    percent="$(memory_percent)"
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

    # FOLDERS is not quoted, so the shell splits it into one folder
    # per pass of the loop
    for folder in $FOLDERS; do
        if [[ -d "$folder" ]]; then
            # -s gives one total for the folder; -h shows K, M or G
            du -sh "$folder"
        else
            echo "$folder: folder does not exist"
        fi
    done
}

# full_report: runs options 1 to 4 and saves their output in REPORT_FILE
full_report () {
    # > starts a fresh file; >> then adds each function's output below it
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

    # The log is only made by the first WARNING, so check that it exists
    # (-f) first; otherwise bash could not open it for the loop and
    # would print "No such file or directory"
    if [[ -f "$LOG_FILE" ]]; then
        # One line of the log is one warning, so counting lines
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

    read -r -p "Enter a new disk limit (1 to 99) > " new_limit

    # =~ checks the answer against a pattern. ^ is the start and $ the
    # end, so nothing else may be typed: one digit 1-9, then an optional
    # (?) second digit 0-9. Only 1 to 99 pass; Enter alone, 0, 05, 100,
    # -5, 5.5 and abc all fail
    if [[ "$new_limit" =~ ^[1-9][0-9]?$ ]]; then
        disk_limit="$new_limit"
        echo "The disk limit is now $disk_limit%"
    else
        echo "Please enter a whole number from 1 to 99."
    fi
}

# show_cpu_usage: works out the percent of CPU in use from /proc/stat
show_cpu_usage () {
    local label user nice system idle iowait irq softirq steal rest
    local busy_before idle_before busy_after idle_after
    local busy idle

    # The first line of /proc/stat adds up the CPU's time since boot,
    # one number per kind of work, in this order:
    # "cpu  4705 0 1150 86340 ...". read with < takes only that first
    # line. Two readings one second apart give the current use. The \
    # carries the command on to the next line
    read -r label user nice system idle iowait irq softirq steal rest \
        < /proc/stat
    busy_before=$(( user + nice + system + irq + softirq + steal ))
    idle_before=$(( idle + iowait ))

    sleep 1

    read -r label user nice system idle iowait irq softirq steal rest \
        < /proc/stat
    busy_after=$(( user + nice + system + irq + softirq + steal ))
    idle_after=$(( idle + iowait ))

    # Only the change during that one second matters. Waiting for the
    # disk (iowait) counts as idle, not busy
    busy=$(( busy_after - busy_before ))
    idle=$(( idle_after - idle_before ))
    echo "CPU usage:     $(( busy * 100 / (busy + idle) ))%"
}

# show_memory_usage: shows the percent of memory in use, without the
# limit check, so the live monitor does not log a warning every refresh
show_memory_usage () {
    echo "Memory usage:  $(memory_percent)%"
}

# show_top_processes: lists the TOP_COUNT processes using the most CPU,
# then the TOP_COUNT using the most memory
show_top_processes () {
    # ps -e lists every process; -o picks the columns. --sort=-%cpu (or
    # -%mem) puts the largest first. | sends ps's output into head, which
    # keeps the first TOP_COUNT + 1 lines: the heading line plus TOP_COUNT
    # rows. Note: ps's %CPU is the average over each process's whole life
    echo
    echo "Top $TOP_COUNT by CPU:"
    ps -eo pid,comm,%cpu,%mem --sort=-%cpu | head -n "$(( TOP_COUNT + 1 ))"

    echo
    echo "Top $TOP_COUNT by memory:"
    ps -eo pid,comm,%cpu,%mem --sort=-%mem | head -n "$(( TOP_COUNT + 1 ))"
}

# live_monitor: my own feature, shows CPU and memory use and the top
# processes, refreshed until the user presses a key
live_monitor () {
    # Only the fact that a key was pressed matters, not which one
    local key
    local screen

    while true; do
        # $( ) saves everything these commands print into screen, while
        # the old screen still shows. show_cpu_usage takes one second;
        # clearing before it would leave the screen blank for that
        # second, so it would blink
        screen="$(date; show_cpu_usage; show_memory_usage; show_top_processes)"

        # Then wipe the old screen and print the new one at once
        clear
        echo "=== Live System Monitor (press any key to stop) ==="
        echo "$screen"

        # read waits up to REFRESH_SECONDS (-t) for one key. It succeeds
        # if a key was pressed, so break ends the loop and goes back to
        # the menu; if time runs out it fails and the loop refreshes.
        # -s hides the key; -n 1 takes one key without Enter
        if read -r -s -n 1 -t "$REFRESH_SECONDS" key; then
            break
        fi
    done
}

# delete_old_logs: my own feature, deletes the warning log and the saved
# report after the user says yes, so the next checks start fresh
delete_old_logs () {
    local answer
    local file
    local found=0

    # Show what would be deleted
    for file in "$LOG_FILE" "$REPORT_FILE"; do
        if [[ -f "$file" ]]; then
            echo "Found: $file"
            found=$(( found + 1 ))
        fi
    done

    if [[ "$found" -eq 0 ]]; then
        echo "No old logs or warnings to delete."
        return
    fi

    # Deleting cannot be undone, so ask first. y or yes, in capitals or
    # not, is a yes; anything else, Enter alone included, keeps the files
    read -r -p "Delete these files? (y/n) > " answer
    case "$answer" in
        [yY] | [yY][eE][sS])
            # -f: no error if only one of the two files exists
            rm -f "$LOG_FILE" "$REPORT_FILE"
            echo "Deleted."
            ;;
        *)
            echo "Nothing was deleted."
            ;;
    esac
}

# === 3. MAIN ===
main () {
    local choice

    # Every file the program writes goes in PROJECT_DIR, so make sure it
    # exists first; -p means no error if it is already there
    mkdir -p "$PROJECT_DIR"

    while true; do
        show_menu

        # read fails when there is no more input (Ctrl+D). Without this
        # check, choice stays empty and the menu loops forever
        if ! read -r -p "Enter selection [0-9] > " choice; then
            echo
            echo "Goodbye."
            break
        fi

        # case sends each choice to one function. The * catches every
        # other answer, Enter alone included. break leaves the while
        # loop, so main ends
        case "$choice" in
            1) system_summary ;;
            2) disk_check ;;
            3) memory_check ;;
            4) folder_sizes ;;
            5) full_report ;;
            6) show_warning_log ;;
            7) change_disk_limit ;;
            8) live_monitor ;;
            9) delete_old_logs ;;
            0) echo "Goodbye."
               break ;;
            *) echo "Please enter a number from 0 to 9." ;;
        esac
    done
}

# === 4. RUN ===
# main starts the menu. When it returns, exit 0 tells the shell the
# program ended without an error
main
exit 0
