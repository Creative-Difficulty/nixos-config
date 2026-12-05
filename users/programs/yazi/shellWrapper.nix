{ wrapperName }:
# Plain string substitution instead of pkgs.replaceVars + readFile, which needs to build a derivation
# during evaluation (import from derivation) and so can't be evaluated for another platform
builtins.replaceStrings [ "@shellwrappername@" ] [ wrapperName ] (
  builtins.readFile ./bashZshShellWrapper
)
