#!/bin/bash
[ "$S_DEBUG_GLOBAL" = true ] && S_DEBUG=true || S_DEBUG=false

# Debugging function
debug_info() {
    printf "\n"
    printf "Debugging information"
    printf "\n"
    printf -- "------------------------------------------------------------------------------\n"
    printf "FILE:       %-10s" "$(basename "$0")"
    printf "\n"
    # Remove leading and trailing whitespaces
    PARSED_OPTIONS=$(echo "$PARSED_OPTIONS" | xargs)
    printf "OPTIONS:    %-10s\n" "$PARSED_OPTIONS"
    printf "\n"
    printf "REPOSITORY: %-10s\n" "$BORG_REPO"
    printf "ARCHIVE:    %-10s\n" "$ARCHIVE"
    if [ -z "${PATHS[*]}" ]; then
        printf "PATHS:      \n"
    else
        printf "PATHS:\n"
        for i in "${!PATHS[@]}"; do
            if [[ "${PATHS[i]}" == *" "* ]]; then
                printf "%-10s %2d.) \"%s\"\n" "" "$((i+1))" "${PATHS[i]}"
            else
                printf "%-10s %2d.) %s\n" "" "$((i+1))" "${PATHS[i]}"
            fi
        done
    fi
    printf "\n"
    printf -- "------------------------------------------------------------------------------\n"
#    while true; do
#        read -rp "Do you want to continue? (y/n): " yn
#        case $yn in
#            [Yy]* ) break ;;
#            [Nn]* ) exit ;;
#            * ) echo "Please answer yes or no." ;;
#        esac
#    done
    printf "\n"
}

