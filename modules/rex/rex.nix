{ inputs, ... }:
let
  # The official Home Manager module (programs.rex, services.rex). Several
  # aspects import it; the key makes the module system load it only once.
  rexModule = {
    key = "rex-official-home-manager-module";
    imports = [ inputs.rex.homeManagerModules.default ];
  };
in
{
  # Rex client config. On macOS the Rex app (installed by hand, updated by
  # itself) provides the rex CLI and server, so the module only manages
  # init.lua (read by the app's bundled server; apply changes with
  # `rex config reload`). Terminfo and the ssh guard are added alongside.
  flake.modules.homeManager.rex =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      # Only its data files are used: the xterm-rex terminfo entry and the
      # packaged ssh guard. Its binary stays off PATH, so the app's CLI is the
      # only `rex`.
      rexData = inputs.rex.packages.${pkgs.stdenv.hostPlatform.system}.rex;
      terminfoEntry = "${rexData}/share/terminfo/x/xterm-rex";
      terminfoAlias = "${rexData}/share/terminfo/r/rex";
    in
    {
      imports = [ rexModule ];
      config = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
        home.sessionPath = [
          "/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS"
        ];
        programs.rex = {
          enable = true;
          package = null;
          config = ./init.lua;
        };

        # What programs.rex.terminfo and programs.rex.sshGuard would do, which
        # require a package. Same paths as the module: Linux and macOS terminfo
        # layouts, and the account's own guard before the packaged one.
        home.file = {
          ".terminfo/x/xterm-rex".source = terminfoEntry;
          ".terminfo/78/xterm-rex".source = terminfoEntry;
          ".terminfo/r/rex".source = terminfoAlias;
          ".terminfo/72/rex".source = terminfoAlias;
        };
        programs.ssh.includes = [
          "${config.home.homeDirectory}/.config/rex/ssh_config"
          "${rexData}/share/rex/ssh_config.d/50-rex.conf"
        ];
      };
    };

  # A personal Rex server, run as the Home Manager user. Panes open as that
  # user, and clients reach it with `rex -S ssh://USER@HOST`.
  flake.modules.homeManager.rex-server =
    { config, ... }:
    {
      imports = [ rexModule ];
      # systemd user unit "rex". It also enables programs.rex (CLI + terminfo).
      # Deploys don't restart it: run `systemctl --user restart rex` to pick up
      # a new version, which ends and restores every session.
      services.rex.enable = true;
      # The guard (TERM fallback for ssh from a Rex pane) lives in ~/.ssh/config,
      # which only exists with programs.ssh.
      programs.rex.sshGuard = config.programs.ssh.enable;
      home.persistence."/state".directories = [ ".local/state/rex" ];
    };
}
