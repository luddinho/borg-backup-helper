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
    printf "MOUNTPOINT: %-10s\n" "$MOUNTPOINT"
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

    borg [common options] mount [options] REPOSITORY_OR_ARCHIVE MOUNTPOINT [PATH...]

    This command mounts an archive as a FUSE filesystem.
    This can be useful for browsing an archive or restoring individual files.
    Unless the --foreground option is given the command will run in the background until the filesystem is umounted.

    # positional arguments

    REPOSITORY_OR_ARCHIVE                   repository or archive to mount
        --archive ARCHIVE                   archive to mount

    MOUNTPOINT
        --mountpoint MOUNTPOINT             where to mount filesystem

    PATH                                    paths to extract; patterns are supported
        --path PATH                         path to extract

    REPOSITORY_OR_ARCHIVE MOUNTPOINT PATH...
        REPO::ARCHIVE [::ARCHIVE] MOUNTPOINT [PATH(s)]
                                            archive to mount, where to mount filesystem, paths to extract; patterns are supported

    # optional arguments
        --consider-checkpoints              Show checkpoint archives in the repository contents list (default: hidden).
        -f, --foreground                    stay in foreground, do not daemonize
        -o                                  Extra mount options
        --numeric-ids                       use numeric user and group identifiers from archive(s)

    # Common options
    ## Archive filters — Archive filters can be applied to repository targets.
        -P PREFIX, --prefix PREFIX          only consider archive names starting with this prefix. (deprecated)
        -a GLOB, --glob-archives GLOB       only consider archive names matching the glob. sh: rules apply (without actually
                                            using the sh: prefix), see "borg help patterns".

        --sort-by KEYS                      Comma-separated list of sorting keys; valid keys are: timestamp, archive, name,
                                            id; default is: timestamp

        --first N                           consider first N archives after other filters were applied
        --last N                            consider last N archives after other filters were applied

    ## Include/Exclude options
        -e PATTERN, --exclude PATTERN       exclude paths matching PATTERN
        --exclude-from EXCLUDEFILE          read exclude patterns from EXCLUDEFILE, one per line
        --pattern PATTERN                   include/exclude paths matching PATTERN
        --patterns-from PATTERNFILE         read include/exclude patterns from PATTERNFILE, one per line
        --strip-components NUMBER           Remove the specified number of leading path elements. Paths with fewer elements will be silently skipped.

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
        --rsh RSH                           Use this command to connect to the ‘borg serve’ process (default: 'ssh')

        -h, --help                          Print this help

EOF
}

# Default values
# positional arguments
ARCHIVE=""
MOUNTPOINT=""
PATHS=()
REPO_ARCHIVE_MOUNTPOINT_PATHS=()

# optional arguments
CONSIDER_CHECKPOINTS=false
FOREGROUND=false
EXTRA_MOUNT_OPTIONS=""
NUMERIC_IDS=false

# Common options
## Archive filters
PREFIX=""
GLOB_ARCHIVES=""
SORT_BY=""
FIRST=""
LAST=""

## Include/Exclude options
EXCLUDE=""
EXCLUDE_FROM=""
PATTERN=""
PATTERNS_FROM=""
STRIP_COMPONENTS=""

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
PARSED_OPTIONS=$(getopt -n "$filename" -o fo:P:a:e:vph --long archive:,mountpoint:,path:,consider-checkpoints,foreground,numeric-ids,prefix:,glob-archives:,sort-by:first:,last:,exclude:,exclude-from:,pattern:,patterns-from:,strip-components:,critical,error,warning,info,verbose,debug,debug-topic:,progress,iec,log-json,lock-wait:,bypass-lock,show-version,show-rc,umask:,remote-path:,upload-ratelimit:,upload-buffer:,consider-part-files,debug-profile:,rsh:,help -- "$@")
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
        --mountpoint)               MOUNTPOINT="$2"; shift 2 ;;
        --path)                     PATHS+=("$2"); shift 2 ;;

        # optional arguments
        --consider-checkpoints)     CONSIDER_CHECKPOINTS=ture; shift ;;
        -f|--foreground)            FOREGROUND=true; shift ;;
        -o)                         EXTRA_MOUNT_OPTIONS="$2"; shift 2 ;;
        --numeric-ids)              NUMERIC_IDS=true; shift ;;

        # Common options
        ## Archive filters
        -P|--prefix)                PREFIX="$2"; shift 2 ;;
        -a|--glob-archives)         GLOB_ARCHIVES="$2"; shift 2 ;;
        --sort-by)                  SORT_BY="$2"; shift 2 ;;
        --first)                    FIRST="$2"; shift 2 ;;
        --last)                     LAST="$2"; shift 2 ;;

        ## Include/Exclude options
        -e|--exclude)               EXCLUDE="$2"; shift 2 ;;
        --exclude-from)             EXCLUDE_FROM="$2"; shift 2 ;;
        --pattern)                  PATTERN="$2"; shift 2 ;;
        --patterns-from)            PATTERNS_FROM="$2"; shift 2 ;;
        --strip-components)         STRIP_COMPONENTS="$2"; shift 2 ;;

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

        # Help
        -h|--help)                  usage; exit 0 ;;

        # End of options
        --)                         shift; REPO_ARCHIVE_MOUNTPOINT_PATHS=("$@");
                                    break ;;

        # Default
        *)                          break ;;
    esac
