# Memory-pressure protection with earlyoom

Earlyoom monitors available memory and terminates memory-heavy process groups
to help keep the host responsive under memory pressure.

```bash
./install -s install_earlyoom
```

This configures and starts the distribution's earlyoom service immediately.
It creates one service drop-in and masks
systemd-oomd's service/socket so there is one userspace OOM killer.

Earlyoom sends SIGTERM to the selected **process group** at 20% available
userspace memory and SIGKILL at 15%. Free swap does not delay either action:

```text
earlyoom -m 20,15 -s 100,100 -g -r 3600
```

Child processes normally inherit their parent's process group ID (PGID).
Processes using a different PGID may survive, and other processes sharing the
selected group may be killed.
Inspect groups with `ps -eo pid,ppid,pgid,rss,args --sort=-rss`. This protects the
host by terminating workloads; it does not fix memory leaks or guarantee
responsiveness during every failure.

## Options and commands

```bash
EARLYOOM_TERM=20 EARLYOOM_KILL=15 ./install -s install_earlyoom
./install -s install_earlyoom -- dry-run
./install -s install_earlyoom -- diagnose
./install -s install_earlyoom -- uninstall
```

Only the two memory thresholds are configurable. KILL must not exceed TERM.
Apply installs a missing package using apt, dnf, or pacman. Preview requires
that earlyoom is already installed so the native systemd parser can validate
its service. Linux with systemd is required.

The managed file is:

```text
/etc/systemd/system/earlyoom.service.d/90-configfiles-earlyoom.conf
```

Uninstall removes our drop-in and restarts an active earlyoom with package
defaults. The package stays installed/enabled. It unmasks systemd-oomd without
starting/enabling it.

## Verify

```bash
systemctl status earlyoom.service
systemctl show earlyoom.service -p ExecStart
systemctl is-enabled systemd-oomd.service
sudo journalctl -u earlyoom.service --since '1 hour ago'
```

Expected: earlyoom is active with `-g`, `-m 20,15`, and `-s 100,100`;
systemd-oomd is masked. No destructive stress test runs automatically.

Development checks:

```bash
bash tests/earlyoom/check.sh
shellcheck -x -P lib -P . lib/install_earlyoom.sh
```

Reference: [earlyoom options](https://github.com/rfjakob/earlyoom/blob/master/MANPAGE.md).
