#!/bin/bash

# install homebrew
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# modify default shell to bash5
/opt/homebrew/bin/brew install bash

echo /opt/homebrew/bin/bash | sudo tee -a /etc/shells
chsh -s /opt/homebrew/bin/bash
echo 'export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"' >> ~/.bashrc
echo "restart your terminal to use bash5 as default shell"
# echo $BASH_VERSION

# install aws cli
curl -fsSL https://awscli.amazonaws.com/v2/install.sh | bash

# install apple container
curl -fsSL https://github.com/apple/container/releases/download/1.5.0/container-1.5.0-installer-signed.pkg

# cat >> ~/.bash_profile <<'EOF'
# docker() {
#   if (( $# == 0 )); then container --help; return; fi
#   local cmd=$1; shift
#   case $cmd in
#     ps)           container list "$@" ;;
#     images)       container image list "$@" ;;
#     rmi)          container image delete "$@" ;;
#     pull|push|tag|save|load) container image "$cmd" "$@" ;;
#     login|logout) container registry "$cmd" "$@" ;;
#     compose)      container-compose "$@" ;;
#     *)            container "$cmd" "$@" ;;
#   esac
# }
# export -f docker
# EOF
echo 'export PATH="$HOME/.docker/bin:$PATH"' >> ~/.bashrc

# install Rosetta 2 (for x86 emulation on Apple Silicon)
softwareupdate --install-rosetta --agree-to-license

# install kubectl & kubectx
brew install kubectl
brew install kubectx
brew install helm


# kube-ps1
brew install kube-ps1

# uv
brew install uv
uv python install 3.14 --default

# route pip / pip3 to uv pip
if ! grep -q '^pip() { uv pip' ~/.bashrc 2>/dev/null; then
  cat >> ~/.bashrc <<'EOF'

# uv: use pip / pip3 as uv pip
pip()  { uv pip "$@"; }
pip3() { uv pip "$@"; }
EOF
fi

# tf and tfswitch
brew install tfswitch
echo "export TF_BINARY_PATH=\"$HOME/.local/bin/terraform\"" >> ~/.bashrc
echo "alias terraform='$HOME/.local/bin/terraform-wrapper.sh'" >> ~/.bashrc

# psql
brew install libpq
brew link --force libpq

# mongodb
brew install mongodb-database-tools

# nvm, nodejs
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.8/install.sh | bash



