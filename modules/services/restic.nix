# TODO make reusable for different hosts
{ inputs, ... }:
{
  flake.modules.nixos.restic =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      prepareScripts = config.local.restic.persist.prepareScripts;
      sboxHost = "u400140.your-storagebox.de";
      url = "u400140-sub1@${sboxHost}";
    in
    {
      options.local.restic.persist.prepareScripts = lib.mkOption {
        type = lib.types.listOf lib.types.package;
        default = [ ];
        description = "Executable scripts run in order before the persist backup.";
      };

      config = {
        age.secrets = {
          hetzner-sbox2-ssh-key.rekeyFile = inputs.secrets + "/hetzner-sbox2-ssh-key.age";
          backup-password.generator.script = "alnum";
        };
        services = {
          restic.backups.persist = {
            # Restic accepts a single script, so collect contributions here.
            backupPrepareCommand = lib.mkIf (prepareScripts != [ ]) ''
              #!${pkgs.runtimeShell}
              set -e
              ${lib.concatMapStringsSep "\n" (script: lib.escapeShellArg (toString script)) prepareScripts}
            '';
            paths = [ "/persist" ];
            repository = "sftp://${url}:23/";
            extraOptions = [
              "sftp.command='ssh -p23 ${url} -i ${config.age.secrets.hetzner-sbox2-ssh-key.path} -s sftp'"
            ];
            initialize = true;
            passwordFile = config.age.secrets.backup-password.path;
            timerConfig = {
              Persistent = true;
              OnCalendar = "02:00";
            };
            pruneOpts = [
              "--keep-daily 7"
              "--keep-weekly 5"
              "--keep-monthly 12"
              "--keep-yearly 75"
            ];
          };
          openssh.knownHosts.sbox2 = {
            publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIICf9svRenC/PLKIL9nk6K/pxQgoiFC41wTNvoIncOxs";
            hostNames = [ sboxHost ];
          };
        };
      };
    };
}
