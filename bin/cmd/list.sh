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

    borg [common options] list [options] [REPOSITORY_OR_ARCHIVE] [PATH...]

    This command lists the contents of a repository or an archive.
    For more help on include/exclude patterns, see the borg help patterns command output.

    # positional arguments

    REPOSITORY_OR_ARCHIVE
        --repo REPOSITORY                   repository to list contents of
        --archive ARCHIVE                   archive to list contents of

    PATH                                    paths to list; patterns are supported
        --path PATH                         path to list

    [REPOSITORY_OR_ARCHIVE] [PATH...]
        REPO::ARCHIVE [::ARCHIVE] [PATH(s)] repository or archive to list contents of, followed by paths to list

    # optional arguments
        --consider-checkpoints              Show checkpoint archives in the repository contents list (default: hidden).
        --short                             only print file/directory names, nothing else

        --format FORMAT                     specify format for file or archive listing (default for files:
                                            "{mode} {user:6} {group:6} {size:8} {mtime} {path}{extra}{NL}";
                                            for archives: "{archive:<36} {time} [{id}]{NL}")

        --json                              Only valid for listing repository contents. Format output as JSON.
                                            The form of --format is ignored, but keys used in it are added to the JSON output.
                                            Some keys are always present. Note: JSON can only represent text.
                                            A "barchive" key is therefore not available.

        --json-lines                        Only valid for listing archive contents. Format output as JSON Lines.
                                            The form of --format is ignored, but keys used in it are added to the JSON output.
                                            Some keys are always present. Note: JSON can only represent text.
                                            A “bpath” key is therefore not available.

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
PATHS=()
REPO_ARCHIVE_PATHS=()

# optional arguments
CONSIDER_CHECKPOINTS=false
SHORT=false
FORMAT=""
JSON=false
JSON_LINES=false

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
PARSED_OPTIONS=$(getopt -n "$filename" -o a:P:e:vph --long repo:,archive:,path:,consider-checkpoints,short,format:,json,json-lines,glob-archives:,sort-by:,first:,last:,exclude:,exclude-from:,pattern:,patterns-from:,critical,error,warning,info,verbose,debug,debug-topic:,progress,iec,log-json,lock-wait:,bypass-lock,show-version,show-rc,umask:,remote-path:,upload-ratelimit:,upload-buffer:,consider-part-files,debug-profile:,rsh:,help -- "$@")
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
        --path)                     PATHS+=("$2"); shift 2 ;;

        # optional arguments
        --consider-checkpoints)     CONSIDER_CHECKPOINTS=true; shift ;;
        --short)                    SHORT=true; shift ;;
        --format)                   FORMAT="$2"; shift 2 ;;
        --json)                     JSON=true; shift ;;
        --json-lines)               JSON_LINES=true; shift ;;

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
        --)                         shift; REPO_ARCHIVE_PATHS=("$@");
                                    break ;;

        # Default
        *)                          usage; exit 1 ;;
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

OPTIONS=()
# Create the OPTIONS variable
# optional arguments
[ "$CONSIDER_CHECKPOINTS" = true ]      && OPTIONS+=(--consider-checkpoints)
[ "$SHORT" = true ]                     && OPTIONS+=(--short)
[ -n "$FORMAT" ]                        && OPTIONS+=(--format "$FORMAT")
[ "$JSON" = true ]                      && OPTIONS+=(--json)
[ "$JSON_LINES" = true ]                && OPTIONS+=(--json-lines)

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
for i in "${!PATHS[@]}"; do
    PATHS[i]=$(echo "${PATHS[i]}" | awk '{$1=$1};1')
done

# Call the debug function only if the debug flag is set
[ "$S_DEBUG" = true ] && debug_info

# Execute borg list command
# check if the archive and paths are empty
if [ -z "$ARCHIVE" ] && [ -z "${PATHS[*]}" ]; then
    # check if the options are empty
    if [ -z "${OPTIONS[*]}" ]; then
        COMMAND="borg list $BORG_REPO"
        borg list "$BORG_REPO"
        retcode=$?
    # if options are not empty
    else
        COMMAND="borg list ${OPTIONS[*]} $BORG_REPO"
        borg list "${OPTIONS[@]}" "$BORG_REPO"
        retcode=$?
    fi
# check if the archive is not empty and paths are empty
elif [ -n "$ARCHIVE" ] && [ -z "${PATHS[*]}" ]; then
    # check if the options are empty
    if [ -z "${OPTIONS[*]}" ]; then
        COMMAND="borg list $BORG_REPO::$ARCHIVE"
        borg list "$BORG_REPO"::"$ARCHIVE"
        retcode=$?
    # if options are not empty
    else
        COMMAND="borg list ${OPTIONS[*]} $BORG_REPO::$ARCHIVE"
        borg list "${OPTIONS[@]}" "$BORG_REPO"::"$ARCHIVE"
        retcode=$?
    fi
# check if the archive and paths are not empty
elif [ -n "$ARCHIVE" ] && [ -n "${PATHS[*]}" ]; then
    # check if the options are empty
    if [ -z "${OPTIONS[*]}" ]; then
        COMMAND="borg list $BORG_REPO::$ARCHIVE"
        for i in "${PATHS[@]}"; do
            if [[ "$i" == *" "* ]]; then
                COMMAND+=" "$(printf '%s\n' \""$i"\")
            else
                COMMAND+=" "$i
            fi
        done
        borg list "$BORG_REPO"::"$ARCHIVE" "${PATHS[@]}"
        retcode=$?
    # if options are not empty
    else
        COMMAND="borg list ${OPTIONS[*]} $BORG_REPO::$ARCHIVE"
        for i in "${PATHS[@]}"; do
            if [[ "$i" == *" "* ]]; then
                COMMAND+=" "$(printf '%s\n' \""$i"\")
            else
                COMMAND+=" "$i
            fi
        done
        # shellcheck disable=SC2048
        borg list "${OPTIONS[@]}" "$BORG_REPO"::"$ARCHIVE" "${PATHS[@]}"
        retcode=$?
    fi
fi

# Check the return code of the borg command and print the appropriate message
if [ $retcode -eq 0 ]; then
    RESULT="Completed successfully."
else
    RESULT="Error listing the content of the repository or archive."
fi

# Print result message, call the result.sh script
# shellcheck disable=SC2046
$(dirname "$0")/../result.sh --script $(basename "$0") --command "$COMMAND" --result "$RESULT" --retcode "$retcode"
EXIT_STATUS=$?

exit $EXIT_STATUS
