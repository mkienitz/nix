{
  flake.modules.darwin.io =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        pkgs.coreutils
        pkgs.openssh
      ];

      ids.gids.nixbld = 30000;

      system = {
        defaults = {
          CustomUserPreferences."org.gpgtools.common" = {
            DisableKeychain = false;
            UseKeychain = true;
          };
          finder = {
            AppleShowAllExtensions = true;
            _FXShowPosixPathInTitle = true;
          };
          dock.autohide = true;
          NSGlobalDomain = {
            AppleShowAllExtensions = true;
            NSWindowShouldDragOnGesture = true;
            InitialKeyRepeat = 14;
            KeyRepeat = 1;
          };
        };
        stateVersion = 5;
      };
    };
}
