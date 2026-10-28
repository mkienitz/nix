{
  flake.modules.homeManager.ghostty =
    { pkgs, ... }:
    {
      programs.ghostty = {
        enable = true;
        package =
          if pkgs.stdenv.hostPlatform.isDarwin then
            (
              # TODO: Temp override
              pkgs.callPackage (builtins.fetchurl {
                url = "https://raw.githubusercontent.com/NixOS/nixpkgs/61e26c4c9a18304e4b2e9d3cf184b7fa92895300/pkgs/by-name/gh/ghostty-bin/package.nix";
                sha256 = "sha256-sLlmkYfyV0nLSnwJ6CULQ9uXkkzxK/VSef+CJQojt4Y=";
              }) { }
              # pkgs.ghostty-bin
            )
          else
            pkgs.ghostty;
        settings = {
          font-family = "JetBrains Mono";
          font-size = 16;
          theme = "Gruvbox Dark";
          keybind = "global:cmd+backquote=toggle_quick_terminal";
          quick-terminal-position = "center";
          quick-terminal-size = "50%,50%";
          quick-terminal-animation-duration = 0;
          bell-features = "system";
          macos-titlebar-style = "tabs";
          macos-titlebar-proxy-icon = "hidden";
          macos-option-as-alt = "left";
          clipboard-paste-protection = false;
          clipboard-read = "allow";
          clipboard-write = "allow";
          shell-integration-features = "ssh-env";
        };
      };
    };
}
