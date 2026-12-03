# MacBook, standalone Home Manager only (no nix-darwin yet)
{
  vars = {
    # macOS's LocalHostName (`scutil --get LocalHostName`), which nh uses
    hostName = "mbp-alex-local";
    mainUser = "alexeschanz";
    homeDirectory = "/Users/alexeschanz";
    # The age key isn't on the Mac yet. Once ~/keys/alex_secrets_1 is copied over, delete this line
    # to fall back to the default path and enable the secrets.
    masterAgeDecryptionKeyPath = null;
  };
}
