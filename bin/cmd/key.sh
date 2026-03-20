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
    if [[ "${PATHS}" == *" "* ]]; then
        printf "PATH:     %-10\"%s\"\n" "$PATHS"
    else
        printf "PATH:     %-10s\n" "$PATHS"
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

usage() {
    cat <<EOF

    borg [common options] key <COMMAND> [options]

    COMMAND
        --change-passphrase                 This command can be used to change this passphrase.
        --export                            This command allows one to backup this essential key.
        --import                            This command restores a key previously backed up with the export command.

EOF
}

# Function to display help
usage_change_passphrase() {
    cat <<EOF

    borg [common options] key change-passphrase [options] [REPOSITORY]

    The key files used for repository encryption are optionally passphrase protected.
    This command can be used to change this passphrase.

    # positional arguments
        --repo REPOSITORY

    REPOSITORY
        -- REPOSITORY                       The repository to change the passphrase for.

    # Common options
        --critical                          work on log level CRITICAL
        --error                             work on log level ERROR
        --warning                           work on log level WARNING (default)
        --info, -v, --verbose               work on log level INFO
        --debug                             enable debug output, work on log level DEBUG
        --show-version                      show/log the borg version
        --show-rc                           show/log the return code (rc)

        -h, --help                          Print this help

EOF
}

usage_export() {
    cat <<EOF

    borg [common options] key export [options] [REPOSITORY] [PATH]

    If repository encryption is used, the repository is inaccessible without the key.
    This command allows one to backup this essential key.
    Note that the backup produced does not include the passphrase itself (i.e. the exported key stays encrypted).
    In order to regain access to a repository, one needs both the exported key and the original passphrase.

    # positional arguments
        --repo REPOSITORY
        --path PATH                         where to store the backup

    REPOSITORY PATH
        -- REPOSITORY PATH                  The repository to export the key for and the path to store the backup.

    # optional arguments
        --paper                             Create an export suitable for printing and later type-in
        --qr-html                           Create an html file suitable for printing and later type-in or qr scan

    # Common options
        --critical                          work on log level CRITICAL
        --error                             work on log level ERROR
        --warning                           work on log level WARNING (default)
        --info, -v, --verbose               work on log level INFO
        --debug                             enable debug output, work on log level DEBUG
        --show-version                      show/log the borg version
        --show-rc                           show/log the return code (rc)

        -h, --help                          Print this help

EOF
}

usage_import() {
    cat <<EOF

    borg [common options] key import [options] [REPOSITORY] [PATH]

    This command restores a key previously backed up with the export command.
    If the --paper option is given, the import will be an interactive process in which each
    line is checked for plausibility before proceeding to the next line. For this format PATH must not be given.

    # positional arguments
        --repo REPOSITORY
        --path PATH                         path to the backup ('-' to read from stdin)

    REPOSITORY PATH
        -- REPOSITORY PATH                  The repository to import the key for and the path to the backup.

    # optional arguments
        --paper                             interactively import from a backup done with --paper

    # Common options
        --critical                          work on log level CRITICAL
        --error                             work on log level ERROR
        --warning                           work on log level WARNING (default)
        --info, -v, --verbose               work on log level INFO
        --debug                             enable debug output, work on log level DEBUG
        --show-version                      show/log the borg version
        --show-rc                           show/log the return code (rc)

        -h, --help                          Print this help

EOF
}

# Default values
CHANGE_PASSPHRASE=false
EXPORT=false
IMPORT=false

# positional arguments
REPOSITORY=""
PATHS=""
#REPO_PATHS=()

# optional arguments
PAPAER=false
QR_HTML=false

# Common options
## General common options
CRITICAL=false
ERROR=false
WARNING=false
INFO=false
VERBOSE=false
DEBUG=false
SHOW_VERSION=false
SHOW_RC=false

