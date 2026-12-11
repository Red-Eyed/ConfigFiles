# ConfigFiles

## How to install

Clone repository:
`git clone https://github.com/Red-Eyed/ConfigFiles`
`./ConfigFiles/install`

Use `./ConfigFiles/install -h` to get help

The launcher requires only Python 3 and defaults to headless installation on
servers. Select a script with `-s`; pass its arguments after `--`:

```bash
./install -s install_earlyoom -- diagnose
```

For Docker/Podman builds running as root, explicitly enable the bundled sudo shim:

```bash
./install --force_superuser
```

The Python launcher lives in `installer/`: `cli.py` parses arguments,
`scripts.py` discovers shell installers, and `runner.py` manages execution.
Run its isolated tests with `uv run --with pytest pytest installer/tests`.

## Memory-pressure protection with earlyoom

Configure earlyoom to terminate memory-heavy process groups before the host
runs out of available memory:

```bash
./install -s install_earlyoom
```

Preview, inspect, or uninstall it with an explicit action after `--`:

```bash
./install -s install_earlyoom -- dry-run
./install -s install_earlyoom -- diagnose
./install -s install_earlyoom -- uninstall
```

Pass configurable settings through the environment; the wrapper forwards these
settings through sudo:

```bash
EARLYOOM_TERM=20 EARLYOOM_KILL=15 ./install -s install_earlyoom
```

This starts earlyoom with process-group killing and RAM-based thresholds.
See [earlyoom setup and options](docs/earlyoom.md).

## Import shell history into Fish

The repository Fish config automatically imports saved `~/.zsh_history` and
`~/.bash_history` on interactive startup. It runs quietly and checks file metadata
first, so unchanged history is not scanned again. Changed files are parsed in a
background Fish process, keeping the prompt responsive; imported commands become
available when the worker finishes. No Bash or Zsh wrappers are required.
Commands still buffered in another shell are imported after that shell saves them.

Private Fish sessions and custom history sessions skip the import. Disable it
with `set -U fish_import_history 0`. For custom source paths, set
`fish_import_zsh_history` or `fish_import_bash_history` in Fish before the startup
call. Timestamped Bash history preserves multiline entries; without timestamps,
each physical line is treated as a command. The first existing Fish history is
backed up as `fish_history.before-shell-import` in the Fish data directory.
The importer uses Fish builtins, with no Bash script or embedded awk. Fish handles
history locking and persistence; the importer never replaces the history file.
Imports skip commands already in Fish history and preserve multiline commands,
but imported entries receive import-time timestamps. Commands are imported
verbatim, without translating shell syntax to Fish. Failed or interrupted imports
are retried on a later startup; the cache is updated only after verifying saved
entries in a fresh Fish process. Errors are recorded in
`.shell-history-import-state.log` in the Fish data directory.

