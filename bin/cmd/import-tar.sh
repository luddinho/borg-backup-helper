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
    printf "TARFILE:    %-10s\n" "$TARFILE"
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

    borg [common options] import-tar [options] ARCHIVE TARFILE

    This command creates a backup archive from a tarball.
    When giving '-' as path, Borg will read a tar stream from standard input.
    By default (--tar-filter=auto) Borg will detect whether the file is compressed based
    on its file extension and pipe the file through an appropriate filter:
    .tar.gz or .tgz: gzip -d
    .tar.bz2 or .tbz: bzip2 -d
    .tar.xz or .txz: xz -d
    .tar.zstd or .tar.zst: zstd -d
    .tar.lz4: lz4 -d

    # positional arguments
        --archive ARCHIVE                   name of archive to create (must be also a valid directory name)
        -f, --file TARFILE                  input tar file. "-" to read from stdin instead.

    ARCHIVE FILE [PATH...]
        -- ARCHIVE TARFILE                  name of archive to create, input tar file. "-" to read from stdin instead

    # optional arguments
        --tar-filter                        filter program to pipe data through
        -s, --stats                         print statistics for the created archive
        --list                              output verbose list of items (files, dirs, …)
        --filter STATUSCHARS                only display items with the given status characters
        --json                              output stats as JSON (implies --stats)
        --ignore-zeros                      ignore zero-filled blocks in the input tarball

    # Common options
    ## Archive options
        --comment COMMENT                   add a comment text to the archive
        --timestamp TIMESTAMP               manually specify the archive creation date/time
                                            (UTC, yyyy-mm-ddThh:mm:ss format). alternatively,
                                            give a reference file/directory.
        -c, --checkpoint-interval SECONDS   write checkpoint every SECONDS seconds (Default: 1800)
        --chunker-params PARAMS             specify the chunker parameters (ALGO, CHUNK_MIN_EXP, CHUNK_MAX_EXP,
                                            HASH_MASK_BITS, HASH_WINDOW_SIZE). default: buzhash,19,23,21,4095
        -C, --compression COMPRESSION       select compression algorithm, see the output of the "borg help compression"
                                            command for details.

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
        --debug-profile FILE                Write execution profile in Borg format into FILE.
                                            For local use a Python-compatible file can be generated by suffixing FILE with "pyprof".
        --rsh RSH                           Use this command to connect to the ‘borg serve’ process (default: 'ssh')

        -h, --help                          Print this help

EOF
}


# Default values
# Positional arguments
ARCHIVE=""
TARFILE=""
ARCHIVE_TARFILE=()

# optional arguments
TAR_FILTER=""
STATS=false
LIST=false
FILTER=""
JSON=false
IGNORE_ZEROS=false

# Common options
## Archive options
COMMENT=""
TIMESTAMP=""
CHECKPOINT_INTERVAL=""
CHUNKER_PARAMS=""
COMPRESSION=""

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

# Parse the command line arguments
filename=$(basename "$0")
PARSED_OPTIONS=$(getopt -n "$filename"  -o f:sc:C:vph --long archive:,file:,tar-filter:,stats,list,filter:,json,ignore-zeros,comment:,timestamp:,checkpoint-interval:,chunker-params:,compression:,critical,error,warning,info,verbose,debug,debug-topic:,progress,iec,log-json,lock-wait:,bypass-lock,show-version,show-rc,umask:,remote-path:,upload-ratelimit:,upload-buffer:,consider-part-files,debug-profile:,rsh:,help -- "$@")
retcode=$?
if [ $retcode -ne 0 ]; then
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
        -f|--file)                  TARFILE="$2"; shift 2 ;;

        # optional arguments
        --tar-filter)               TAR_FILTER="$2"; shift 2 ;;
        -s|--stats)                 STATS=true; shift ;;
        --list)                     LIST=true; shift ;;
        --filter)                   FILTER="$2"; shift 2 ;;
        --json)                     JSON=true; shift ;;
        --ignore-zeros)             IGNORE_ZEROS=true; shift ;;

        # Common options
        ## Archive options
        --comment)                  COMMENT="$2"; shift 2 ;;
        --timestamp)                TIMESTAMP="$2"; shift 2 ;;
        -c|--checkpoint-interval)   CHECKPOINT_INTERVAL="$2"; shift 2 ;;
        --chunker-params)           CHUNKER_PARAMS="$2"; shift 2 ;;
        -C|--compression)           COMPRESSION="$2"; shift 2 ;;

        ## General common options
        --critical)                 CRITICAL=true; shift ;;
        --error)                    ERROR=true; shift ;;
        --warning)                  WARNING=true; shift ;;
        --info|-v|--verbose)        VERBOSE=true; shift ;;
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

        # Help
        -h|--help)                  usage; exit 0 ;;

        # End of options
        --)                         shift; ARCHIVE_TARFILE=("$@");
                                    break ;;

        # Default
        *)                          usage; exit 1 ;;
    esac
