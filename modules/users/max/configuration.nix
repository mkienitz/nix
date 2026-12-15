{
  inputs,
  lib,
  ...
}:
let
  # Order matters: it decides the order of home.packages and persistence
  # entries, so keep it stable to avoid rebuilding unchanged hosts.
  profile = [
    "agents"
    "karabiner"
    "fonts"
    "rex"
    "ssh"
    "stylix"
    "git"
    "mvim"
    "shell-utils"
    "starship"
    "tmux"
    "zsh"
  ];
  # Workstation-only aspects: servers are no SSH origin and have no GUI.
  workstationOnly = [
    "karabiner"
    "fonts"
    "ssh"
  ];
  aspects = map (name: inputs.self.modules.homeManager.${name});
in
{
  flake.modules.darwin.max = {
    imports = with inputs.self.modules.darwin; [
      homebrew
    ];
  };

  flake.modules.homeManager.max.imports = aspects profile;
  flake.modules.homeManager.max-base.imports = aspects (lib.subtractLists workstationOnly profile);
}
