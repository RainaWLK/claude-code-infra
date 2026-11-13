#!/bin/bash
# put into ~/.bash_profile
source "/opt/homebrew/opt/kube-ps1/share/kube-ps1.sh"
source "/Users/luke/.local/bin/terraform-prompt.sh"

PS1='\h:\W \u\$ '

export KUBE_PS1_NS_ENABLE=false

# stop the venv's activate script from adding its own uncolored "(venv) "
export VIRTUAL_ENV_DISABLE_PROMPT=1
VENV_STYLE=$'\001\033[32m\002'        # green

# colored "(venv) " while a python venv is active, otherwise kube + terraform
prompt_prefix() {
    if [[ -n "$VIRTUAL_ENV" ]]; then
        echo "${VENV_STYLE}(venv: ${VIRTUAL_ENV_PROMPT})${RESET_STYLE} "
        return
    fi
    echo "$(kube_ps1)$(get_tf_workspace) "
}
PS1='$(prompt_prefix)'$PS1