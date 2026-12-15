# System Health Checker

A menu program in bash that checks the health of a Linux machine: disk use,
memory use and folder sizes. It prints OK or WARNING against a limit, keeps a
log of every warning, and can save a full report. It is for anyone who wants a
quick check that their machine is not running out of space or memory.

CET 2390 Final Project, Project A (`syscheck.sh`), by Tejwant Lilboy.

## How to run

```bash
cd ~/Documents/projects/Linux-final-lab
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
| 8. Live CPU and GPU monitor | My own feature: CPU and GPU temperature and usage, refreshed every 2 seconds |
| 0. Quit | Ends the program |

Everything the program writes (`report.txt`, `warnings.log`) goes in
`cet2390_playground/project`, which the program creates if it is missing.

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
8. Live CPU and GPU monitor
0. Quit
Enter selection [0-8] > 1
Computer name: tejpc
User:          tej
Date:          Tue Dec 15 14:47:23 EST 2026
Uptime:        up 36 minutes
Enter selection [0-8] > 2
Disk use of /: 1% (limit 80%)
OK
Enter selection [0-8] > 3
Memory in use: 10% (limit 80%)
OK
Enter selection [0-8] > 4
1.7G	/home/tej/Documents
/home/tej/Downloads: folder does not exist
/home/tej/Desktop: folder does not exist
Enter selection [0-8] > 5
Report saved in /home/tej/Documents/projects/Linux-final-lab/cet2390_playground/project/report.txt
Enter selection [0-8] > 7
Enter a new disk limit (1 to 99) > abc
Please enter a whole number from 1 to 99.
Enter selection [0-8] > 7
Enter a new disk limit (1 to 99) > 75
The disk limit is now 75%
Enter selection [0-8] >
Please enter a number from 0 to 8.
Enter selection [0-8] > 0
Goodbye.
```

## What I tested

| What I typed | What happened |
|---|---|
| Enter alone at the menu | "Please enter a number from 0 to 8." and the menu again |
| `9` at the menu | "Please enter a number from 0 to 8." and the menu again |
| `abc` for the new disk limit | "Please enter a whole number from 1 to 99." and the limit stayed the same |
| `0` and then `100` for the new disk limit | Both refused with the same message; only 1 to 99 is accepted |
| Enter alone for the new disk limit | Refused with the same message |
| `6` before any warning (log file missing) | "No warnings logged yet." instead of a bash error |
| `4` with folders that do not exist (Downloads, Desktop) | "folder does not exist" for each one; the other folder still showed its size |
| `7` then `1`, then `2` | Disk use was above the new limit: WARNING printed and a line added to the log |
| `6` after that | Showed each warning line, with its date, and the number of warnings |
| `8` on a machine without lm-sensors or an AMD GPU | "not available" messages instead of errors; any key went back to the menu |
| Ctrl+D at the menu | "Goodbye." and the program ended (before my fix it looped forever) |
| A normal run of options 1 to 5 and 0 | Every option printed its result, the report was saved, and 0 said Goodbye |

## My own feature: live CPU and GPU monitor

Option 8 clears the screen and shows the CPU and GPU temperatures, the CPU
usage and the GPU usage, then refreshes every 2 seconds until any key is
pressed.

- **Temperatures** come from the `sensors` command (package `lm-sensors`):
  `Tctl` is the AMD CPU temperature and `edge` is the AMD GPU temperature.
- **CPU usage** comes from the first line of `/proc/stat`, read twice one
  second apart. Only the change in busy and idle time during that second is
  used, so the number is the current use, not the average since boot.
- **GPU usage** comes from the `gpu_busy_percent` file the amdgpu driver makes
  under `/sys/class/drm`.

I added it because the other options check space, but not how hard the machine
is working right now. When a computer feels slow or hot, this shows whether the
CPU or GPU is the reason. On a VM or WSL the real sensors are not passed
through, so the option says "not available" instead of failing.

## Help I used

- The textbook, *The Linux Command Line*: chapters 24 to 26 (scripts, functions,
  `local`), 27 and 28 (`if`, `[[ ]]`, `read`, checking input), and 29, 31 and
  33 (`while`, reading a file line by line, `case`, `for`).
- `man` pages: `df`, `du`, `uptime`, `hostname`, `sensors`, and `man 5 proc`
  for the layout of `/proc/meminfo` and `/proc/stat`.
- `help read` for the `-p`, `-s`, `-n` and `-t` options of `read`.
- Claude (an AI assistant): explained lines and helped write comments, found
  the Ctrl+D bug in the menu loop, and helped draft this README.
