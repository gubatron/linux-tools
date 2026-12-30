#!/bin/bash
# Tests of backup-home and backup-home-tui, offline: a pretend ssh runs the
# server's side in a temporary folder of this computer. Run: tests/test_backup_home.sh
set -u
TOOLS=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/me/docs" "$T/me/node_modules" "$T/server"
export HOME="$T/me" PATH="$T/bin:$PATH" SHELL=/bin/bash
unset XDG_CONFIG_HOME XDG_STATE_HOME ${!BACKUP_HOME_@}
export BACKUP_HOME_LOGS="$T/logs"

cat > "$T/bin/ssh" <<'END'
#!/bin/bash
# drops the options and the host, and runs the rest here
[ -n "${FAKE_SSH_ERROR:-}" ] && { echo "$FAKE_SSH_ERROR" >&2; exit 255; }
while [ $# -gt 0 ]; do case "$1" in -o|-l) shift 2 ;; -*) shift ;; *) break ;; esac; done
shift
exec sh -c "$*"
END
for quiet in osascript notify-send; do printf '#!/bin/sh\n' > "$T/bin/$quiet"; done
chmod +x "$T/bin/"*

failed=0
ok() { echo "ok    $1"; }
bad() { echo "FAIL  $1"; failed=1; }
check() { local name="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$name"; else bad "$name"; fi; }
# says NAME TEXT COMMAND...: the command fails and its message has TEXT
says() {
  local name="$1" text="$2" out; shift 2
  if out=$("$@" 2>&1); then bad "$name (it did not fail)"; return; fi
  case "$out" in *"$text"*) ok "$name" ;; *) bad "$name: $out" ;; esac
}
run="$TOOLS/backup-home"

says "no settings: says how to set the server" 'export BACKUP_HOME_SERVER="me@nas.local"' "$run"
says "no settings: says how to set the folder" 'export BACKUP_HOME_FOLDER=' "$run"
says "the full-screen tool says it too" 'export BACKUP_HOME_SERVER=' "$TOOLS/backup-home-tui"
export BACKUP_HOME_SERVER=me@nas
says "only the folder is missing" 'BACKUP_HOME_FOLDER   [MISSING]' "$run"
says "the server is recognised" 'BACKUP_HOME_SERVER   [ok: me@nas]' "$run"
for folder in relative/path / '~/backup' /a/../b '/with space' "/quo'te" '/a;b' '/$(id)'; do
  says "refuses the folder $folder" "does not look right" env BACKUP_HOME_FOLDER="$folder" "$run" --check
done
export BACKUP_HOME_FOLDER="$T/server/laptop"
says "refuses a server that is an option" "does not look right" env BACKUP_HOME_SERVER=-oProxyCommand=x "$run"
says "refuses days that are no number" "must be a number" env BACKUP_HOME_KEEP_DAYS=ninety "$run"
says "refuses a source that is not there" "does not exist" env BACKUP_HOME_SOURCE="$T/none" "$run"
says "refuses an old rsync" "brew install rsync" env BACKUP_HOME_RSYNC=/usr/bin/false "$run"
says "explains a refused key" "ssh-copy-id me@nas" env FAKE_SSH_ERROR="me@nas: Permission denied (publickey)." "$run" --check
says "explains an unknown host" "ssh me@nas" env FAKE_SSH_ERROR="Host key verification failed." "$run" --check
says "explains no connection" "same network" env FAKE_SSH_ERROR="connect: Operation timed out" "$run" --check
says "explains a server without rsync" "has no rsync" env BACKUP_HOME_REMOTE_RSYNC=no-such-rsync "$run" --check
says "a backup explains it too" "ssh-copy-id me@nas" env FAKE_SSH_ERROR="me@nas: Permission denied (publickey)." "$run"

check "the check passes" "$run" --check
check "the check creates nothing on the server" test ! -e "$BACKUP_HOME_FOLDER"
echo one > "$HOME/docs/a file.txt"; echo two > "$HOME/docs/b"; echo x > "$HOME/node_modules/x"
check "a dry run" "$run" -n
check "a dry run copies nothing" test ! -e "$BACKUP_HOME_FOLDER/home/docs"
check "a backup" "$run"
check "copies the files" cmp "$HOME/docs/a file.txt" "$BACKUP_HOME_FOLDER/home/docs/a file.txt"
check "leaves out what the rules say" test ! -e "$BACKUP_HOME_FOLDER/home/node_modules"
check "says how it ended" sh -c "'$run' --status | grep -q ' ok, log '"

day=$(date +%Y-%m-%d)
echo changed > "$HOME/docs/b"; touch -t 203001010000 "$HOME/docs/b"; rm "$HOME/docs/a file.txt"
mkdir -p "$BACKUP_HOME_FOLDER/changed/2001-02-03" "$BACKUP_HOME_FOLDER/changed/mine"
touch -t 200102030000 "$BACKUP_HOME_FOLDER/changed/2001-02-03" "$BACKUP_HOME_FOLDER/changed/mine"
check "a second backup, with progress" "$run" --progress
check "copies the change" grep -q changed "$BACKUP_HOME_FOLDER/home/docs/b"
check "keeps the replaced file" grep -q two "$BACKUP_HOME_FOLDER/changed/$day/docs/b"
check "keeps the deleted file" grep -q one "$BACKUP_HOME_FOLDER/changed/$day/docs/a file.txt"
check "removes old day folders" test ! -e "$BACKUP_HOME_FOLDER/changed/2001-02-03"
check "touches no other folder" test -d "$BACKUP_HOME_FOLDER/changed/mine"
mkdir -p "$HOME/.config/backup-home/lock"; echo $$ > "$HOME/.config/backup-home/lock/pid"
says "one backup at a time" "already running" "$run"
rm -r "$HOME/.config/backup-home/lock"

# the full-screen tool in a pretend terminal; a key press leaves when it has ended
python3 - "$TOOLS/backup-home-tui" <<'END'
import fcntl, os, pty, select, struct, sys, termios, time
pid, fd = pty.fork()
if pid == 0:
    os.environ["TERM"] = "xterm-256color"
    os.execv(sys.argv[1], sys.argv[1:])
fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", 40, 110, 0, 0))
seen, end = b"", time.time() + 30
while time.time() < end:
    try:
        if select.select([fd], [], [], 0.2)[0]:
            seen += os.read(fd, 65536)
        elif b"press any key" in seen:
            os.write(fd, b"x")
    except OSError:  # it has ended
        break
code = os.waitpid(pid, 0)[1]
if code or b"backup-home: ok" not in seen:
    sys.exit(f"status {code}, last output {seen[-600:]!r}")
END
if [ $? = 0 ]; then ok "the full-screen tool runs a backup"; else bad "the full-screen tool runs a backup"; fi

[ "$failed" = 0 ] && echo "all passed"
exit "$failed"
