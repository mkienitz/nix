{
  flake.modules.homeManager.karabiner =
    { lib, pkgs, ... }:
    {
      xdg.configFile."karabiner/karabiner.json" = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
        source = ./karabiner.json;
      };
    };
}