# Function to display help
usage() {
    cat <<EOF

    borg [common options] create [options] ARCHIVE [PATH...]

    This command creates a backup archive containing all files found while recursively traversing all paths specified.
    Paths are added to the archive as they are given, that means if relative paths are desired, the command has to be
    run from the correct directory.

    # positional arguments

    ARCHIVE                                 name of archive to create (must be also a valid directory name)
        --archive ARCHIVE                   name of archive

    PATH                                    paths to archive
        --path PATH                         path to archive that shall be included in the backup

    ARCHIVE [PATH...]
        -- ARCHIVE PATH(s)                  name of archive to create and paths to archive that shall be included in the backup

    # optional arguments
        -n, --dry-run                       do not create a backup archive
        -s, --stats                         print statistics for the created archive
        --list                              output verbose list of items (files, dirs, …)
        --filter STATUSCHARS                only display items with the given status characters (see description)
        --json                              output stats as JSON. Implies --stats.
        --no-cache-sync                     experimental: do not synchronize the cache. Implies not using the files cache.
        --stdin-name NAME                   use NAME in archive for stdin data (default: 'stdin')
        --stdin-user USER                   set user USER in archive for stdin data (default: 'root')
        --stdin-group GROUP                 set group GROUP in archive for stdin data (default: 'wheel')
        --stdin-mode M                      set mode to M in archive for stdin data (default: 0660)
        --content-from-command              interpret PATH as command and store its stdout. See also section Reading from stdin below.
        --paths-from-stdin                  read DELIM-separated list of paths to backup from stdin. All control is external: it will back up all files given - no more, no less.
        --paths-from-command                interpret PATH as command and treat its output as --paths-from-stdin
        --paths-delimiter DELIM             set path delimiter for --paths-from-stdin and --paths-from-command (default: \n)

    # Common options
    ## Include/Exclude options
        -e PATTERN, --exclude PATTERN       exclude paths matching PATTERN
        --exclude-from EXCLUDEFILE          read exclude patterns from EXCLUDEFILE, one per line
        --pattern PATTERN                   include/exclude paths matching PATTERN
        --patterns-from PATTERNFILE         read include/exclude patterns from PATTERNFILE, one per line
        --exclude-caches                    exclude directories that contain a CACHEDIR.TAG file (http://www.bford.info/cachedir/spec.html)
        --exclude-if-present NAME           exclude directories that are tagged by containing a filesystem object with the given NAME
        --keep-exclude-tags                 if tag objects are specified with --exclude-if-present, don't omit the tag objects themselves from the backup archive
        --exclude-nodump                    exclude files flagged NODUMP

    ## General common options
        --critical                          work on log level CRITICAL
        --error                             work on log level ERROR
        --warning                           work on log level WARNING (default)
        --info, -v, --verbose               work on log level INFO
        --debug                             enable debug output, work on log level DEBUG
        --debug-topic TOPIC                 enable TOPIC debugging (can be specified multiple times). The logger path is borg.debug.<TOPIC> if TOPIC is not fully qualified.
        -p, --progress                      show progress information
        --iec                               format using IEC units (1KiB = 1024B)
        --log-json                          Output one JSON object per log line instead of formatted text.
        --lock-wait SECONDS                 wait at most SECONDS for acquiring a repository/cache lock (default: 1).
        --bypass-lock                       Bypass locking mechanism
        --show-version                      show/log the borg version
        --show-rc                           show/log the return code (rc)
        --umask M                           set umask to M (local only, default: 0077)
        --remote-path PATH                  use PATH as borg executable on the remote (default: "borg")
        --upload-ratelimit RATE             set network upload rate limit in kiByte/s (default: 0=unlimited)
        --upload-buffer UPLOAD_BUFFER       set network upload buffer size in MiB. (default: 0=no buffer)
        --consider-part-files               treat part files like normal files (e.g. to list/extract them)
        --debug-profile FILE                Write execution profile in Borg format into FILE. For local use a Python-compatible file can be generated by suffixing FILE with “.pyprof”.
        --rsh RSH                           Use this command to connect to the 'borg serve' process (default: 'ssh')


    # Filesystem options
        -x, --one-file-system               stay in the same file system and do not store mount points of other file systems - this might behave different from your expectations, see the description below.
        --numeric-ids                       only store numeric user and group identifiers
        --noatime                           do not store atime into archive
        --atime                             do store atime into archive
        --noctime                           do not store ctime into archive
        --nobirthtime                       do not store birthtime (creation date) into archive
        --noflags                           do not read and store flags (e.g. NODUMP, IMMUTABLE) into archive
        --noacls                            do not read and store ACLs into archive
        --noxattrs                          do not read and store xattrs into archive
        --sparse                            detect sparse holes in input (supported only by fixed chunker)
        --files-cache MODE                  operate files cache in MODE. default: ctime,size,inode
        --read-special                      open and read block and char device files as well as FIFOs as if they were regular files. Also follows symlinks pointing to these kinds of files.

    #Archive options
        --comment COMMENT                   add a comment text to the archive
        --timestamp TIMESTAMP               manually specify the archive creation date/time (UTC, yyyy-mm-ddThh:mm:ss format). Alternatively, give a reference file/directory.

        -c, --checkpoint-interval SECONDS   write checkpoint every SECONDS seconds (Default: 1800)

        --chunker-params PARAMS             specify the chunker parameters (ALGO, CHUNK_MIN_EXP, CHUNK_MAX_EXP, HASH_MASK_BITS, HASH_WINDOW_SIZE). default: buzhash,19,23,21,4095

        -C, --compression COMPRESSION       select compression algorithm, see the output of the "borg help compression" command for details.

        -h, --help                          Print this help

EOF
}

# Default values
# positional arguments
ARCHIVE="$ARCHIVE_NAME"
PATHS=""
REPO_ARCHIVE_PATHS=()

# optional arguments
DRY_RUN=false
STATS=false
LIST=false
FILTER=""
JSON=false
NO_CAHCE_SYNC=false
STDIN_NAME=""
STDIN_USER=""
STDIN_GROUP=""
STDIN_MODE=""
CONTENT_FROM_COMMAND=false
PATHS_FROM_STDIN=false
PATHS_FROM_COMMAND=false
PATHS_DELIMITER=""

# Common options
## Include/Exclude options
EXCLUDE=""
EXCLUDE_FROM="$EXCLUDEFILE"
PATTERN=""
PATTERNS_FROM="$PATTERNFILE"
EXCLUDE_CACHES=false
EXCLUDE_IF_PRESENT=""
KEEP_EXCLUDE_TAGS=false
EXCLUDE_NODUMP=false

## General common options
CRITICAL=false
ERROR=false
WARNING=false
INFO=false
VERBOSE=false
DEBUG=false
DEBUG_TOPIC=""
PROGRESS=false
IEC=false
LOG_JSON=false
LOCK_WAIT=""
BYPASS_LOCK=false
SHOW_VERSION=false
SHOW_RC=false
UMASK=""
REMOTE_PATH=""
UPLOAD_RATELIMIT=""
UPLOAD_BUFFER=""
CONSIDER_PART_FILES=false
DEBUG_PROFILE=""
RSH=""

# Filesystem options
ONE_FILE_SYSTEM=false
NUMERIC_IDS=false
NOATIME=false
ATIME=false
NOCTIME=false
NOBIRTHTIME=false
NOBSDFLAGS=false
NOFLAGS=false
NOACLS=false
NOXATTRS=false
SPARSE=false
FILES_CACHE=""
READ_SPECIAL=false

# Archive options
COMMENT=""
TIMESTAMP=""
CHECKPOINT_INTERVAL=""
CHUNKER_PARAMS=""
COMPRESSION=""


# Parse the command line arguments
filename=$(basename "$0")
PARSED_OPTIONS=$(getopt -n "$filename" -o nse:vpxc:C:h --long archive:,path:,dry-run,stats,list,filter:,json,no-chache-sync,stdin-name:,stdin-user:,stdin-group:,stdin-mode:,content-from-command,paths-from-stdin,paths-from-command,paths-delimiter:,exclude:,exclude-from:,pattern:,patterns-from:,exclude-caches,exclude-if-present:,keep-exclude-tags,exclude-nodump,critical,error,warning,info,verbose,debug,debug-topic:,progress,iec,log-json,lock-wait:,bypass-lock,show-version,show-rc,umask:,remote-path:,upload-ratelimit:,upload-buffer:,consider-part-files,debug-profile:,rsh:,one-file-system,numeric-ids,noatime,atime,noctime,nobirthtime,nobsdflags,noflags,noacls,noxattrs,sparse,files-cache:,read-special,comment:,timestamp:,checkpoint-interval:,chunker-params:,compression:,help -- "$@")
retcode=$?
if [ $retcode != 0 ]; then
    usage
    exit 1
fi

# Extract the options and their arguments into variables
eval set -- "$PARSED_OPTIONS"

# Handle the options and arguments
while true; do
    case "$1" in
        # positional arguments
        --archive)                  ARCHIVE="$2"; shift 2 ;;
        --path)                     PATHS="$PATHS $2"; shift 2 ;;

        # optional arguments
        -n|--dry-run)               DRY_RUN=true; shift ;;
        -s|--stats)                 STATS=true; shift ;;
        --list)                     LIST=true; shift ;;
        --filter)                   FILTER="$2"; shift 2 ;;
        --json)                     JSON=true; shift ;;
        --no-cache-sync)            NO_CAHCE_SYNC=true; shift ;;
        --stdin-name)               STDIN_NAME="$2"; shift 2 ;;
        --stdin-user)               STDIN_USER="$2"; shift 2 ;;
        --stdin-group)              STDIN_GROUP="$2"; shift 2 ;;
        --stdin-mode)               STDIN_MODE="$2"; shift 2 ;;
        --content-from-command)     CONTENT_FROM_COMMAND=true; shift ;;
        --paths-from-stdin)         PATHS_FROM_STDIN=true; shift ;;
        --paths-from-command)       PATHS_FROM_COMMAND=true; shift ;;
        --paths-delimiter)          PATHS_DELIMITER="$2"; shift 2 ;;

        # Common options
        ## Include/Exclude options
        -e|--exclude)               EXCLUDE="$2"; shift 2 ;;
        --exclude-from)             EXCLUDE_FROM="$2"; shift 2 ;;
        --pattern)                  PATTERN="$2"; shift 2 ;;
        --patterns-from)            PATTERNS_FROM="$2"; shift 2 ;;
        --exclude-caches)           EXCLUDE_CACHES=true; shift ;;
        --exclude-if-present)       EXCLUDE_IF_PRESENT="$2"; shift 2 ;;
        --keep-exclude-tags)        KEEP_EXCLUDE_TAGS=true; shift ;;
        --exclude-nodump)           EXCLUDE_NODUMP=true; shift ;;

        ## General common options
        --critical)                 CRITICAL=true; shift ;;
        --error)                    ERROR=true; shift ;;
        --warning)                  WARNING=true; shift ;;
        --info)                     INFO=true; shift ;;
        -v|--verbose)               VERBOSE=true; shift ;;
        --debug)                    DEBUG=true; shift ;;
        --debug-topic)              DEBUG_TOPIC="$2"; shift 2 ;;
        -p|--progress)              PROGRESS=true; shift ;;
        --iec)                      IEC=true; shift ;;
        --log-json)                 LOG_JSON=true; shift ;;
        --lock-wait)                LOCK_WAIT="$2"; shift 2 ;;
        --bypass-lock)              BYPASS_LOCK=true; shift ;;
        --show-version)             SHOW_VERSION=true; shift ;;
        --show-rc)                  SHOW_RC=true; shift ;;
        --umask)                    UMASK="$2"; shift 2 ;;
        --remote-path)              REMOTE_PATH="$2"; shift 2 ;;
        --upload-ratelimit)         UPLOAD_RATELIMIT="$2"; shift 2 ;;
        --upload-buffer)            UPLOAD_BUFFER="$2"; shift 2 ;;
        --consider-part-files)      CONSIDER_PART_FILES=true; shift ;;
        --debug-profile)            DEBUG_PROFILE="$2"; shift 2 ;;
        --rsh)                      RSH="$2"; shift 2 ;;

        # Filesystem options
        -x|--one-file-system)       ONE_FILE_SYSTEM=true; shift ;;
        --numeric-ids)              NUMERIC_IDS=true; shift ;;
        --noatime)                  NOATIME=true; shift ;;
        --atime)                    ATIME=true; shift ;;
        --noctime)                  NOCTIME=true; shift ;;
        --nobirthtime)              NOBIRTHTIME=true; shift ;;
        --nobsdflags)               NOBSDFLAGS=true; shift ;;
        --noflags)                  NOFLAGS=true; shift ;;
        --noacls)                   NOACLS=true; shift ;;
        --noxattrs)                 NOXATTRS=true; shift ;;
        --sparse)                   SPARSE=true; shift ;;
        --files-cache)              FILES_CACHE="$2"; shift 2 ;;
        --read-special)             READ_SPECIAL=true; shift ;;

        # Archive options
        --comment)                  COMMENT="$2"; shift 2 ;;
        --timestamp)                TIMESTAMP="$2"; shift 2 ;;
        -c|--checkpoint-interval)   CHECKPOINT_INTERVAL="$2"; shift 2 ;;
        --chunker-params)           CHUNKER_PARAMS="$2"; shift 2 ;;
        -C|--compression)           COMPRESSION="$2"; shift 2 ;;

        # Help
        -h|--help)                  usage; exit 0 ;;

        # End of options
        --)                         shift; REPO_ARCHIVE_PATHS=("$@");
                                    break ;;

        # Default
        *)                          break ;;
    esac
