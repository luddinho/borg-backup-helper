# borg-backup-helper

Language: 🇬🇧 English | [🇩🇪 Deutsch](README.de.md)

`borg-backup-helper` is a Bash-based command wrapper around [BorgBackup](https://www.borgbackup.org/) that makes day-to-day backup operations easier, more consistent, and easier to automate.

Instead of remembering long `borg` commands and environment variables for every run, you define one config set (which can also be organized in subdirectories) and call a single entrypoint script.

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
├── config
│   ├── template.cnf
│   ├── template.excludes
│   ├── template.lst
│   ├── template.passwd
│   └── config-set-1/
│       ├── server1.cnf
│       ├── server1.lst
│       ├── server1.excludes
│       └── server1.passwd
└── templates
    └── borghelper_aliases.sh.template
```

- `bin/borg-backup-helper.sh` – main entrypoint
- `bin/cmd/*.sh` – command-specific wrappers (compactly shown above)
- `bin/result.sh` – standardized result output
- `config/template.*` – config, include/exclude, and passphrase templates
- `config/<subdir>/*` – config sets can be clustered in subdirectories for organization (e.g., by environment, customer, or server group)
- `templates/borghelper_aliases.sh.template` – template for generating per-config shell aliases

## Requirements

- Bash
- BorgBackup (`borg` in `$PATH`)
- `getopt`, `realpath`, `ssh`
- For remote repositories: SSH key-based authentication recommended

## Quick start

### 1) Prepare a config set


Copy templates and choose a config set name. Config sets can also be grouped in subdirectories (e.g., `config/config-set-1/myserver_remote.cnf`).

Example config set name: `myserver_remote` or as a subdirectory: `config-set-1/myserver_remote`

Create files in `config/` or a subdirectory:

- `myserver_remote.cnf` (or `config-set-1/myserver_remote.cnf`)
- `myserver_remote.lst` (or `config-set-1/myserver_remote.lst`)
- `myserver_remote.excludes` (or `config-set-1/myserver_remote.excludes`)
- `myserver_remote.passwd` (or `config-set-1/myserver_remote.passwd`)

Purpose of each file:

- `.cnf` - main configuration: repository target, SSH settings, archive naming, retention defaults, and Borg environment overrides
- `.lst` - Borg patterns file used as `--patterns-from`; defines backup roots and include or exclude rules for `create`
- `.excludes` - Borg exclude file used as `--exclude-from`; contains additional exclude-only patterns, one per line
- `.passwd` - plain-text repository passphrase read by `BORG_PASSCOMMAND`

You can therefore omit `CONFIG_SET=` when the config file is named accordingly or when using per-config subfolders (e.g., `config/config-set-1/myserver_remote.cnf` will yield `CONFIG_SET=myserver_remote`).

### 2) Fill config values

Edit `config/myserver_remote.cnf` and set at least:

- `user=...`
- `host=...`
- `port=22`
- `identity=/path/to/ssh_key`
- `target=./$(hostname)` (or custom target)

Note: `CONFIG_SET` is optional. If left empty it will be derived from the config filename (for example `myserver_remote.cnf` will yield `CONFIG_SET=myserver_remote`).
You can therefore omit `CONFIG_SET=` when the config file is named accordingly or when using per-config subfolders (e.g., `config/config-set-1/myserver_remote.cnf` will yield `CONFIG_SET=myserver_remote`).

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

## Optional shell aliases (bash/zsh)

The template `templates/borghelper_aliases.sh.template` helps you create short aliases per config set, so you do not need to type `--config-file` for every command.

### 1) Copy the template to a user-owned location

```bash
mkdir -p ~/.config/borg-backup-helper
cp ./templates/borghelper_aliases.sh.template ~/.config/borg-backup-helper/aliases.sh
chmod 600 ~/.config/borg-backup-helper/aliases.sh
```

### 2) Configure paths and profile blocks

Edit `~/.config/borg-backup-helper/aliases.sh` and set:

- `BORG_HELPER_BIN` to your absolute `borg-backup-helper.sh` path
- `BORG_CONFIG_BASE` to your absolute `config` directory path

Then define one `borg_define_alias_block` line per config set:

```bash
# alias_prefix      config_rel
borg_define_alias_block borg_target1 config-set-1
borg_define_alias_block borg_target2 config-set-2
```

How `config_rel` works:

- For `config/config-set-1/config-set-1.cnf`, use `config-set-1`
- The template resolves `${BORG_CONFIG_BASE}/${config_rel}/${config_rel}.cnf`

### 3) Integrate into your shell startup

For `~/.bashrc`:

```bash
[ -f "$HOME/.config/borg-backup-helper/aliases.sh" ] && source "$HOME/.config/borg-backup-helper/aliases.sh"
```

For `~/.zshrc`:

```bash
[ -f "$HOME/.config/borg-backup-helper/aliases.sh" ] && source "$HOME/.config/borg-backup-helper/aliases.sh"
```

Reload your shell:

```bash
source ~/.bashrc   # or: source ~/.zshrc
```

### 4) Use the generated aliases

Examples for prefix `borg_target1`:

Style A - base alias + command:

```bash
borg_target1 create
borg_target1 prune
borg_target1 list
```

Style B - predefined command aliases:

```bash
borg_target1_create --path /etc --path /home
borg_target1_prune --keep-daily 7 --keep-weekly 4 --keep-monthly 6
borg_target1_list
```

`borg_target1` alone runs the helper with the selected config.

Notes:

- Alias names are generated from `BORG_OPS` in the template.
- Disable one profile by commenting out its `borg_define_alias_block` line.
- Add more profiles by adding more `borg_define_alias_block` lines.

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

### Config set files

Each config set is normally made of four files with the same base name:

- `<CONFIG_SET>.cnf`
- `<CONFIG_SET>.lst`
- `<CONFIG_SET>.excludes`
- `<CONFIG_SET>.passwd`

The helper resolves all of them relative to the selected config file directory:

- `PASSWD_FILE=${CONFIG_DIR}/${CONFIG_SET}.passwd`
- `PATTERNFILE=${CONFIG_DIR}/${CONFIG_SET}.lst`
- `EXCLUDEFILE=${CONFIG_DIR}/${CONFIG_SET}.excludes`

This means a config set stays self-contained when you place it in its own subdirectory.

### `.cnf` - main helper configuration

Use this file to define how the helper should reach and operate on the repository:

- remote setup: `user`, `host`, `port`, `identity`, `target`
- local setup: `target_local`
- archive naming: `ARCHIVE_NAME`
- retention defaults for `prune`: `KEEP_*`
- Borg local metadata directories: `BORG_BASE_DIR`, `BORG_CACHE_DIR`, `BORG_CONFIG_DIR`, `BORG_SECURITY_DIR`, `BORG_KEYS_DIR`
- debugging: `S_DEBUG_GLOBAL`

The helper derives `BORG_RSH`, `BORG_PASSCOMMAND`, `BORG_REPO`, `PATTERNFILE`, and `EXCLUDEFILE` from this file.

### `.lst` - include and root definition file

This file is passed to Borg as a patterns file via `--patterns-from`.

Use it to define:

- which root paths Borg should recurse into
- which pattern style should be used by default
- optional include and exclude rules for backup selection

The template uses Borg's pattern-file syntax, for example:

- `P sh` sets the default pattern style to shell-style patterns
- `R /etc` adds `/etc` as a recursion root
- more `R` lines add more top-level paths to the backup

Important behavior:

- `.lst` is the right place for defining backup roots such as `/etc`, `/home`, `/var`
- it can contain both includes and excludes when you want one ordered pattern set
- it follows Borg `patterns-from` semantics, so `borg help patterns` is the relevant reference

### `.excludes` - exclude-only file

This file is passed to Borg as `--exclude-from` and contains one exclude pattern per line.

Use it for paths you never want in the archive, for example:

- caches
- downloads
- temporary files
- log directories
- transient database WAL files

Important behavior:

- `.excludes` is exclude-only; unlike `.lst`, it does not define recursion roots
- Borg trims empty lines and lines beginning with `#`, so comments are safe here
- the file can use Borg pattern prefixes such as `re:` or `fm:`
- patterns must match archived paths, which usually do not start with `/`

In practice:

- use `.lst` to say what should be considered for backup
- use `.excludes` to remove noisy or transient paths from that set

To validate your rules safely, run `create` with Borg dry-run style output, for example:

```bash
./bin/borg-backup-helper.sh --config-file ./config/myserver_remote.cnf create --dry-run --list
```

### `.passwd` - repository passphrase file

This file contains the repository passphrase as plain text, typically a single line.

Important behavior:

- it is read by `BORG_PASSCOMMAND="cat ${PASSWD_FILE}"`
- it should be protected with strict permissions
- it should not be committed to version control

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

- `$(hostname)-$(date +%Y%m%d-%H%M)`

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
