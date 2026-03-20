# borg-backup-helper

Language: 🇬🇧 English | [🇩🇪 Deutsch](README.de.md)

`borg-backup-helper` is a Bash-based command wrapper around [BorgBackup](https://www.borgbackup.org/) that makes day-to-day backup operations easier, more consistent, and easier to automate.

Instead of remembering long `borg` commands and environment variables for every run, you define one config set and call a single entrypoint script.

## Motivation

Borg is powerful, but practical usage often requires repetitive setup:

- repository URL and SSH connection options
- passphrase handling
- include/exclude pattern files
- archive naming conventions
- prune retention options

This project puts those settings into reusable config files and provides subcommands for common lifecycle operations (init, create, list, extract, prune, compact, etc.).

## What it does

- Wraps common `borg` commands behind one command interface.
- Loads repository and authentication settings from a config file.
- Supports local and remote repositories.
- Applies include and exclude pattern files by default for backup creation.
- Supports retention defaults in config for `prune`.
- Includes helper output formatting via `bin/result.sh`.

## Repository layout

```text
.
├── bin
│   ├── borg-backup-helper.sh
│   ├── cmd
│   │   └── {command-specific wrappers}.sh
│   └── result.sh
└── config
	├── template.cnf
	├── template.excludes
	├── template.lst
	└── template.passwd
```

- `bin/borg-backup-helper.sh` – main entrypoint
- `bin/cmd/*.sh` – command-specific wrappers (compactly shown above)
- `bin/result.sh` – standardized result output
- `config/template.*` – config, include/exclude, and passphrase templates

## Requirements

- Bash
- BorgBackup (`borg` in `$PATH`)
- `getopt`, `realpath`, `ssh`
- For remote repositories: SSH key-based authentication recommended

## Quick start

### 1) Prepare a config set

Copy templates and choose a config set name.

Example config set name: `myserver_remote`

Create files in `config/`:

- `myserver_remote.cnf`
- `myserver_remote.lst`
- `myserver_remote.excludes`
- `myserver_remote.passwd`

### 2) Fill config values

Edit `config/myserver_remote.cnf` and set at least:

- `user=...`
- `host=...`
- `port=22`
- `identity=/path/to/ssh_key`
- `target=./$(hostname)` (or custom target)

Note: `CONFIG_SET` is optional. If left empty it will be derived from the
config filename (for example `myserver_remote.cnf` will yield
`CONFIG_SET=myserver_remote`). You can therefore omit `CONFIG_SET=` when the
config file is named accordingly or when using per-config subfolders.

The script computes and exports:

- `BORG_RSH`
- `BORG_PASSCOMMAND`
- `BORG_REPO`
- `ARCHIVE_NAME`
- `PATTERNFILE`
- `EXCLUDEFILE`

### 3) Set repository passphrase file

Put the Borg repository passphrase into:

- `config/myserver_remote.passwd`

Protect it:

```bash
chmod 600 config/myserver_remote.passwd
```

### 4) Initialize a repository

```bash
./bin/borg-backup-helper.sh --config-file ./config/myserver_remote.cnf init --encryption repokey-blake2
```

### 5) Create a backup

```bash
./bin/borg-backup-helper.sh --config-file ./config/myserver_remote.cnf create --path /etc --path /home
```

### 6) Prune + compact

```bash
./bin/borg-backup-helper.sh --config-file ./config/myserver_remote.cnf prune --keep-daily 7 --keep-weekly 4 --keep-monthly 6
./bin/borg-backup-helper.sh --config-file ./config/myserver_remote.cnf compact
```

## Main command syntax

```bash
./bin/borg-backup-helper.sh --config-file <config_file> <command> [command options]
```

`--config-file` is mandatory.

## Available commands

- `benchmark`
- `check`
- `compact`
- `config`
- `create`
- `delete`
- `diff`
- `extract`
- `info`
- `init`
- `key`
- `list`
- `with-lock`
- `break-lock`
- `mount`
- `umount`
- `prune`
- `rename`
- `export-tar`
- `import-tar`
- `upgrade`

For command-specific options:

```bash
./bin/borg-backup-helper.sh --config-file ./config/myserver_remote.cnf <command> --help
```

## Configuration details for custom needs

### Remote repository setup

In `.cnf`:

- `user`, `host`, `port`, `identity` control SSH transport.
- `target` controls remote Borg repo location.
- Resulting repo URL format:
	- `ssh://<user>@<host>/<target>`

### Local repository setup

Use a local path by setting `BORG_REPO` to local target in your config (see commented local section in template).

### Archive naming

Default archive name is:

- `$(hostname)-$(date +%Y-%m-%d-%H%M%S)`

You can override with command arguments in `create`.

### Include/exclude behavior

By default, `create` uses:

- `PATTERNFILE` from `<CONFIG_SET>.lst`
- `EXCLUDEFILE` from `<CONFIG_SET>.excludes`

Adjust these files to match your host layout and policy.

### Retention defaults

You can define prune defaults in `.cnf`:

- `KEEP_WITHIN`
- `KEEP_LAST`
- `KEEP_MINUTELY`
- `KEEP_HOURLY`
- `KEEP_DAILY`
- `KEEP_WEEKLY`
- `KEEP_MONTHLY`
- `KEEP_YEARLY`

Then run `prune` without repeating all retention flags every time.

### Debugging

Set in `.cnf`:

```bash
S_DEBUG_GLOBAL="true"
```

This enables debug output in wrapper scripts.

## Recommended operational workflow

1. `init` once (with encryption).
2. Run `create` regularly (cron/systemd timer).
3. Run `prune` with retention policy.
4. Run `compact` to reclaim space after deletions.
5. Run `check` periodically for integrity.
6. Export key backup using `key --export` and store it safely.

## Security notes

- Store `.passwd` files with strict permissions (`chmod 600`).
- Keep SSH private keys secure.
- Keep an offline copy of key export (`key --export`).
- Restrict write access to config files because they are sourced by shell.

Recommended permissions for all config files:

```bash
chmod 700 ./config
chmod 600 ./config/*.cnf ./config/*.lst ./config/*.excludes ./config/*.passwd
```

## FAQ

### Can storage quota be changed after repository creation?

No. `--storage-quota` is set at `borg init` time and is not adjusted in-place later.

### What happens when quota is reached?

Borg does not auto-delete old archives. Write operations fail until you free space (e.g., `prune` + `compact`, or delete archives/repo data).

### Which encryption mode is recommended?

For modern Borg versions, use:

- `repokey-blake2`

Use `repokey` only if you need compatibility with older Borg versions that do not support BLAKE2.

## Example automation (cron)

```bash
# Daily backup
0 2 * * * /path/to/borg-backup-helper/bin/borg-backup-helper.sh --config-file /path/to/borg-backup-helper/config/myserver_remote.cnf create --path /etc --path /home

# Daily prune + compact
30 2 * * * /path/to/borg-backup-helper/bin/borg-backup-helper.sh --config-file /path/to/borg-backup-helper/config/myserver_remote.cnf prune --keep-daily 7 --keep-weekly 4 --keep-monthly 6
45 2 * * * /path/to/borg-backup-helper/bin/borg-backup-helper.sh --config-file /path/to/borg-backup-helper/config/myserver_remote.cnf compact
```

## Known caveats

- `delete`/`prune` do not immediately free repository disk space; run `compact`.
- `break-lock` should only be used if you are sure no other process is using the repository.
- `upgrade --inplace` can be risky and should be used with caution and backups.

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE).

