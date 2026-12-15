# Remote Login on io, so Rex on iOS can reach io's Rex server over the tailnet
# (ssh://max@io.ts.maxkienitz.com). Only max, only with the iOS Secure Enclave
# keys: the laptop also sits on untrusted networks.
{ config, ... }:
{
  flake.modules.darwin.io = {
    # Apple's sshd, started by nix-darwin instead of System Settings.
    services.openssh = {
      enable = true;
      # macOS turns on PAM (100-macos.conf), which allows password logins
      # unless both of these are off.
      extraConfig = ''
        AllowUsers max
        PasswordAuthentication no
        KbdInteractiveAuthentication no
      '';
    };
    users.users.max.openssh.authorizedKeys.keys = config.constants.sshKeys.ios;
  };
}
