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

    borg [common options] check [options] [REPOSITORY_OR_ARCHIVE]

    The check command verifies the consistency of a repository and its archives. It consists of two major steps:
    Checking the consistency of the repository itself. This includes checking the segment magic headers, and both the metadata
    and data of all objects in the segments.
    The read data is checked by size and CRC. Bit rot and other types of accidental damage can be detected this way.
    Running the repository check can be split into multiple partial checks using --max-duration. When checking a remote repository,
    please note that the checks run on the server and do not cause significant network traffic.

    Checking consistency and correctness of the archive metadata and optionally archive data (requires --verify-data).
    This includes ensuring that the repository manifest exists, the archive metadata chunk is present, and that all chunks referencing
    files (items) in the archive exist. This requires reading archive and file metadata, but not data. To cryptographically verify
    the file (content) data integrity pass --verify-data, but keep in mind that this requires reading all data and is hence very time consuming.
    When checking archives of a remote repository, archive checks run on the client machine because they require decrypting data
    and therefore the encryption key.

    Both steps can also be run independently. Pass --repository-only to run the repository checks only,
    or pass --archives-only to run the archive checks only.


    # positional arguments

    REPOSITORY_OR_ARCHIVE                   repository or archive to check consistency of
        --repo REPOSITORY                   repository to check consistency of
        --archive ARCHIVE                   archive to check consistency of

    REPOSITORY_OR_ARCHIVE
        REPO::ARCHIVE [::ARCHIVE]           can be a repository or an archive.

    # optional arguments
        --repository-only                   only perform repository checks
        --archives-only                     only perform archives checks
        --verify-data                       perform cryptographic archive data integrity verification (conflicts with --repository-only)
        --repair                            attempt to repair any inconsistencies found
        --save-space                        work slower, but using less space
        --max-duration SECONDS              do only a partial repo check for max. SECONDS seconds (Default: unlimited)

    # Common options
    ## Archive filters — Archive filters can be applied to repository targets.
        -P, --prefix PREFIX                 only consider archive names starting with this prefix. (deprecated)
        -a, --glob-archives GLOB            only consider archive names matching the glob.
                                            sh: rules apply (without actually using the sh: prefix), see "borg help patterns".
        --sort-by KEYS                      Comma-separated list of sorting keys; valid keys are: timestamp, archive,
                                            name, id; default is: timestamp
        --first N                           consider first N archives after other filters were applied
        --last N                            consider last N archives after other filters were applied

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

        -h, --help                          Print this help
EOF
}

# Default values
# positional arguments
REPOSITORY=""
ARCHIVE=""
REPO_ARCHIVE=()

# optional arguments
REPOSITORY_ONLY=false
ARCHIVES_ONLY=false
VERIFY_DATA=false
REPAIR=false
SAVE_SPACE=false
MAX_DURATION=""

# Common options
## Archive filters
PREFIX=""
GLOB=""
SORT_BY=""
FIRST=""
LAST=""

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
PARSED_OPTIONS=$(getopt -n "$filename" -o P:a:vph --long repo:,archive:,repository-only,archives-only,verify-data,repair,save-space,max-duration:,prefix:,glob-archives:,sort-by:,first:,last:,critical,error,warning,info,verbose,debug,debug-topic:,progress,iec,log-json,lock-wait:,bypass-lock,show-version,show-rc,umask:,remote-path:,upload-ratelimit:,upload-buffer:,consider-part-files,debug-profile:,rsh:,help -- "$@")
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
        --repo)                     REPOSITORY="$2"; shift 2 ;;
        --archive)                  ARCHIVE="$2"; shift 2 ;;

        # optional arguments
        --repository-only)          REPOSITORY_ONLY=true; shift ;;
        --archives-only)            ARCHIVES_ONLY=true; shift ;;
        --verify-data)              VERIFY_DATA=true; shift ;;
        --repair)                   REPAIR=true; shift ;;
        --save-space)               SAVE_SPACE=true; shift ;;
        --max-duration)             MAX_DURATION="$2"; shift 2 ;;

        # Common options
        ## Archive filters
        -P|--prefix)                PREFIX="$2"; shift 2 ;;
        -a|--glob-archives)         GLOB="$2"; shift 2 ;;
        --sort-by)                  SORT_BY="$2"; shift 2 ;;
        --first)                    FIRST="$2"; shift 2 ;;
        --last)                     LAST="$2"; shift 2 ;;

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
        --)                         shift; REPO_ARCHIVE=("$@");
                                    break ;;

        # Default
        *)                          break ;;
    esac
