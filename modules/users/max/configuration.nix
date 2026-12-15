{
  inputs,
  ...
}:
{
  flake.modules.darwin.max = {
    imports = with inputs.self.modules.darwin; [
      homebrew
      karabiner
      ssh
    ];
  };

  # Shell profile shared by every machine max logs into.
  flake.modules.homeManager.max-base = {
    imports = with inputs.self.modules.homeManager; [
      agents
      rex
      git
      lazygit
      mvim
      shell-utils
      starship
      tmux
      zsh
    ];
    # The system GC runs as root and can't see max's profiles under
    # ~/.local/state/nix/profiles (home-manager generations included), so prune
    # those here; their store paths are then freed by either GC run.
    nix.gc = {
      automatic = true;
      options = "--delete-older-than 14d";
    };
  };

  # The Mac workstation: GUI and SSH origin with local keys.
  flake.modules.homeManager.max = {
    imports = with inputs.self.modules.homeManager; [
      max-base
      fonts
      ssh
    ];
  };
}