## Config file location and `CONFIG_SET`

If `CONFIG_SET` is left empty in a `.cnf`, the helper will now derive the
config set name from the config file itself. When a config is sourced the
following variables are available:

- `CONFIG_FILE`: absolute path to the sourced config file
- `CONFIG_DIR`: directory containing the config file
- `CONFIG_SET`: the base filename of the config (filename without extension)

This means you can place multiple config sets alongside each other in the
`config/` directory and omit `CONFIG_SET=` inside the file. For example,
`config/backup_host1_on_server_x.cnf` will provide `CONFIG_SET=backup_host1_on_server_x`.

You can also organize each config set in its own subfolder. The helper will
use the config file's directory (`CONFIG_DIR`) when resolving related files,
so the following layout is supported and recommended for per-set isolation:

```
config/
└── config-set-1/
	├── config-set-1.cnf
	├── config-set-1.lst
	├── config-set-1.excludes
	└── config-set-1.passwd
```

When sourcing `config/config-set-1/config-set-1.cnf` the variables will be:

- `CONFIG_DIR=config/config-set-1`
- `CONFIG_SET=config-set-1`

The helper uses `${CONFIG_DIR}/${CONFIG_SET}.*` (e.g. `.passwd`, `.lst`, `.excludes`) to
locate the per-set files. This makes configs independent of the caller's
current working directory and allows clean per-set separation.
