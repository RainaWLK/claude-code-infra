TF_WS_STYLE=$'\001\033[36m\002'       # cyan
RESET_STYLE=$'\001\033[0m\002'

get_tf_workspace() {
    TF_WS_PROMPT=''
    [[ -f ".terraform/environment" ]] || return

    local ws=''
    read -r ws < .terraform/environment 2>/dev/null || :

    if [ -n "$ws" ]; then
        TF_WS_PROMPT="${TF_WS_STYLE}($ws)${RESET_STYLE} "
    fi
    echo $TF_WS_PROMPT
}
