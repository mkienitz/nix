{ inputs, ... }:
{
  flake.modules.homeManager.shell-utils =
    {
      pkgs,
      ...
    }:
    {
      imports = [
        inputs.nix-index-database.homeModules.nix-index
      ];

      home = {
        # Various command line tools
        packages = [
          pkgs.brother-label
          pkgs.cloc
          pkgs.curl
          pkgs.eza
          pkgs.fd
          pkgs.fzf
          pkgs.gh
          pkgs.git-filter-repo
          pkgs.hexyl
          pkgs.hyperfine
          pkgs.pandoc
          pkgs.ripgrep
          pkgs.texliveMedium
          pkgs.timg
          pkgs.tldr
          pkgs.tree-sitter
          pkgs.wget
        ];
      };

      programs = {
        nix-index-database.comma.enable = true;
        nix-index = {
          enable = true;
          enableZshIntegration = true;
        };
        zoxide = {
          enable = true;
          enableZshIntegration = true;
        };
        direnv = {
          enable = true;
          enableZshIntegration = true;
          nix-direnv.enable = true;
        };
        bat = {
          enable = true;
          config.theme = "gruvbox-dark";
        };
        yazi = {
          enable = true;
          shellWrapperName = "y";
        };
      };

      home.persistence."/state".directories = [
        ".local/share/direnv/allow"
        ".local/share/zoxide"
      ];
    };
}
