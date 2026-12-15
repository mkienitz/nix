{
  inputs,
  ...
}:
{
  flake.modules.darwin.max = {
    imports = with inputs.self.modules.darwin; [
      homebrew
    ];
  };

  # Shell profile shared by every machine max logs into.
  flake.modules.homeManager.max-base = {
    imports = with inputs.self.modules.homeManager; [
      agents
      rex
      git
      mvim
      shell-utils
      starship
      tmux
      zsh
    ];
  };

  # The Mac workstation: GUI and SSH origin with local keys.
  flake.modules.homeManager.max = {
    imports = with inputs.self.modules.homeManager; [
      max-base
      karabiner
      fonts
      ssh
    ];
  };
}
