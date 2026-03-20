#!/bin/bash

# Store all arguments in an array for debugging
declare -a PROVIDED_ARGS=("$@")

# Debugging function
debug_info() {
    printf "\n"
    printf "Debugging information\n"
    printf """%s\n" "------------------------------------------------------------------------------"
    # Print the provided arguments
    printf "%-20s : %s\n" "Provided args" "${PROVIDED_ARGS[*]}"
    printf "\n"
    printf """%s\n" "------------------------------------------------------------------------------"
    # Print the script details
    printf "%-20s : %s\n" "Script" "$SCRIPT"
    printf "%-20s : %s\n" "Config file" "$CONFIG_FILE"
    printf "%-20s : %s\n" "Option" "$OPTION"
    printf "%-20s : %s\n" "Additional args" "${ADDITIONAL_ARGS[*]}"
    printf "\n"
    printf """%s\n" "------------------------------------------------------------------------------"
    # Print the environment variables
    printf "%-20s : %s\n" "BORG_RSH" "$BORG_RSH"
    printf "%-20s : %s\n" "BORG_PASSCOMMAND" "$BORG_PASSCOMMAND"
    printf "%-20s : %s\n" "BORG_REPO" "$BORG_REPO"
    # Print the script call with all the arguments
    printf "%-20s : %s\n" "Command" "$SCRIPT ${ADDITIONAL_ARGS[*]}"
    printf "\n"
    printf """%s\n" "------------------------------------------------------------------------------"
    # Print OS specific variables and Borg version
    printf "%-20s : %s\n" "Date" "$(date)"
    printf "%-20s : %s\n" "User" "$(whoami)"
    printf "%-20s : %s\n" "Host" "$(hostname)"
    printf "%-20s : %s\n" "OS" "$(uname -v)"
    printf "%-20s : %s\n" "Borg version" "$(borg --version)"
    printf "\n"
    printf """%s\n" "------------------------------------------------------------------------------"
    printf "\n"
}

# Function to print the usage of the script
usage() {
    cat <<EOF

    Usage: $(basename "$0") --config-file <config_file> command [command arguments [-h | --help]]

    Mandatory arguments:
        --config-file <config_file>     Specify the backup configuration file

    Commands:
        benchmark                       This command benchmarks borg CRUD (create, read, update, delete) operations.
        check                           The check command verifies the consistency of a repository and its archives.
        compact                         This command frees repository space by compacting segments.
        config                          This command gets and sets options in a local repository or cache config file.
        create                          This command creates a backup archive containing all files found while recursively traversing all paths specified.
        delete                          This command deletes an archive from the repository or the complete repository.
        diff                            This command finds differences (file contents, user/group/mode) between archives.
        extract                         This command extracts the contents of an archive.
        info                            This command displays detailed information about the specified archive or repository.
        init                            This command initializes an empty repository.
        key                             This command manages keys in the key storage.
        list                            This command lists the contents of a repository or an archive.
        with-lock                       This command runs a user-specified command while locking the repository.
        break-lock                      This command breaks the repository and cache locks.
        mount                           This command mounts an archive as a FUSE filesystem. This can be useful for browsing an archive or restoring individual files.
        umount                          This command un-mounts a FUSE filesystem that was mounted with borg mount.
        prune                           The prune command prunes a repository by deleting all archives not matching any of the specified retention options.
        rename                          This command renames an archive in the repository.
        export-tar                      This command creates a tarball from an archive.
        import-tar                      This command creates a backup archive from a tarball.
        upgrade                         Upgrade an existing, local Borg repository.
EOF
}

err_no_config() {
    # If no config file is provided, print an error message and exit
    cat <<EOF

    ------------------------------------------------------------------------------
    Error: No configuration file provided. Use --config-file to specify a config file.
    ------------------------------------------------------------------------------
EOF
}

# Initialize variables
SCRIPT=""
CONFIG_FILE=""
OPTION=""
ADDITIONAL_ARGS=()

# Parse arguments using a while loop to determine the command and its options
while [[ $# -gt 0 ]]; do
    case "$1" in
        --config-file)
            CONFIG_FILE="$2"
            # if the config file variable is not set, print an error message and exit the loop
            if [[ -z "$CONFIG_FILE" ]]; then
                err_no_config
                exit 1
            fi
            shift 2
            ;;
        benchmark)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="benchmark"
                SCRIPT="$(dirname "$0")/cmd/benchmark.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        check)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="check"
                SCRIPT="$(dirname "$0")/cmd/check.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        compact)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="compact"
                SCRIPT="$(dirname "$0")/cmd/compact.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        config)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="config"
                SCRIPT="$(dirname "$0")/cmd/config.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        create)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="create"
                SCRIPT="$(dirname "$0")/cmd/create.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        delete)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="delete"
                SCRIPT="$(dirname "$0")/cmd/delete.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        diff)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="diff"
                SCRIPT="$(dirname "$0")/cmd/diff.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        extract)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="extract"
                SCRIPT="$(dirname "$0")/cmd/extract.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        info)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="info"
                SCRIPT="$(dirname "$0")/cmd/info.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        init)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="init"
                SCRIPT="$(dirname "$0")/cmd/init.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        key)
            OPTION="key"
            SCRIPT="$(dirname "$0")/cmd/key.sh"
            shift
            ;;
        list)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="list"
                SCRIPT="$(dirname "$0")/cmd/list.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        with-lock)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="with-lock"
                SCRIPT="$(dirname "$0")/cmd/with-lock.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        break-lock)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="break-lock"
                SCRIPT="$(dirname "$0")/cmd/break-lock.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        mount)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="mount"
                SCRIPT="$(dirname "$0")/cmd/mount.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        umount)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="umount"
                SCRIPT="$(dirname "$0")/cmd/umount.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        prune)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="prune"
                SCRIPT="$(dirname "$0")/cmd/prune.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        rename)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="rename"
                SCRIPT="$(dirname "$0")/cmd/rename.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        export-tar)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="export-tar"
                SCRIPT="$(dirname "$0")/cmd/export-tar.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        import-tar)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="import-tar"
                SCRIPT="$(dirname "$0")/cmd/import-tar.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        upgrade)
            # Set option only if it's not already set, otherwise treat as additional args
            if [[ -z "$OPTION" ]]; then
                OPTION="upgrade"
                SCRIPT="$(dirname "$0")/cmd/upgrade.sh"
            else
                ADDITIONAL_ARGS+=("$1")
            fi
            shift
            ;;
        *)
            # Collect additional arguments
            ADDITIONAL_ARGS+=("$1")
            shift
            ;;
    esac
done

if [[ -z "$CONFIG_FILE" ]]; then
    err_no_config
    exit 1
else
    # shellcheck source=/dev/null
    source "$CONFIG_FILE"
    shift 2
    # Check if the global debug variable is set in the config file
    [ "$S_DEBUG_GLOBAL" = true ] && S_DEBUG=true || S_DEBUG=false

    # Call the appropriate script based on the passed option
    if [[ -z "$OPTION" ]]; then
        # If no option is provided, print an error message and exit
            usage
            cat <<EOF

    ------------------------------------------------------------------------------"

    Error: No command given. Use one of the commands defined in the usage section.

    ------------------------------------------------------------------------------"

EOF
            exit 1
    else
        # Check if the script file is available and executable.
        if [ ! -x "$SCRIPT" ]; then
        cat <<EOF

    ------------------------------------------------------------------------------

    Error: Script '$SCRIPT' either not available or not executable.

    ------------------------------------------------------------------------------

EOF
        exit 1
        else
            # Call the debug function only if the debug flag is set
            [ "$S_DEBUG" = true ] && debug_info
            # Execute the appropriate script with the passed arguments
            "$SCRIPT" "${ADDITIONAL_ARGS[@]}"

            # Check the exit status of the script and asign it to the variable
            EXIT_STATUS=$?
        fi
    fi
fi

# unset environment variables
unset BORG_RSH
unset BORG_PASSCOMMAND
unset BORG_REPO
unset CONFIG_FILE
unset SCRIPT

exit $EXIT_STATUS
