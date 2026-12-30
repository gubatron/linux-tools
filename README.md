Sometimes you want linux commands to be a little easier to use, or sometimes what you need to do is not there.
The linux way for me is to code these things whether on bash or on python.

I'm aware that some of these commands already exist, but fuck it sometimes it is better to have tools you understand better.

All of the commands are available under the MIT License.

And please, please, fork this, add your own tools, and send back your pull requests, let's see what comes out of this.

Enjoy.
`backup-home` and `backup-home-tui` - Back up your home folder to a NAS or another server over SSH, on macOS and Linux. Only changes are copied, caches and build output stay out, and replaced or deleted files are kept for 90 days. `backup-home-tui` shows the progress full screen. [How to set it up](#backup-home)

`rust_sweep` - Free the disk space Rust builds leave behind, recursively, in projects not touched in the last `--idle` hours (default 12), and list the projects it cleaned. Deletes debug builds, release leftovers and generated docs; finished release binaries stay. `rust_sweep ~/workspace`, `rust_sweep --dry-run .`, or from `.bash_profile` in the background: `(rust_sweep --quiet --every 12 ~/workspace >> ~/.cache/rust_sweep/log 2>&1 &)`

`termtitle` - Change the title of the current terminal window/tab. `termtitle DBTC Reels`

`trim_trailing_whitespace` - removes all trailing whitespaces to the end of text lines on one, more or --recursive files in folders.

`flush_logs` - rotate and empty journal logs safely

`ban_ip` - Ban an IP or a range `ban_ip 34.22.1.9` `ban_ip 34.22.0.0/16` with iptables

`pskill` - Because pkill doesn't work the way I want to.

`connections` - See how many ESTABLISHED connections exist now. Same IP can be connected to multiple ports of our host.

`unique_connections` - See how many ESTABLISHED unique connections exist now.

`hungry` - See which are the most resource hungry process in the system.

`md5` - Because 'md5sum' is too long.

`most_connections` - See which IP addresses have opened more connections to your machine.

`netspeed` - See the transfer rates on your network adapter live.

`purgeTildes` - Get rid of all the left over files emacs can leave recursively from where you stand

`rs` - Restart a service in /etc/init.d/ by just just doing 'rs service'

`ubuntu_upgrade` - dist-upgrade, autoclean, autoremove

`rotating_folder_backup` - Easily backup folders as .tgz files, automatically removing older backups.

```
usage: rotating_folder_backup [-h] --backup-name BACKUP_NAME --source-folder SOURCE_FOLDER --target-folder TARGET_FOLDER [--days DAYS]

options:
  -h, --help            show this help message and exit
  --backup-name BACKUP_NAME, -n BACKUP_NAME
                        The prefix name of the resulting .tgz file
  --source-folder SOURCE_FOLDER, -s SOURCE_FOLDER
                        The source folder you want to backup
  --target-folder TARGET_FOLDER, -t TARGET_FOLDER
                        The target folder where backups will be stored
  --days DAYS, -d DAYS  How many days you want to keep a backup until removing it on the next invocation. (Default is 7 days)
```

## backup-home

You need rsync 3.1 or newer on both computers (`brew install rsync` on macOS; the one it comes with is too old), an SSH key that logs in to the server without a password, and Python 3.7 or newer for `backup-home-tui`. Keep both files in the same folder.

Say where the backup goes, for example in `~/.zshrc` or `~/.bashrc`:

```sh
export BACKUP_HOME_SERVER="me@nas.local"                  # how you log in with ssh
export BACKUP_HOME_FOLDER="/volume1/backups/my-laptop"    # a folder on that server
```

If one is missing or wrong, the tools say which and how to fix it. Then:

```sh
backup-home --check     # are the settings and the connection right?
backup-home-tui -n      # what would be copied? Copies nothing
backup-home-tui         # back up, full screen (backup-home does it without)
backup-home --status    # how did the last backup end?
```

The server gets `home/`, a copy of your home folder, and `changed/YYYY-MM-DD/`, with the files that the backup of that day replaced or saw deleted. To get a file back, copy it from there. The copies are not encrypted on the server.

Optional settings:

| Variable | What it does |
|---|---|
| `BACKUP_HOME_KEEP_DAYS` | Days to keep replaced and deleted files. Default: 90 |
| `BACKUP_HOME_SOURCE` | Back up this folder in place of your home folder |
| `BACKUP_HOME_EXCLUDES` | File with the rules of what to leave out. Default: `~/.config/backup-home/excludes`, created on the first run for you to edit |
| `BACKUP_HOME_LOGS` | Folder of the logs |
| `BACKUP_HOME_RSYNC`, `BACKUP_HOME_REMOTE_RSYNC` | Which rsync to run here and on the server |

### Every night

Scheduled jobs don't read your shell's startup file, so give them the settings. On Linux, with `crontab -e`:

```
BACKUP_HOME_SERVER=me@nas.local
BACKUP_HOME_FOLDER=/volume1/backups/my-laptop
0 23 * * * $HOME/linux-tools/backup-home >/dev/null
```

cron has no unlocked ssh-agent: use a key without a passphrase that only serves for this.

On macOS, save this as `~/Library/LaunchAgents/backup-home.plist` with your own values and full paths, and run `launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/backup-home.plist`. If the Mac sleeps at that time, the backup runs when it wakes. If your key has a passphrase, run `ssh-add --apple-use-keychain` once.

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>backup-home</string>
  <key>ProgramArguments</key>
  <array><string>/Users/me/linux-tools/backup-home</string></array>
  <key>EnvironmentVariables</key>
  <dict>
    <key>BACKUP_HOME_SERVER</key><string>me@nas.local</string>
    <key>BACKUP_HOME_FOLDER</key><string>/volume1/backups/my-laptop</string>
  </dict>
  <key>StartCalendarInterval</key>
  <dict><key>Hour</key><integer>23</integer><key>Minute</key><integer>0</integer></dict>
</dict>
</plist>
```

macOS protects Mail, Messages and Safari: they are skipped unless your terminal app has Full Disk Access.

Tests: `tests/test_backup_home.sh`. They need no network.
