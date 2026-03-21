# borg-backup-helper

Sprache: 🇩🇪 Deutsch | [🇬🇧 English](README.md)

`borg-backup-helper` ist ein Bash-basiertes Wrapper-Skript für [BorgBackup](https://www.borgbackup.org/), das den täglichen Einsatz einfacher, konsistenter und besser automatisierbar macht.

Statt lange `borg`-Befehle und Umgebungsvariablen bei jedem Lauf neu zusammenzustellen, definierst du einmal ein Config-Set (das auch in Unterverzeichnissen gruppiert werden kann) und nutzt einen zentralen Einstiegspunkt.

## Motivation

Borg ist sehr leistungsfähig, benötigt im Alltag aber oft wiederkehrende Vorbereitung:

- Repository-URL und SSH-Verbindungsparameter
- Passphrase-Handling
- Include-/Exclude-Dateien
- Konventionen für Archivnamen
- Aufbewahrungsregeln (Retention) für `prune`

Dieses Projekt bündelt diese Einstellungen in wiederverwendbaren Konfigurationsdateien und bietet Subcommands für den kompletten Lebenszyklus (init, create, list, extract, prune, compact usw.).

## Was das Tool macht

- Kapselt häufige `borg`-Operationen hinter einer einheitlichen CLI.
- Lädt Repository- und Authentifizierungsdaten aus einer Config-Datei.
- Unterstützt lokale und entfernte Repositories.
- Nutzt standardmäßig Include-/Exclude-Dateien bei `create`.
- Unterstützt Retention-Defaults in der Config für `prune`.
- Bietet standardisierte Ergebnis-Ausgabe über `bin/result.sh`.

## Repository-Struktur


```text
.
├── bin
│   ├── borg-backup-helper.sh
│   ├── cmd
│   │   └── {Kommando-spezifische Wrapper}.sh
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

- `bin/borg-backup-helper.sh` – Haupt-Einstiegspunkt
- `bin/cmd/*.sh` – Kommando-spezifische Wrapper (oben kompakt dargestellt)
- `bin/result.sh` – einheitliche Ergebnisausgabe
- `config/template.*` – Vorlagen für Konfiguration, Include/Exclude und Passphrase
- `config/<unterverzeichnis>/*` – Config-Sets können zur besseren Organisation in Unterverzeichnissen gruppiert werden (z. B. nach Umgebung, Kunde oder Servergruppe)
- `templates/borghelper_aliases.sh.template` – Vorlage zum Erzeugen von Shell-Aliasen pro Config-Set

## Voraussetzungen

- Bash
- BorgBackup (`borg` im `$PATH`)
- `getopt`, `realpath`, `ssh`
- Für Remote-Repositories: SSH-Key-Authentifizierung empfohlen

## Schnellstart

### 1) Config-Set anlegen


Templates kopieren und einen Config-Set-Namen wählen. Config-Sets können auch in Unterverzeichnissen gruppiert werden (z. B. `config/config-set-1/myserver_remote.cnf`).

Beispielname: `myserver_remote` oder als Unterverzeichnis: `config-set-1/myserver_remote`

Dateien in `config/` oder einem Unterverzeichnis anlegen:

- `myserver_remote.cnf` (oder `config-set-1/myserver_remote.cnf`)
- `myserver_remote.lst` (oder `config-set-1/myserver_remote.lst`)
- `myserver_remote.excludes` (oder `config-set-1/myserver_remote.excludes`)
- `myserver_remote.passwd` (oder `config-set-1/myserver_remote.passwd`)

Bedeutung der einzelnen Dateien:

- `.cnf` - Hauptkonfiguration: Repository-Ziel, SSH-Einstellungen, Archivnamen, Retention-Defaults und Borg-Umgebungsvariablen
- `.lst` - Borg-Pattern-Datei fuer `--patterns-from`; definiert Backup-Wurzeln sowie Include- oder Exclude-Regeln fuer `create`
- `.excludes` - Borg-Exclude-Datei fuer `--exclude-from`; enthaelt zusaetzliche reine Exclude-Pattern, jeweils eine Zeile pro Pattern
- `.passwd` - Repository-Passphrase im Klartext, die ueber `BORG_PASSCOMMAND` gelesen wird

Du kannst `CONFIG_SET=` daher weglassen, wenn die Datei entsprechend benannt ist oder wenn du pro-Set-Unterordner benutzt (z. B. `config/config-set-1/myserver_remote.cnf` ergibt `CONFIG_SET=myserver_remote`).

### 2) Config-Werte setzen

`config/myserver_remote.cnf` mindestens mit folgenden Werten füllen:

- `user=...`
- `host=...`
- `port=22`
- `identity=/pfad/zum/ssh_key`
- `target=./$(hostname)` (oder eigener Zielpfad)

Hinweis: `CONFIG_SET` ist optional. Wenn es leer bleibt, wird der Config-Set-Name aus dem Dateinamen abgeleitet (z. B. `myserver_remote.cnf` → `CONFIG_SET=myserver_remote`).
Du kannst `CONFIG_SET=` daher weglassen, wenn die Datei entsprechend benannt ist oder wenn du pro-Set-Unterordner benutzt (z. B. `config/config-set-1/myserver_remote.cnf` ergibt `CONFIG_SET=myserver_remote`).

Das Skript berechnet/exportiert daraus:

- `BORG_RSH`
- `BORG_PASSCOMMAND`
- `BORG_REPO`
- `ARCHIVE_NAME`
- `PATTERNFILE`
- `EXCLUDEFILE`

### 3) Repository-Passphrase-Datei befüllen

Die Borg-Repository-Passphrase in diese Datei schreiben:

- `config/myserver_remote.passwd`

Datei absichern:

```bash
chmod 600 config/myserver_remote.passwd
```

### 4) Repository initialisieren

```bash
./bin/borg-backup-helper.sh --config-file ./config/myserver_remote.cnf init --encryption repokey-blake2
```

### 5) Backup erstellen

```bash
./bin/borg-backup-helper.sh --config-file ./config/myserver_remote.cnf create --path /etc --path /home
```

### 6) Prune + Compact

```bash
./bin/borg-backup-helper.sh --config-file ./config/myserver_remote.cnf prune --keep-daily 7 --keep-weekly 4 --keep-monthly 6
./bin/borg-backup-helper.sh --config-file ./config/myserver_remote.cnf compact
```

## Allgemeine Syntax

```bash
./bin/borg-backup-helper.sh --config-file <config_file> <command> [command options]
```

`--config-file` ist verpflichtend.

## Optionale Shell-Aliase (bash/zsh)

Das Template `templates/borghelper_aliases.sh.template` erzeugt kurze Aliase pro Config-Set, damit du `--config-file` nicht bei jedem Aufruf tippen musst.

### 1) Template an einen benutzereigenen Ort kopieren

```bash
mkdir -p ~/.config/borg-backup-helper
cp ./templates/borghelper_aliases.sh.template ~/.config/borg-backup-helper/aliases.sh
chmod 600 ~/.config/borg-backup-helper/aliases.sh
```

### 2) Pfade und Profil-Blöcke konfigurieren

`~/.config/borg-backup-helper/aliases.sh` bearbeiten und setzen:

- `BORG_HELPER_BIN` auf den absoluten Pfad zu `borg-backup-helper.sh`
- `BORG_CONFIG_BASE` auf den absoluten Pfad zum `config`-Verzeichnis

Dann pro Config-Set eine `borg_define_alias_block`-Zeile anlegen:

```bash
# alias_prefix      config_rel
borg_define_alias_block borg_target1 config-set-1
borg_define_alias_block borg_target2 config-set-2
```

So funktioniert `config_rel`:

- Für `config/config-set-1/config-set-1.cnf` verwende `config-set-1`
- Das Template bildet `${BORG_CONFIG_BASE}/${config_rel}/${config_rel}.cnf`

### 3) In die Shell-Startdatei integrieren

Für `~/.bashrc`:

```bash
[ -f "$HOME/.config/borg-backup-helper/aliases.sh" ] && source "$HOME/.config/borg-backup-helper/aliases.sh"
```

Für `~/.zshrc`:

```bash
[ -f "$HOME/.config/borg-backup-helper/aliases.sh" ] && source "$HOME/.config/borg-backup-helper/aliases.sh"
```

Shell neu laden:

```bash
source ~/.bashrc   # oder: source ~/.zshrc
```

### 4) Generierte Aliase verwenden

Beispiele für das Prefix `borg_target1`:

Variante A - Basis-Alias + Kommando:

```bash
borg_target1 create
borg_target1 prune
borg_target1 list
```

Variante B - Vordefinierte Kommando-Aliase:

```bash
borg_target1_create --path /etc --path /home
borg_target1_prune --keep-daily 7 --keep-weekly 4 --keep-monthly 6
borg_target1_list
```

`borg_target1` allein startet den Helper mit dem gewaehlten Config-Set.

Hinweise:

- Die Alias-Namen werden aus `BORG_OPS` im Template erzeugt.
- Ein Profil deaktivierst du, indem du die zugehörige `borg_define_alias_block`-Zeile auskommentierst.
- Weitere Profile fügst du durch zusätzliche `borg_define_alias_block`-Zeilen hinzu.

## Verfügbare Kommandos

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

Kommando-spezifische Hilfe:

```bash
./bin/borg-backup-helper.sh --config-file ./config/myserver_remote.cnf <command> --help
```

## Konfiguration für eigene Anforderungen

### Dateien eines Config-Sets

Ein Config-Set besteht normalerweise aus vier Dateien mit demselben Basisnamen:

- `<CONFIG_SET>.cnf`
- `<CONFIG_SET>.lst`
- `<CONFIG_SET>.excludes`
- `<CONFIG_SET>.passwd`

Der Helper loest alle diese Dateien relativ zum Verzeichnis der ausgewaehlten Config-Datei auf:

- `PASSWD_FILE=${CONFIG_DIR}/${CONFIG_SET}.passwd`
- `PATTERNFILE=${CONFIG_DIR}/${CONFIG_SET}.lst`
- `EXCLUDEFILE=${CONFIG_DIR}/${CONFIG_SET}.excludes`

Dadurch bleibt ein Config-Set in einem eigenen Unterverzeichnis sauber gekapselt.

### `.cnf` - Hauptkonfiguration des Helpers

In dieser Datei definierst du, wie der Helper das Repository erreicht und verwendet:

- Remote-Setup: `user`, `host`, `port`, `identity`, `target`
- Lokales Setup: `target_local`
- Archivnamen: `ARCHIVE_NAME`
- Retention-Defaults fuer `prune`: `KEEP_*`
- Lokale Borg-Metadatenverzeichnisse: `BORG_BASE_DIR`, `BORG_CACHE_DIR`, `BORG_CONFIG_DIR`, `BORG_SECURITY_DIR`, `BORG_KEYS_DIR`
- Debugging: `S_DEBUG_GLOBAL`

Der Helper leitet daraus `BORG_RSH`, `BORG_PASSCOMMAND`, `BORG_REPO`, `PATTERNFILE` und `EXCLUDEFILE` ab.

### `.lst` - Datei fuer Backup-Wurzeln und Includes

Diese Datei wird an Borg als Pattern-Datei via `--patterns-from` uebergeben.

Damit definierst du:

- in welche Wurzelpfade Borg rekursiv hineinlaufen soll
- welcher Pattern-Stil standardmaessig verwendet wird
- optionale Include- und Exclude-Regeln fuer die Backup-Auswahl

Das Template verwendet Borgs Pattern-Datei-Syntax, zum Beispiel:

- `P sh` setzt Shell-Pattern als Standardstil
- `R /etc` fuegt `/etc` als Rekursionswurzel hinzu
- weitere `R`-Zeilen erweitern die Liste der obersten Backup-Pfade

Wichtig:

- `.lst` ist der richtige Ort fuer Backup-Wurzeln wie `/etc`, `/home`, `/var`
- die Datei kann sowohl Includes als auch Excludes enthalten, wenn du eine geordnete Pattern-Liste brauchst
- fachlich gilt hier Borg `patterns-from`, also ist `borg help patterns` die passende Referenz

### `.excludes` - Datei nur fuer Ausschluesse

Diese Datei wird an Borg als `--exclude-from` uebergeben und enthaelt pro Zeile genau ein Exclude-Pattern.

Typische Inhalte sind zum Beispiel:

- Caches
- Downloads
- temporaere Dateien
- Log-Verzeichnisse
- transiente Datenbank-WAL-Dateien

Wichtig:

- `.excludes` ist nur fuer Ausschluesse gedacht; anders als `.lst` definiert sie keine Backup-Wurzeln
- Borg ignoriert Leerzeilen und Zeilen, die mit `#` beginnen, daher sind Kommentare problemlos moeglich
- die Datei kann Borg-Praefixe wie `re:` oder `fm:` verwenden
- die Pattern muessen zu archivierten Pfaden passen, die normalerweise nicht mit `/` beginnen

Praktisch bedeutet das:

- mit `.lst` definierst du, was grundsaetzlich fuer das Backup betrachtet wird
- mit `.excludes` entfernst du daraus stoerende oder fluechtige Pfade

Zum sicheren Testen der Regeln eignet sich ein Dry-Run mit Dateiliste, zum Beispiel:

```bash
./bin/borg-backup-helper.sh --config-file ./config/myserver_remote.cnf create --dry-run --list
```

### `.passwd` - Repository-Passphrase-Datei

Diese Datei enthaelt die Repository-Passphrase im Klartext, normalerweise in einer einzelnen Zeile.

Wichtig:

- sie wird ueber `BORG_PASSCOMMAND="cat ${PASSWD_FILE}"` gelesen
- sie sollte mit restriktiven Rechten geschuetzt werden
- sie sollte nicht versioniert werden

### Remote-Repository

In der `.cnf`:

- `user`, `host`, `port`, `identity` steuern den SSH-Transport.
- `target` definiert den Zielpfad des Borg-Repositories.
- Ergebnisformat der Repository-URL:
  - `ssh://<user>@<host>/<target>`

### Lokales Repository

Für ein lokales Ziel `BORG_REPO` in der Konfiguration auf einen lokalen Pfad setzen (siehe auskommentierten lokalen Abschnitt im Template).

### Archivnamen

Standardname:

- `$(hostname)-$(date +%Y%m%d-%H%M)`

Kann beim `create`-Aufruf überschrieben werden.

### Include-/Exclude-Verhalten

`create` nutzt standardmäßig:

- `PATTERNFILE` aus `<CONFIG_SET>.lst`
- `EXCLUDEFILE` aus `<CONFIG_SET>.excludes`

Diese Dateien für Host-/Anwendungs-spezifische Regeln anpassen.

### Retention-Defaults

In `.cnf` definierbar:

- `KEEP_WITHIN`
- `KEEP_LAST`
- `KEEP_MINUTELY`
- `KEEP_HOURLY`
- `KEEP_DAILY`
- `KEEP_WEEKLY`
- `KEEP_MONTHLY`
- `KEEP_YEARLY`

Danach kann `prune` mit weniger Flags gestartet werden.

### Debugging

In `.cnf` setzen:

```bash
S_DEBUG_GLOBAL="true"
```

Aktiviert Debug-Ausgaben in den Wrapper-Skripten.

## Empfohlener Betriebsablauf

1. Einmal `init` (mit Verschlüsselung).
2. Regelmäßig `create` ausführen (cron/systemd timer).
3. Mit `prune` nach Aufbewahrungsregeln bereinigen.
4. Mit `compact` Speicher freigeben.
5. Regelmäßig `check` für Integritätsprüfung laufen lassen.
6. Schlüssel mit `key --export` sichern und sicher aufbewahren.

## Sicherheitshinweise

- `.passwd`-Dateien streng schützen (`chmod 600`).
- SSH-Private Keys sicher verwahren.
- Offline-Kopie des Key-Exports (`key --export`) aufbewahren.
- Schreibrechte auf Config-Dateien einschränken, da sie per Shell `source` geladen werden.

Empfohlene Rechte für alle Config-Dateien:

```bash
chmod 700 ./config
chmod 600 ./config/*.cnf ./config/*.lst ./config/*.excludes ./config/*.passwd
```

## FAQ

### Kann die Storage-Quota nachträglich geändert werden?

Nein. `--storage-quota` wird bei `borg init` gesetzt und nicht nachträglich „in-place“ geändert.

### Was passiert, wenn die Quota erreicht ist?

Borg löscht nicht automatisch alte Archive. Schreiboperationen schlagen fehl, bis Speicher freigemacht wird (z. B. `prune` + `compact` oder manuelles Löschen).

### Welche Verschlüsselung ist empfohlen?

Für moderne Borg-Versionen:

- `repokey-blake2`

`repokey` nur nutzen, wenn alte Borg-Versionen ohne BLAKE2-Kompatibilität unterstützt werden müssen.

## Automatisierungsbeispiel (cron)

```bash
# Tägliches Backup
0 2 * * * /pfad/zu/borg-backup-helper/bin/borg-backup-helper.sh --config-file /pfad/zu/borg-backup-helper/config/myserver_remote.cnf create --path /etc --path /home

# Tägliches Prune + Compact
30 2 * * * /pfad/zu/borg-backup-helper/bin/borg-backup-helper.sh --config-file /pfad/zu/borg-backup-helper/config/myserver_remote.cnf prune --keep-daily 7 --keep-weekly 4 --keep-monthly 6
45 2 * * * /pfad/zu/borg-backup-helper/bin/borg-backup-helper.sh --config-file /pfad/zu/borg-backup-helper/config/myserver_remote.cnf compact
```

## Bekannte Stolpersteine

- `delete`/`prune` geben Speicherplatz nicht sofort frei; danach `compact` ausführen.
- `break-lock` nur verwenden, wenn sicher kein anderer Prozess auf das Repository zugreift.
- `upgrade --inplace` ist riskant und sollte nur mit Vorsicht und Backup verwendet werden.

## Lizenz

Dieses Projekt ist unter der MIT-Lizenz lizenziert. Siehe [LICENSE](LICENSE).

## Lage der Config-Datei und `CONFIG_SET`

Wenn `CONFIG_SET` in einer `.cnf` leer bleibt, wird der Config-Set-Name nun
aus dem Dateinamen der Config selbst abgeleitet. Beim Sourcen der Datei sind
folgende Variablen verfügbar:

- `CONFIG_FILE`: absoluter Pfad zur gesourcten Config-Datei
- `CONFIG_DIR`: Verzeichnis, das die Config-Datei enthält
- `CONFIG_SET`: Basisname der Config-Datei (Dateiname ohne Endung)

Du kannst auch jedes Config-Set in einem eigenen Unterordner ablegen. Der
Helper nutzt das Verzeichnis der Config-Datei (`CONFIG_DIR`) zum Auflösen der
zugehörigen Dateien, sodass das folgende Layout unterstützt und für die
Trennung empfohlen wird:

```
config/
└── config-set-1/
  ├── config-set-1.cnf
  ├── config-set-1.lst
  ├── config-set-1.excludes
  └── config-set-1.passwd
```

Beim Sourcen von `config/config-set-1/config-set-1.cnf` werden die Variablen:

- `CONFIG_DIR=config/config-set-1`
- `CONFIG_SET=config-set-1`

Der Helper verwendet `${CONFIG_DIR}/${CONFIG_SET}.*` (z. B. `.passwd`, `.lst`, `.excludes`)
zur Lokalisierung der zugehörigen Dateien. Das macht Configs unabhängig vom
aktuellen Arbeitsverzeichnis des Aufrufers und erlaubt eine saubere
pro-Set-Trennung.

Das macht die Config unabhängig vom aktuellen Arbeitsverzeichnis des Aufrufers
und erlaubt, dass die zugehörigen Dateien neben der `.cnf` liegen.
