# Runs after /etc/zprofile, whose path_helper would otherwise reorder PATH
[[ -x /opt/homebrew/bin/brew ]] && eval "$(/opt/homebrew/bin/brew shellenv)"
