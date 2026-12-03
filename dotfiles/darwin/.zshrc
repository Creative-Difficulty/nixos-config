if [[ -n $SSH_CONNECTION ]]; then
  export EDITOR=vim
fi

if [[ $OSTYPE == darwin* ]]; then
  export SDKROOT="$(xcrun --show-sdk-path)"
  alias kicad-cli="/Applications/KiCad/KiCad.app/Contents/MacOS/kicad-cli"
fi

if command -v terminal-wakatime >/dev/null 2>&1; then
  eval "$(terminal-wakatime init)"
fi

export PATH="$HOME/.local/bin:$HOME/.bun/bin:$PATH"
