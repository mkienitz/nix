{
  flake.modules.homeManager.lazygit = {
    programs.lazygit = {
      enable = true;
      settings = {
        disableStartupPopups = true;
        gui = {
          showCommandLog = true;
          showFileTree = true;
          showIcons = true;
          showListFooter = false;
          showRandomTip = false;
          theme = {
            activeBorderColor = [
              "blue"
              "bold"
            ];
            cherryPickedCommitBgColor = [ "cyan" ];
            cherryPickedCommitFgColor = [ "blue" ];
            inactiveBorderColor = [ "white" ];
            optionsTextColor = [ "blue" ];
            selectedLineBgColor = [ "default" ];
            selectedRangeBgColor = [ "default" ];
            unstagedChangesColor = [ "red" ];
          };
        };
        notARepository = "skip";
        os = {
          editPreset = "nvim";
        };
      };
    };

    programs.zsh.shellAliases.lg = "lazygit";
  };
}