# Parse the command line arguments
filename=$(basename "$0")
PARSED_OPTIONS=$(getopt -n "$filename" -o vh --long change-passphrase,export,import,repo:,path:,paper,qr-html,critical,error,warning,info,verbose,debug,show-version,show-rc,help -- "$@")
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
        --change-passphrase)
            CHANGE_PASSPHRASE=true
            EXPORT=false
            IMPORT=false
            shift
            ;;
        --export)
            CHANGE_PASSPHRASE=false
            EXPORT=true
            IMPORT=false
            shift
            ;;
        --import)
            CHANGE_PASSPHRASE=false
            EXPORT=false
            IMPORT=true
            shift
            ;;

        # positional arguments
        --repo)                     REPOSITORY="$2"; shift 2 ;;
        --path)                     PATHS="$2"; shift 2 ;;

        # optional arguments
        --paper)                    PAPAER=true; QR_HTML=false; shift ;;
        --qr-html)                  QR_HTML=true; PAPAER=false; shift ;;

        # Common options
        ## General common options
        --critical)                 CRITICAL=true; shift ;;
        --error)                    ERROR=true; shift ;;
        --warning)                  WARNING=true; shift ;;
        --info)                     INFO=true; shift ;;
        -v|--verbose)               VERBOSE=true; shift ;;
        --debug)                    DEBUG=true; shift ;;
        --show-version)             SHOW_VERSION=true; shift ;;
        --show-rc)                  SHOW_RC=true; shift ;;

        # Help
        -h|--help)
            if [ "$CHANGE_PASSPHRASE" = false ] && [ "$EXPORT" = false ] && [ "$IMPORT" = false ]; then
                usage
                exit 0
            elif [ "$CHANGE_PASSPHRASE" = true ]; then
                usage_change_passphrase
                exit 0
            elif [ "$EXPORT" = true ]; then
                usage_export
                exit 0
            elif [ "$IMPORT" = true ]; then
                usage_import
                exit 0
            fi
            ;;

        # End of options
        --)                         shift; break ;;

        # Default
        *)                          usage; exit 1 ;;
    esac
done

# # Check if the REPOSITORY and PATHS have been passed as argument and assign them depending on the mode of operation to the respective variables
# if [ "$CHANGE_PASSPHRASE" = true ]; then
#     if [ ${#REPO_PATHS[@]} -eq 1 ]; then
#         PATHS="${REPO_PATHS[0]}"
#     fi
# elif [ "$EXPORT" = true ] || [ "$IMPORT" = true ]; then
#     if [ ${#REPO_PATHS[@]} -eq 2 ]; then
#         REPOSITORY="${REPO_PATHS[0]}"
#         PATHS="${REPO_PATHS[1]}"
#     elif
#         [ ${#REPO_PATHS[@]} -eq 1 ]; then
#         PATHS="${REPO_PATHS[0]}"
#     fi
# fi

# Check if any of the key command is given, if not print the usage
if [ "$CHANGE_PASSPHRASE" = false ] && [ "$EXPORT" = false ] && [ "$IMPORT" = false ]; then
    usage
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
[ "$PAPAER" = true ]                    && OPTIONS+=(--paper)
[ "$QR_HTML" = true ]                   && OPTIONS+=(--qr-html)

## General common options
[ "$CRITICAL" = true ]                  && OPTIONS+=(--critical)
[ "$ERROR" = true ]                     && OPTIONS+=(--error)
[ "$WARNING" = true ]                   && OPTIONS+=(--warning)
[ "$INFO" = true ]                      && OPTIONS+=(--info)
[ "$VERBOSE" = true ]                   && OPTIONS+=(--verbose)
[ "$DEBUG" = true ]                     && OPTIONS+=(--debug)
[ "$SHOW_VERSION" = true ]              && OPTIONS+=(--show-version)
[ "$SHOW_RC" = true ]                   && OPTIONS+=(--show-rc)

# Remove leading and trailing whitespaces
REPOSITORY=$(echo "$REPOSITORY" | awk '{$1=$1};1')
PATHS=$(echo "$PATHS" | awk '{$1=$1};1')

# Call the debug function only if the debug flag is set
[ "$S_DEBUG" = true ] && debug_info

