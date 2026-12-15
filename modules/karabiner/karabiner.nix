{ inputs, ... }:
{
  flake.modules.darwin.karabiner = {
    homebrew.casks = [ "karabiner-elements" ];
    home-manager.sharedModules = [ inputs.self.modules.homeManager.karabiner ];
  };

  flake.modules.homeManager.karabiner =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      # Let Home Manager clean up the old managed symlink before seeding.
      home.activation.seedKarabinerConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        (
          target=${lib.escapeShellArg "${config.xdg.configHome}/karabiner/karabiner.json"}
          if [[ ! -e "$target" && ! -L "$target" ]]; then
            umask 077
            run mkdir -p -- "''${target%/*}"
            run cp -T --update=none --no-preserve=mode -- ${./karabiner.json} "$target"
          fi
        )
      '';
    };
}
