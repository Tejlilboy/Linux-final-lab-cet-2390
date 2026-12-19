# System Health Checker

A menu program in bash that checks the health of a Linux machine: disk use,
memory use and folder sizes. It prints OK or WARNING against a limit, keeps a
log of every warning, and can save a full report. It is for anyone who wants a
quick check that their machine is not running out of space or memory.

CET 2390 Final Project, Project A (`syscheck.sh`), by Tejwant Lilboy.

## How to run

```bash
cd ~/Documents/projects/Linux-final-lab-cet-2390
chmod u+x syscheck.sh
./syscheck.sh
```

Type a number from the menu and press Enter. Type `0` to quit.

| Option | What it does |
|---|---|
| 1. System summary | Shows the computer name, user, date and uptime |
| 2. Disk check | Works out the percent of `/` in use; prints OK or WARNING against the disk limit |
| 3. Memory check | Works out the percent of memory in use from `/proc/meminfo`; prints OK or WARNING |
| 4. Folder sizes | Shows the size of each folder in the list, or a message if it does not exist |
| 5. Full report | Runs options 1 to 4 and saves their output in `report.txt` |
| 6. Warning log | Shows every logged warning and how many there are |
| 7. Change disk limit | Asks for a new disk limit, a whole number from 1 to 99 |
| 8. Live system monitor | My own feature: CPU and memory usage and the top 5 processes by CPU and by memory, refreshed about every 3 seconds |
| 9. Delete old logs and warnings | My own feature: lists `warnings.log` and `report.txt`, asks y/n, then deletes them |
| 0. Quit | Ends the program |

Everything the program writes (`report.txt`, `warnings.log`) goes in
`cet2390_playground/project` inside the lab folder, next to the script. The
program creates that folder if it is missing.

## Sample session

A real run from my terminal (the menu is shown once to keep it short):

```
$ ./syscheck.sh

=== System Health Checker ===
1. System summary
2. Disk check
3. Memory check
4. Folder sizes
5. Full report
6. Warning log
7. Change disk limit
8. Live system monitor
9. Delete old logs and warnings
0. Quit
Enter selection [0-9] > 1
Computer name: tejpc
User:          tej
Date:          Fri Dec 18 14:48:06 EST 2026
Uptime:        up 1 hour, 34 minutes
Enter selection [0-9] > 2
Disk use of /: 1% (limit 80%)
OK
Enter selection [0-9] > 3
Memory in use: 9% (limit 80%)
OK
Enter selection [0-9] > 4
1.7G	/home/tej/Documents
/home/tej/Downloads: folder does not exist
/home/tej/Desktop: folder does not exist
Enter selection [0-9] > 5
Report saved in /home/tej/Documents/projects/Linux-final-lab-cet-2390/cet2390_playground/project/report.txt
Enter selection [0-9] > 7
Enter a new disk limit (1 to 99) > abc
Please enter a whole number from 1 to 99.
Enter selection [0-9] > 7
Enter a new disk limit (1 to 99) > 75
The disk limit is now 75%
Enter selection [0-9] > 9
Found: /home/tej/Documents/projects/Linux-final-lab-cet-2390/cet2390_playground/project/report.txt
Delete these files? (y/n) > n
Nothing was deleted.
Enter selection [0-9] > 9
Found: /home/tej/Documents/projects/Linux-final-lab-cet-2390/cet2390_playground/project/report.txt
Delete these files? (y/n) > y
Deleted.
Enter selection [0-9] >
Please enter a number from 0 to 9.
Enter selection [0-9] > 0
Goodbye.
```

## What I tested

| What I typed | What happened |
|---|---|
| Enter alone at the menu | "Please enter a number from 0 to 9." and the menu again |
| `10` at the menu | "Please enter a number from 0 to 9." and the menu again |
| `abc` for the new disk limit | "Please enter a whole number from 1 to 99." and the limit stayed the same |
| `0` and then `100` for the new disk limit | Both refused with the same message; only 1 to 99 is accepted |
| Enter alone for the new disk limit | Refused with the same message |
| `6` before any warning (log file missing) | "No warnings logged yet." instead of a bash error |
| `4` with folders that do not exist (Downloads, Desktop) | "folder does not exist" for each one; the other folder still showed its size |
| `7` then `1`, then `2` | Disk use was above the new limit: WARNING printed and a line added to the log |
| `6` after that | Showed each warning line, with its date, and the number of warnings |
| `8`, then any key | CPU, memory and the top 5 tables refreshed about every 3 seconds; the key went back to the menu |
| `9` with no log or report saved | "No old logs or warnings to delete." and nothing was asked |
| `9` then `n` | "Nothing was deleted." and the files stayed |
| `9` then `y` with both files saved | Both files listed, then "Deleted."; `9` again said "No old logs or warnings to delete." |
| Ctrl+D at the menu | "Goodbye." and the program ended (before my fix it looped forever) |
| A normal run of options 1 to 5 and 0 | Every option printed its result, the report was saved, and 0 said Goodbye |

## My own features

### Option 8: live system monitor

Option 8 clears the screen and shows how hard the machine is working right
now, then refreshes until any key is pressed: the CPU reading takes 1
second, then it waits `REFRESH_SECONDS` (2), so about every 3 seconds. One screen from
my WSL machine:

```
=== Live System Monitor (press any key to stop) ===
Fri Dec 18 14:48:13 EST 2026
CPU usage:     0%
Memory usage:  10%
```

Below that it prints two tables, "Top 5 by CPU" and "Top 5 by memory", with
the PID, command name, %CPU and %MEM of each process.

- **CPU usage** comes from the first line of `/proc/stat`, read twice one
  second apart. Only the change in busy and idle time during that second is
  used, so the number is the current use, not the average since boot.
- **Memory usage** uses the same `memory_percent` function as option 3, which
  reads `MemTotal` and `MemAvailable` from `/proc/meminfo`. It does not log a
  warning, so the log does not fill up with a line on every refresh.
- **Top 5 tables** come from `ps -eo pid,comm,%cpu,%mem`, sorted with
  `--sort=-%cpu` or `--sort=-%mem` (largest first) and cut down with `head`.
  The %CPU in `ps` is the average over each process's life, so it can differ
  from the CPU usage line above. The number of rows is set by `TOP_COUNT`.

I added it because the other options check space, but not how hard the machine
is working right now. When a computer feels slow, this shows whether the CPU or
memory is the reason, and which program is using it.

### Option 9: delete old logs and warnings

Option 9 checks for `warnings.log` and `report.txt` and lists the ones it
finds. If there are none, it says "No old logs or warnings to delete." Deleting
cannot be undone, so it asks `Delete these files? (y/n)` first: `y` or `yes`
(any case) deletes them, and anything else, Enter alone included, keeps them.

I added it because the warning log only ever grows. After fixing a problem, or
after testing with a low disk limit, the old warnings get in the way, and this
gives a clean start without leaving the program.

## Help I used
- Claude Code (an AI coding assistant): Assisted in the MY FEATURE option 8 and 9 from my ideas and helped draft this README.