done

# Check if the REPOSITORY, ARCHIVE and TARFILE have been passed as argument and assign them to the respective variables
if [ ${#ARCHIVE_TARFILE[@]} -ne 0 ]; then
    temp="${ARCHIVE_TARFILE[0]}"
    if [[ "$temp" == *::* ]]; then
        REPOSITORY="${temp%%::*}"
        ARCHIVE="${temp##*::}"
    else
        :
        #ARCHIVE="$temp"
    fi
    TARFILE="${ARCHIVE_TARFILE[1]}"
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

OPTIONS=()
# Create the OPTIONS variable
# optional arguments
[ -n "$TAR_FILTER" ]                    && OPTIONS+=(--tar-filter "$TAR_FILTER")
[ "$STATS" = true ]                     && OPTIONS+=(--stats)
[ "$LIST" = true ]                      && OPTIONS+=(--list)
[ -n "$FILTER" ]                        && OPTIONS+=(--filter "$FILTER")
[ "$JSON" = true ]                      && OPTIONS+=(--json)
[ "$IGNORE_ZEROS" = true ]              && OPTIONS+=(--ignore-zeros)

# Common options
## Archive options
[ -n "$COMMENT" ]                       && OPTIONS+=(--comment "$COMMENT")
[ -n "$TIMESTAMP" ]                     && OPTIONS+=(--timestamp "$TIMESTAMP")
[ -n "$CHECKPOINT_INTERVAL" ]           && OPTIONS+=(--checkpoint-interval "$CHECKPOINT_INTERVAL")
[ -n "$CHUNKER_PARAMS" ]                && OPTIONS+=(--chunker-params "$CHUNKER_PARAMS")
[ -n "$COMPRESSION" ]                   && OPTIONS+=(--compression "$COMPRESSION")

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

# Remove leading and trailing whitespaces
REPOSITORY=$(echo "$REPOSITORY" | awk '{$1=$1};1')

# Call the debug function only if the debug flag is set
[ "$S_DEBUG" = true ] && debug_info

# Execute borg import-tar command
# check if archive and tarfile are set
if [ -z "$ARCHIVE" ] || [ -z "$TARFILE" ]; then
    cat <<EOF

-----------------------------------------------------------------------------------------------------------------------

Error: The required ARCHIVE and FILE variables are not set.
Please consider the parameters --archive and --file

-----------------------------------------------------------------------------------------------------------------------

EOF
    exit 1
fi

# check if options are set
if [ -z "${OPTIONS[*]}" ]; then
    COMMAND="borg import-tar $BORG_REPO::$ARCHIVE $TARFILE"
    borg import-tar "$BORG_REPO"::"$ARCHIVE" "$TARFILE"
    retcode=$?
else
    COMMAND="borg import-tar ${OPTIONS[*]} $BORG_REPO::$ARCHIVE $TARFILE"
    borg import-tar "${OPTIONS[@]}" "$BORG_REPO"::"$ARCHIVE" "$TARFILE"
    retcode=$?
fi

# Check the return code of the borg command and print the appropriate message
if [ $retcode -eq 0 ]; then
    RESULT="Completed successfully."
else
    RESULT="Error importing the tarball."
fi

# Print result message, call the result.sh script
# shellcheck disable=SC2046
$(dirname "$0")/../result.sh --script $(basename "$0") --command "$COMMAND" --result "$RESULT" --retcode "$retcode"
EXIT_STATUS=$?

exit $EXIT_STATUS
