{ inputs, ... }:
{
  # Brews and casks a nix feature depends on are declared by that feature
  # (e.g. karabiner, ssh); this list holds standalone apps.
  flake.modules.darwin.homebrew = {
    home-manager.sharedModules = [ inputs.self.modules.homeManager.homebrew ];
    homebrew = {
      enable = true;
      global = {
        brewfile = false;
      };
      greedyCasks = true;
      onActivation = {
        autoUpdate = true;
        cleanup = "zap";
        upgrade = true;
      };
      taps = [
        # for ketch
        {
          name = "1broseidon/tap";
          trusted = true;
        }
      ];
      brews = [
        "m1ddc"
        "mole"
        # TODO: nixpkgs version is too trailing atm
        "ketch"
      ];
      casks = [
        "bruno"
        "calibre"
        "discord"
        "docker-desktop"
        "google-chrome"
        "visual-studio-code"
        "keyboardcleantool"
        "macfuse"
        "monodraw"
        "mullvad-vpn"
        "obsidian"
        "orcaslicer"
        "rectangle"
        "rustdesk"
        "signal"
        "zoom"
      ];
    };
  };

  flake.modules.homeManager.homebrew = {
    home.sessionPath = [ "/opt/homebrew/bin/" ];
  };
}
