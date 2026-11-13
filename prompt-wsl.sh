# Get the current user and convert it to lowercase
CURRENT_USER_LOWER="${USER,,}"
CURRENT_HOST_LOWER="${HOSTNAME,,}"

#PS1='\[\033]0;$TITLEPREFIX:$PWD\007\]' # set window title
PS1='\[\033]0;Bash: ${PWD//[^[:ascii:]]/?}\007\]'  # set window title
PS1="$PS1"'${TF_WS_PROMPT}'    # terraform workspace, e.g. "(prod) "
PS1="$PS1""$CURRENT_USER_LOWER""@""$CURRENT_HOST_LOWER"" "            # user@host<space>
PS1="$PS1"'\[\033[33m\]'       # change to brownish yellow
PS1="$PS1"'\w'                 # current working directory

PS1="$PS1"'\[\033[0m\]'        # change color
PS1="$PS1"' % '                 # prompt: always $

#alias terraform='/usr/local/bin/terraform.sh'
#export TF_INSTALL_PATH='/usr/local/bin/.terraform.versions'