done

# Check if the REPOSITORY or ARCHIVE with MOUNTPATH and PATHS have been passed as argument and assign them to the respective variables
if [ ${#REPO_ARCHIVE_MOUNTPOINT_PATHS[@]} -ne 0 ]; then
    temp="${REPO_ARCHIVE_MOUNTPOINT_PATHS[0]}"
    if [[ "$temp" == *::* ]]; then
        REPOSITORY="${temp%%::*}"
        ARCHIVE="${temp##*::}"
        # check if MOUNTPOINT is empty, only overwrite if it is empty, otherwise keep the value
        [ -z "$MOUNTPOINT" ] && MOUNTPOINT="${REPO_ARCHIVE_MOUNTPOINT_PATHS[1]}"
        # check if PATHS is empty, only overwrite if it is empty, otherwise keep the values and append the new values
        [ -z "${PATHS[*]}" ] && PATHS=("${REPO_ARCHIVE_MOUNTPOINT_PATHS[@]:2}") || PATHS+=("${REPO_ARCHIVE_MOUNTPOINT_PATHS[@]:2}")
    else
        # check if MOUNTPOINT is empty, only overwrite if it is empty, otherwise keep the value
        [ -z "$MOUNTPOINT" ] && MOUNTPOINT="${REPO_ARCHIVE_MOUNTPOINT_PATHS[0]}"
            # check if PATHS is empty, only overwrite if it is empty, otherwise keep the values and append the new values
        [ -z "${PATHS[*]}" ] && PATHS=("${REPO_ARCHIVE_MOUNTPOINT_PATHS[@]:1}") || PATHS+=("${REPO_ARCHIVE_MOUNTPOINT_PATHS[@]:1}")
    fi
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
[ "$CONSIDER_CHECKPOINTS" = true ]      && OPTIONS+=(--consider-checkpoints)
[ "$FOREGROUND" = true ]                && OPTIONS+=(--foreground)
[ -n "$EXTRA_MOUNT_OPTIONS" ]           && OPTIONS+=(-o "$EXTRA_MOUNT_OPTIONS")
[ "$NUMERIC_IDS" = true ]               && OPTIONS+=(--numeric-ids)

# Common options
## Archive filters
[ -n "$PREFIX" ]                        && OPTIONS+=(--prefix "$PREFIX")
[ -n "$GLOB_ARCHIVES" ]                 && OPTIONS+=(--glob-archives "$GLOB_ARCHIVES")
[ -n "$SORT_BY" ]                       && OPTIONS+=(--sort-by "$SORT_BY")
[ -n "$FIRST" ]                         && OPTIONS+=(--first "$FIRST")
[ -n "$LAST" ]                          && OPTIONS+=(--last "$LAST")

## Include/Exclude options
[ -n "$EXCLUDE" ]                       && OPTIONS+=(--exclude "$EXCLUDE")
[ -n "$EXCLUDE_FROM" ]                  && OPTIONS+=(--exclude-from "$EXCLUDE_FROM")
[ -n "$PATTERN" ]                       && OPTIONS+=(--pattern "$PATTERN")
[ -n "$PATTERNS_FROM" ]                 && OPTIONS+=(--patterns-from "$PATTERNS_FROM")
[ -n "$STRIP_COMPONENTS" ]              && OPTIONS+=(--strip-components "$STRIP_COMPONENTS")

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
MOUNTPOINT=$(echo "$MOUNTPOINT" | awk '{$1=$1};1')
for i in "${!PATHS[@]}"; do
    PATHS[i]=$(echo "${PATHS[i]}" | awk '{$1=$1};1')
done

# Call the debug function only if the debug flag is set
[ "$S_DEBUG" = true ] && debug_info

# Execute borg mount command
# Check if the mountpoint variable is empty or directory does not exist
if [ -z "$MOUNTPOINT" ] && [ ! -d "$MOUNTPOINT" ]; then
    cat <<EOF

-----------------------------------------------------------------------------------------------------------------------

Error: The required MOUNTPOINT variables are not set.
Please consider the parameter MOUNTPOINT and make sure the directory exists.

-----------------------------------------------------------------------------------------------------------------------

EOF
    exit 1
elif [ -z "$ARCHIVE" ] && [ -z "${PATHS[*]}" ]; then
        if [ -z "${OPTIONS[*]}" ]; then
            COMMAND="borg mount $BORG_REPO $MOUNTPOINT"
            borg mount "$BORG_REPO" "$MOUNTPOINT"
            retcode=$?
        else
            COMMAND="borg mount ${OPTIONS[*]} $BORG_REPO $MOUNTPOINT"
            borg mount "${OPTIONS[@]}" "$BORG_REPO" "$MOUNTPOINT"
            retcode=$?
        fi
    elif [ -n "$ARCHIVE" ] && [ -z "${PATHS[*]}" ]; then
        if [ -z "${OPTIONS[*]}" ]; then
            COMMAND="borg mount $BORG_REPO::$ARCHIVE $MOUNTPOINT"
            borg mount "$BORG_REPO"::"$ARCHIVE" "$MOUNTPOINT"
            retcode=$?
        else
            COMMAND="borg mount ${OPTIONS[*]} $BORG_REPO::$ARCHIVE $MOUNTPOINT"
            borg mount "${OPTIONS[@]}" "$BORG_REPO"::"$ARCHIVE" "$MOUNTPOINT"
            retcode=$?
        fi
    elif [ -z "$ARCHIVE" ] && [ -n "${PATHS[*]}" ]; then
        if [ -z "${OPTIONS[*]}" ]; then
            COMMAND="borg mount $BORG_REPO $MOUNTPOINT"
            for i in "${PATHS[@]}"; do
                if [[ "$i" == *" "* ]]; then
                    COMMAND+=" "$(printf '%s\n' \""$i"\")
                else
                    COMMAND+=" "$i
                fi
            done
            borg mount "$BORG_REPO" "$MOUNTPOINT" "${PATHS[@]}"
            retcode=$?
        else
            COMMAND="borg mount ${OPTIONS[*]} $BORG_REPO $MOUNTPOINT"
            for i in "${PATHS[@]}"; do
                if [[ "$i" == *" "* ]]; then
                    COMMAND+=" "$(printf '%s\n' \""$i"\")
                else
                    COMMAND+=" "$i
                fi
            done
            borg mount "${OPTIONS[@]}" "$BORG_REPO" "$MOUNTPOINT" "${PATHS[@]}"
            retcode=$?
        fi
    elif [ -n "$ARCHIVE" ] && [ -n "${PATHS[*]}" ]; then
        if [ -z "${OPTIONS[*]}" ]; then
            COMMAND="borg mount $BORG_REPO::$ARCHIVE $MOUNTPOINT"
            for i in "${PATHS[@]}"; do
                if [[ "$i" == *" "* ]]; then
                    COMMAND+=" "$(printf '%s\n' \""$i"\")
                else
                    COMMAND+=" "$i
                fi
            done
            borg mount "$BORG_REPO"::"$ARCHIVE" "$MOUNTPOINT" "${PATHS[@]}"
            retcode=$?
        else
            COMMAND="borg mount ${OPTIONS[*]} $BORG_REPO::$ARCHIVE $MOUNTPOINT"
            for i in "${PATHS[@]}"; do
                if [[ "$i" == *" "* ]]; then
                    COMMAND+=" "$(printf '%s\n' \""$i"\")
                else
                    COMMAND+=" "$i
                fi
            done
            borg mount "${OPTIONS[@]}" "$BORG_REPO"::"$ARCHIVE" "$MOUNTPOINT" "${PATHS[@]}"
            retcode=$?
        fi
fi

# Check the return code of the borg command and print the appropriate message
if [ $retcode -eq 0 ]; then
    RESULT="Completed successfully."
else
    RESULT="Error mounting the Repository or Archive."
fi

# Print result message, call the result.sh script
# shellcheck disable=SC2046
$(dirname "$0")/../result.sh --script $(basename "$0") --command "$COMMAND" --result "$RESULT" --retcode "$retcode"
EXIT_STATUS=$?

exit $EXIT_STATUS
