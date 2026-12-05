if [[ -n $SSH_CONNECTION ]]; then
  export EDITOR=vim
fi

if [[ $OSTYPE == darwin* ]]; then
  export SDKROOT="$(xcrun --show-sdk-path)"
  alias kicad-cli="/Applications/KiCad/KiCad.app/Contents/MacOS/kicad-cli"
fi
