{
  flake.modules.darwin.macos-defaults.system.defaults = {
    # TODO: likely stale, GPG Suite is not installed.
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
}
