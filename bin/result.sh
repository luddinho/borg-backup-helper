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
#    printf "\n"
#    printf "SCRIPT:     %-10s\n" "$SCRIPT"
#    printf "COMMAND:    %-10s\n" "$COMMAND"
#    printf "RESULT:     %-10s\n" "$RESULT"
#    printf "RET:        %-10s\n" "$RET"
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

usage() {
    cat <<EOF

    This script displays the result of the borg command.
    The script takes the following options:

    -s, --script    The subscript that was executed.
    -c, --command   The command that was executed.
    -r, --result    The result of the borg command.
    -R, --retcode   The return code of the borg command.

    -j, --json      Output in JSON format.
    -h, --help      Display this help and exit.

EOF
}

# Parse the command line arguments
filename=$(basename -- "$0")
PARSED_OPTIONS=$(getopt -n "$filename" -o s:c:r:R:jh --long script:,command:,result:,retcode:,log-json,help -- "$@")
retcode=$?
if [ $retcode -ne 0 ]; then
    usage
    exit 1
fi

# Evaluate the parsed options
eval set -- "$PARSED_OPTIONS"

while true; do
    case "$1" in
        -s|--script)                SCRIPT="$2"; shift 2 ;;
        -c|--command)               COMMAND="$2"; shift 2 ;;
        -r|--result)                RESULT="$2"; shift 2 ;;
        -R|--retcode)               RET="$2"; shift 2 ;;
        -j|--log-json)              LOG_JSON=true; shift ;;
        -h|--help)                  usage; exit 0 ;;
        --)                         shift; break ;;
        *)                          usage; exit 1 ;;
    esac
done

# Check if the options are set
if [ -z "$SCRIPT" ] || [ -z "$COMMAND" ] || [ -z "$RESULT" ]; then
    echo "Error: The required options are not set."
    usage
    exit 1
fi

# Call the debug function only if the debug flag is set
[ "$S_DEBUG" = true ] && debug_info

if [ "$LOG_JSON" = true ]; then
    # JSON output
    # echo -e "{\n\"script\": \"$SCRIPT\",\n\"command\": \"$COMMAND\",\n\"result\": \"$RESULT\",\n\"retcode\": $RET\n}"
    JSON_SUBSCRIPT="Subscript: $SCRIPT"
    JSON_COMMAND="Command: $COMMAND"
    JSON_RET="Return Code: $RET"
    JSON_RESULT="Result: $RESULT"
    #JSON_FMT='{"type": "%s", "time": "%s", "message": "%s", "levelname": "%s", "name": "%s"}\n'
    printf '{"type": "%s", "time": "%s", "message": "%s", "levelname": "%s", "name": "%s"}\n' "log_message" "$(date +%s.%N | cut -b1-18)" "$JSON_SUBSCRIPT" "INFO" "borg-backup-helper.result.stats"
    printf '{"type": "%s", "time": "%s", "message": "%s", "levelname": "%s", "name": "%s"}\n' "log_message" "$(date +%s.%N | cut -b1-18)" "$JSON_COMMAND" "INFO" "borg-backup-helper.result.stats"
    printf '{"type": "%s", "time": "%s", "message": "%s", "levelname": "%s", "name": "%s"}\n' "log_message" "$(date +%s.%N | cut -b1-18)" "$JSON_RET" "INFO" "borg-backup-helper.result.stats"
    printf '{"type": "%s", "time": "%s", "message": "%s", "levelname": "%s", "name": "%s"}\n' "log_message" "$(date +%s.%N | cut -b1-18)" "$JSON_RESULT" "INFO" "borg-backup-helper.result.stats"
else
cat <<EOF

Result information
------------------------------------------------------------------------------
Command:        $COMMAND
Return Code:    $RET
Result:         $RESULT

------------------------------------------------------------------------------

EOF
fi

exit "$RET"
