# max as a system user. The Home Manager profiles live in ./home.nix.
{ inputs, ... }:
{
  # max on headless Linux: the shell profile, with outgoing ssh only through
  # an agent forwarded from the client (no local keys).
  flake.modules.nixos.max =
    {
      pkgs,
      config,
      ...
    }:
    {
      imports = [
        inputs.self.modules.nixos.home-manager
      ];
      users.users.max = {
        isNormalUser = true;
        home = "/home/max";
        shell = pkgs.zsh;
        inherit (config.users.users.root) hashedPassword;
      };
      programs.zsh.enable = true;

      security.doas = {
        enable = true;
        extraRules = [
          {
            users = [ "max" ];
            keepEnv = true;
          }
        ];
      };

      home-manager.users.max = {
        imports = with inputs.self.modules.homeManager; [
          max-base
          ssh-forwarded
        ];
      };
    };

  # max on the Mac workstation.
  flake.modules.darwin.max =
    { pkgs, ... }:
    {
      imports = with inputs.self.modules.darwin; [
        home-manager
        homebrew
        karabiner
        ssh
      ];
      users.users.max = {
        name = "max";
        home = "/Users/max";
        uid = 501;
        shell = pkgs.zsh;
      };

      home-manager.users.max = {
        imports = [ inputs.self.modules.homeManager.max ];
      };

      system.primaryUser = "max";
      programs.zsh.enable = true;
    };
}