# Execute borg key change-passphrase
if [ "$CHANGE_PASSPHRASE" = true ]; then

    if [ -z "$BORG_PASSPHRASE" ]; then
        read -r -s -p "Enter old passphrase: " BORG_PASSPHRASE
        echo
    fi
    while true; do
        if [ -z "$BORG_NEW_PASSPHRASE" ]; then
            read -r -s -p "Enter new passphrase (or press 'x' to abort): " BORG_NEW_PASSPHRASE
            echo
            if [ "$BORG_NEW_PASSPHRASE" = "x" ]; then
                echo "Operation aborted by user."
                exit 1
            fi
            # Ask user to confirm the new passphrase
            read -r -s -p "Confirm new passphrase: " BORG_NEW_PASSPHRASE_CONFIRM
            echo
            # check if the new passphrase and confirm passphrase are the same
            if [ "$BORG_NEW_PASSPHRASE" = "$BORG_NEW_PASSPHRASE_CONFIRM" ]; then
                break
            else
                echo "Error: The new passphrase and confirm passphrase are not the same. Please try again."
                BORG_NEW_PASSPHRASE=""
            fi
        fi
    done

    unset BORG_PASSCOMMAND
    export BORG_PASSPHRASE
    export BORG_NEW_PASSPHRASE

    # check if the options are empty
    if [ -z "${OPTIONS[*]}" ]; then
        COMMAND="borg key change-passphrase $BORG_REPO"
        borg key change-passphrase "$BORG_REPO"
        retcode=$?
    else
        COMMAND="borg key change-passphrase ${OPTIONS[*]} $BORG_REPO"
        borg key change-passphrase "${OPTIONS[@]}" "$BORG_REPO"
        retcode=$?
    fi

    # Check the return code of the borg command and print the appropriate message
    if [ $retcode -eq 0 ]; then
        echo "Passphrase changed successfully."
        RESULT="Passphrase changed successfully."

        # Ask user if he wants to write the new passphrase BORG_NEW_PASSPHRASE into the PASSWD_FILE
        while true; do
            read -r -p "Do you want to update the passphrase in the PASSWD_FILE? (y/n): " yn
            case $yn in
                [Yy]* )
                    # Save passphrase into the PASSWD_FILE
                    if [ -z "$PASSWD_FILE" ]; then
                        echo "Error: The PASSWD_FILE environment variable is not set."
                        exit 1
                    else
                        # make a backup of the old PASSWD_FILE
                        if [ -f "$PASSWD_FILE" ]; then
                            cp -p "$PASSWD_FILE" "$PASSWD_FILE.bak"
                            echo "Backup of the old password file created at $PASSWD_FILE.bak"
                        fi
                        # write the new passphrase into the PASSWD_FILE
                        echo "$BORG_NEW_PASSPHRASE" > "$PASSWD_FILE"
                    fi
                    break
                    ;;
                [Nn]* )
                    break
                    ;;
                * )
                    echo "Please answer yes or no."
                    ;;
            esac
        done
    else
        RESULT="Error with the passphrase change."
    fi
fi

# Execute borg key export
if [ "$EXPORT" = true ]; then
    # check if the options and path are empty
    if [ -z "${OPTIONS[*]}" ] && [ -z "$PATHS" ]; then
        COMMAND="borg key export $BORG_REPO"
        borg key export "$BORG_REPO"
        retcode=$?
    elif [ -z "${OPTIONS[*]}" ] && [ -n "$PATHS" ]; then
        COMMAND="borg key export $BORG_REPO $PATHS"
        borg key export "$BORG_REPO" "$PATHS"
        retcode=$?
    elif [ -n "${OPTIONS[*]}" ] && [ -z "$PATHS" ]; then
        COMMAND="borg key export ${OPTIONS[*]} $BORG_REPO"
        borg key export "${OPTIONS[@]}" "$BORG_REPO"
        retcode=$?
    elif [ -n "${OPTIONS[*]}" ] && [ -n "$PATHS" ]; then
        COMMAND="borg key export ${OPTIONS[*]} $BORG_REPO $PATHS"
        borg key export "${OPTIONS[@]}" "$BORG_REPO" "$PATHS"
        retcode=$?
    fi
    # Check the return code of the borg command and print the appropriate message
    if [ $retcode -eq 0 ]; then
        echo "Key exported successfully."
        RESULT="Key exported successfully."
    else
        RESULT="Error with the key export."
    fi
fi

# Execute borg key import
if [ "$IMPORT" = true ]; then
    # check if the options and path are empty
    if [ -z "${OPTIONS[*]}" ] && [ -z "$PATHS" ]; then
        COMMAND="borg key import $BORG_REPO"
        borg key import "$BORG_REPO"
        retcode=$?
    elif [ -z "${OPTIONS[*]}" ] && [ -n "$PATHS" ]; then
        COMMAND="borg key import $BORG_REPO $PATHS"
        borg key import "$BORG_REPO" "$PATHS"
        retcode=$?
    elif [ -n "${OPTIONS[*]}" ] && [ -z "$PATHS" ]; then
        COMMAND="borg key import ${OPTIONS[*]} $BORG_REPO"
        borg key import "${OPTIONS[@]}" "$BORG_REPO"
        retcode=$?
    elif [ -n "${OPTIONS[*]}" ] && [ -n "$PATHS" ]; then
        COMMAND="borg key import ${OPTIONS[*]} $BORG_REPO $PATHS"
        borg key import "${OPTIONS[@]}" "$BORG_REPO" "$PATHS"
        retcode=$?
    fi

    # Check the return code of the borg command and print the appropriate message
    if [ $retcode -eq 0 ]; then
        echo "Key imported successfully."
        RESULT="Key imported successfully."
    else
        RESULT="Error with the key import."
    fi
fi

# Print result message, call the result.sh script
# shellcheck disable=SC2046
$(dirname "$0")/../result.sh --script $(basename "$0") --command "$COMMAND" --result "$RESULT" --retcode "$retcode"
EXIT_STATUS=$?

exit $EXIT_STATUS
