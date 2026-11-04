{
  flake.modules.homeManager.rex =
    { lib, pkgs, ... }:
    {
      # TODO: replace with proper config once Rex is managed fully via nix
      home.sessionPath = lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
        "/Applications/Rex Beta.app/Contents/Helpers/Rex Server.rex/Contents/MacOS"
      ];
    };
}
