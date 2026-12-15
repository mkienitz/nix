{
  flake.modules.homeManager.git = {
    programs.git = {
      enable = true;
      signing.format = "ssh";
      ignores = [
        ".direnv"
        ".DS_Store"
      ];
      settings = {
        user = {
          name = "Maximilian Kienitz";
          email = "max@kienitz.dev";
        };
        core.editor = "vim";
        init.defaultBranch = "main";
        merge.conflictstyle = "diff3";
        pull.rebase = true;
        push.autoSetupRemote = true;
      };
    };
  };
}
