#!/bin/bash

# Terraform wrapper script - automatically injects var-file based on workspace
# Usage: Set alias in bash_profile: alias terraform='path/to/this/terraform'

# Get the current terraform workspace (optimized with caching)
get_workspace() {
    if [ -f ".terraform/environment" ]; then
        local ws
        ws=$(cat .terraform/environment 2>/dev/null | tr -d '\n' | xargs)
        if [ -n "$ws" ]; then
            echo "$ws"
            return
        fi
    fi
    
    # 3. Finally fall back to terraform workspace show (slow)
    terraform workspace show 2>/dev/null
}

# Commands that need var-file injection
declare -a VAR_FILE_COMMANDS=("init" "plan" "apply" "import" "destroy")

# Check if first argument is one of the commands that needs var-file
needs_var_file=false
for cmd in "${VAR_FILE_COMMANDS[@]}"; do
    if [ "$1" = "$cmd" ]; then
        needs_var_file=true
        break
    fi
done

# If var-file is needed and not already provided, inject it
if [ "$needs_var_file" = true ]; then
    # Check if -var-file is already in the arguments
    if [[ ! "$@" =~ -var-file ]]; then
        workspace=$(get_workspace)
        var_file="./configs/${workspace}.main.auto.tfvars"

        # Inject var-file argument after the command only if it exists,
        # otherwise run plain terraform
        if [ -n "$workspace" ] && [ -f "$var_file" ]; then
            set -- "$1" "-var-file=$var_file" "${@:2}"
        fi
    fi
fi

# Execute the actual terraform command
#echo "terraform $@"
command terraform "$@"