done

# Check if the REPO_ARCHIVE have been passed as argument and assign them to the respective variables
if [ ${#REPO_ARCHIVE[@]} -ne 0 ]; then
    temp="${REPO_ARCHIVE[0]}"
    if [[ "$temp" == *::* ]]; then
        REPOSITORY="${temp%%::*}"
        ARCHIVE="${temp##*::}"
    else
        :
        #ARCHIVE="$temp"
    fi
fi

# Check if the REPOSITORY has been passed as argument and assign it to BORG_REPO to overwrite the configuration from the config file.
if [ -n "$REPOSITORY" ]; then
    BORG_REPO="$REPOSITORY"
    export BORG_REPO

# Check if ARCHIVE contains two colons
elif [[ "$ARCHIVE" == *::* ]]; then
    # Extract the repository from the ARCHIVE
    BORG_REPO="${ARCHIVE%%::*}"
    export BORG_REPO
    # Extract the archive from the ARCHIVE
    ARCHIVE="${ARCHIVE#*::}"
# Check if the REPOSITORY is set
elif [ -z "$BORG_REPO" ]; then
    cat <<EOF

-----------------------------------------------------------------------------------------------------------------------

Error: The repository is not set.
Please set the REPOSITORY positional argument or include the repository in the ARCHIVE positional argument.

-----------------------------------------------------------------------------------------------------------------------

EOF
        exit 1
fi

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
## optional arguments
[ "$REPOSITORY_ONLY" = true ]           && OPTIONS+=(--repository-only)
[ "$ARCHIVES_ONLY" = true ]             && OPTIONS+=(--archives-only)
[ "$VERIFY_DATA" = true ]               && OPTIONS+=(--verify-data)
[ "$REPAIR" = true ]                    && OPTIONS+=(--repair)
[ "$SAVE_SPACE" = true ]                && OPTIONS+=(--save-space)
[ -n "$MAX_DURATION" ]                  && OPTIONS+=(--max-duration "$MAX_DURATION")

## Common options
## Archive filters
[ -n "$PREFIX" ]                        && OPTIONS+=(--prefix "$PREFIX")
[ -n "$GLOB" ]                          && OPTIONS+=(--glob-archives "$GLOB")
[ -n "$SORT_BY" ]                       && OPTIONS+=(--sort-by "$SORT_BY")
[ -n "$FIRST" ]                         && OPTIONS+=(--first "$FIRST")
[ -n "$LAST" ]                          && OPTIONS+=(--last "$LAST")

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

# Execute borg check command
# check if options and archive are set
if [ -z "${OPTIONS[*]}" ] && [ -z "$ARCHIVE" ]; then
    COMMAND="borg check $BORG_REPO"
    borg check "$BORG_REPO"
    retcode=$?
elif [ -z "${OPTIONS[*]}" ] && [ -n "$ARCHIVE" ]; then
    COMMAND="borg check $BORG_REPO::$ARCHIVE"
    borg check "$BORG_REPO::$ARCHIVE"
    retcode=$?
elif [ -n "${OPTIONS[*]}" ] && [ -z "$ARCHIVE" ]; then
    COMMAND="borg check ${OPTIONS[*]} $BORG_REPO"
    borg check "${OPTIONS[@]}" "$BORG_REPO"
    retcode=$?
else
    COMMAND="borg check ${OPTIONS[*]} $BORG_REPO::$ARCHIVE"
    borg check "${OPTIONS[@]}" "$BORG_REPO::$ARCHIVE"
    retcode=$?
fi

# Check the return code of the borg command and print the appropriate message
if [ $retcode -eq 0 ]; then
    RESULT="Completed successfully."
else
    RESULT="Error checking the reopository or archive."
fi

# Print result message, call the result.sh script
# shellcheck disable=SC2046
$(dirname "$0")/../result.sh --script $(basename "$0") --command "$COMMAND" --result "$RESULT" --retcode "$retcode"
EXIT_STATUS=$?

exit $EXIT_STATUS