done

# Check if the REPOSITORY, ARCHIVE and PATHS have been passed as argument and assign them to the respective variables
if [ ${#REPO_ARCHIVE_PATHS[@]} -ne 0 ]; then
    temp="${REPO_ARCHIVE_PATHS[0]}"
    if [[ "$temp" == *::* ]]; then
        REPOSITORY="${temp%%::*}"
        ARCHIVE="${temp##*::}"
    else
        :
        #ARCHIVE="$temp"
        PATHS=("${REPO_ARCHIVE_PATHS[@]}")
    fi

    # check if PATHS is empty, only overwrite if it is empty, otherwise keep the values and append the new values
    [ -z "${PATHS[*]}" ] && PATHS=("${REPO_ARCHIVE_PATHS[@]:1}") || PATHS+=("${REPO_ARCHIVE_PATHS[@]:1}")
fi

# Check if the REPOSITORY has been passed as argument and assign it to BORG_REPO to overwrite the configuration from the config file.
[ -n "$REPOSITORY" ] && BORG_REPO="$REPOSITORY" && export BORG_REPO

# Check if the required environment variables are set
if [[ -z "$PASSWD_FILE" && ! -f "$PASSWD_FILE" ]] || [ -z "$BORG_PASSCOMMAND" ] || [ -z "$BORG_REPO" ]; then
    cat <<EOF

-----------------------------------------------------------------------------------------------------------------------

Error: The required environment variables are not set.
Please set the PASSWD_FILE, BORG_PASSCOMMAND, and BORG_REPO environment variables in the config file.

-----------------------------------------------------------------------------------------------------------------------

EOF
    exit 1
fi

# Check if the required environment variables ARCHIVE are set
if [ -z "$ARCHIVE" ]; then
    cat <<EOF

-----------------------------------------------------------------------------------------------------------------------

Error: The required environment variables are not set.
Please set the ARCHIVE_NAME environment variable in the config file, or use the --archive option.

-----------------------------------------------------------------------------------------------------------------------

EOF
    exit 1
fi

OPTIONS=()
# Create the OPTIONS variable
# optional arguments
[ "$DRY_RUN" = true ]                   && OPTIONS+=(--dry-run)
[ "$STATS" = true ]                     && OPTIONS+=(--stats)
[ "$LIST" = true ]                      && OPTIONS+=(--list)
[ -n "$FILTER" ]                        && OPTIONS+=(--filter "$FILTER")
[ "$JSON" = true ]                      && OPTIONS+=(--json)
[ "$NO_CAHCE_SYNC" = true ]             && OPTIONS+=(--no-cache-sync)
[ -n "$STDIN_NAME" ]                    && OPTIONS+=(--stdin-name "$STDIN_NAME")
[ -n "$STDIN_USER" ]                    && OPTIONS+=(--stdin-user "$STDIN_USER")
[ -n "$STDIN_GROUP" ]                   && OPTIONS+=(--stdin-group "$STDIN_GROUP")
[ -n "$STDIN_MODE" ]                    && OPTIONS+=(--stdin mode "$STDIN_MODE")
[ "$CONTENT_FROM_COMMAND" = true ]      && OPTIONS+=(--content-from-command)
[ "$PATHS_FROM_STDIN" = true ]          && OPTIONS+=(--paths-from-stdin)
[ "$PATHS_FROM_COMMAND" = true ]        && OPTIONS+=(--paths-from-command)
[ -n "$PATHS_DELIMITER" ]               && OPTIONS+=(--paths-delimiter "$PATHS_DELIMITER")

# Common options
## Include/Exclude options
[ -n "$EXCLUDE" ]                       && OPTIONS+=(--exclude "$EXCLUDE")
[ -n "$EXCLUDE_FROM" ]                  && OPTIONS+=(--exclude-from "$EXCLUDE_FROM")
[ -n "$PATTERN" ]                       && OPTIONS+=(--pattern "$PATTERN")
[ -n "$PATTERNS_FROM" ]                 && OPTIONS+=(--patterns-from "$PATTERNS_FROM")
[ "$EXCLUDE_CACHES" = true ]            && OPTIONS+=(--exclude-caches)
[ -n "$EXCLUDE_IF_PRESENT" ]            && OPTIONS+=(--exclude-if-present "$EXCLUDE_IF_PRESENT")
[ "$KEEP_EXCLUDE_TAGS" = true ]         && OPTIONS+=(--keep-exclude-tags)
[ "$EXCLUDE_NODUMP" = true ]            && OPTIONS+=(--exclude-nodump)

## General common options
[ "$CRITICAL" = true ]                  && OPTIONS+=(--critical)
[ "$ERROR" = true ]                     && OPTIONS+=(--error)
[ "$WARNING" = true ]                   && OPTIONS+=(--warning)
[ "$INFO" = true ]                      && OPTIONS+=(--info)
[ "$VERBOSE" = true ]                   && OPTIONS+=(--verbose)
[ "$DEBUG" = true ]                     && OPTIONS+=(--debug)
[ -n "$DEBUG_TOPIC" ]                   && OPTIONS+=(--debug-topic "$DEBUG_TOPIC")
[ "$PROGRESS" = true ]                  && OPTIONS+=(--progress)
[ "$IEC" = true ]                       && OPTIONS+=(--iec)
[ "$LOG_JSON" = true ]                  && OPTIONS+=(--log-json)
[ -n "$LOCK_WAIT" ]                     && OPTIONS+=(--lock-wait "$LOCK_WAIT")
[ "$BYPASS_LOCK" = true ]               && OPTIONS+=(--bypass-lock)
[ "$SHOW_VERSION" = true ]              && OPTIONS+=(--show-version)
[ "$SHOW_RC" = true ]                   && OPTIONS+=(--show-rc)
[ -n "$UMASK" ]                         && OPTIONS+=(--umask "$UMASK")
[ -n "$REMOTE_PATH" ]                   && OPTIONS+=(--remote-path "$REMOTE_PATH")
[ -n "$UPLOAD_RATELIMIT" ]              && OPTIONS+=(--upload-ratelimit "$UPLOAD_RATELIMIT")
[ -n "$UPLOAD_BUFFER" ]                 && OPTIONS+=(--upload-buffer "$UPLOAD_BUFFER")
[ "$CONSIDER_PART_FILES" = true ]       && OPTIONS+=(--consider-part-files)
[ -n "$DEBUG_PROFILE" ]                 && OPTIONS+=(--debug-profile "$DEBUG_PROFILE")
[ -n "$RSH" ]                           && OPTIONS+=(--rsh "$RSH")

# Filesystem options
[ "$ONE_FILE_SYSTEM" = true ]           && OPTIONS+=(--one-file-system)
[ "$NUMERIC_IDS" = true ]               && OPTIONS+=(--numeric-ids)
[ "$NOATIME" = true ]                   && OPTIONS+=(--noatime)
[ "$ATIME" = true ]                     && OPTIONS+=(--atime)
[ "$NOCTIME" = true ]                   && OPTIONS+=(--noctime)
[ "$NOBIRTHTIME" = true ]               && OPTIONS+=(--nobirthtime)
[ "$NOBSDFLAGS" = true ]                && OPTIONS+=(--nobsdflags)
[ "$NOFLAGS" = true ]                   && OPTIONS+=(--noflags)
[ "$NOACLS" = true ]                    && OPTIONS+=(--noacls)
[ "$NOXATTRS" = true ]                  && OPTIONS+=(--noxattrs)
[ "$SPARSE" = true ]                    && OPTIONS+=(--sparse)
[ -n "$FILES_CACHE" ]                   && OPTIONS+=(--files-cache "$FILES_CACHE")
[ "$READ_SPECIAL" = true ]              && OPTIONS+=(--read-special)

# Archive options
[ -n "$COMMENT" ]                       && OPTIONS+=(--comment "$COMMENT")
[ -n "$TIMESTAMP" ]                     && OPTIONS+=(--timestamp "$TIMESTAMP")
[ -n "$CHECKPOINT_INTERVAL" ]           && OPTIONS+=(--checkpoint-interval "$CHECKPOINT_INTERVAL")
[ -n "$CHUNKER_PARAMS" ]                && OPTIONS+=(--chunker-params "$CHUNKER_PARAMS")
[ -n "$COMPRESSION" ]                   && OPTIONS+=(--compression "$COMPRESSION")


# Remove leading and trailing whitespaces
REPOSITORY=$(echo "$REPOSITORY" | awk '{$1=$1};1')
for i in "${!PATHS[@]}"; do
    PATHS[i]=$(echo "${PATHS[i]}" | awk '{$1=$1};1')
done

# Call the debug function only if the debug flag is set
[ "$S_DEBUG" = true ] && debug_info

# Execute borg create command
# Check if the archive and paths are empty
if [ -n "$ARCHIVE" ] && [ -z "${PATHS[*]}" ]; then
    # Check if the options are empty
    if [ -z "${OPTIONS[*]}" ]; then
        COMMAND="borg create $BORG_REPO::$ARCHIVE"
        borg create "$BORG_REPO"::"$ARCHIVE"
        retcode=$?
    # If options are not empty
    else
        COMMAND="borg create ${OPTIONS[*]} $BORG_REPO::$ARCHIVE"
        borg create "${OPTIONS[@]}" "$BORG_REPO"::"$ARCHIVE"
        retcode=$?
    fi
# Check if the archive is not empty and paths are not empty
elif [ -n "$ARCHIVE" ] && [ -n "${PATHS[*]}" ]; then
    # Check if the options are empty
    if [ -z "${OPTIONS[*]}" ]; then
        COMMAND="borg create $BORG_REPO::$ARCHIVE"
        for i in "${PATHS[@]}"; do
            if [[ "$i" == *" "* ]]; then
                COMMAND+=" "$(printf '%s\n' \""$i"\")
            else
                COMMAND+=" "$i
            fi
        done
        borg create "$BORG_REPO"::"$ARCHIVE" "${PATHS[@]}"
        retcode=$?
    # If options are not empty
    else
        COMMAND="borg create ${OPTIONS[*]} $BORG_REPO::$ARCHIVE"
        for i in "${PATHS[@]}"; do
            if [[ "$i" == *" "* ]]; then
                COMMAND+=" "$(printf '%s\n' \""$i"\")
            else
                COMMAND+=" "$i
            fi
        done
        borg create "${OPTIONS[@]}" "$BORG_REPO"::"$ARCHIVE" "${PATHS[@]}"
        retcode=$?
    fi
else
    usage
    exit 1
fi

# Check the return code of the borg command and print the appropriate message
if [ $retcode -eq 0 ]; then
    RESULT="Completed successfully."
else
    RESULT="Error creating the backup."
fi

# Print result message, call the result.sh script
# shellcheck disable=SC2046
$(dirname "$0")/../result.sh --script $(basename "$0") --command "$COMMAND" --result "$RESULT" --retcode "$retcode"
EXIT_STATUS=$?

exit $EXIT_STATUS
