{ inputs, ... }:
{
  flake.modules.nixos.bookorbit =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      domain = "bookorbit.maxkienitz.com";
      helpers = inputs.self.lib;
      state = "/var/lib/bookorbit";
      books = "/srv/bookorbit/books";
      cache = "/var/cache/bookorbit-read-aloud-worker";
      dumps = "/var/backup/postgresql";
      pgData = config.services.postgresql.dataDir;
    in
    {
      imports = [ inputs.self.modules.nixos.acme-maxkienitz-com ];
      config = lib.mkMerge [
        (helpers.mkAcmeCert domain)
        (helpers.mkAcmeStatePersistence domain)
        {
          age.secrets.bookorbit-env.generator.script = { pkgs, ... }: ''
            printf 'JWT_SECRET=%s\n' "$(${pkgs.openssl}/bin/openssl rand -hex 32)"
            printf 'SETUP_BOOTSTRAP_TOKEN=%s\n' "$(${pkgs.openssl}/bin/openssl rand -hex 32)"
          '';
          age.secrets.bookorbit-worker-env.generator.script = { pkgs, ... }: ''
            printf 'READ_ALOUD_WORKER_TOKEN=%s\n' "$(${pkgs.openssl}/bin/openssl rand -hex 32)"
          '';
          services.bookorbit = {
            enable = true;
            environmentFile = config.age.secrets.bookorbit-env.path;
            environment = {
              HOST = "127.0.0.1";
              PORT = 3000;
              APP_URL = "https://${domain}";
              APP_DATA_PATH = state;
              LIBRARY_BROWSE_ROOT = books;
              TRUST_PROXY = "127.0.0.1";
              READ_ALOUD_WORKER_URL = "http://127.0.0.1:8787";
            };
          };
          services.postgresql = {
            package = pkgs.postgresql_17;
            settings.listen_addresses = lib.mkForce "";
          };
          systemd.services.bookorbit = {
            path = [ pkgs.ffmpeg ];
            serviceConfig.EnvironmentFile = lib.mkAfter [ config.age.secrets.bookorbit-worker-env.path ];
            unitConfig.RequiresMountsFor = [
              state
              books
            ];
          };
          systemd.services.bookorbit-migrate.unitConfig.RequiresMountsFor = [
            state
            pgData
          ];
          systemd.services.postgresql.unitConfig.RequiresMountsFor = [ pgData ];
          systemd.services.bookorbit-read-aloud-worker = {
            description = "BookOrbit read-aloud worker";
            wantedBy = [ "multi-user.target" ];
            wants = [ "network-online.target" ];
            after = [
              "network-online.target"
            ];
            unitConfig.RequiresMountsFor = [
              state
              books
              cache
            ];
            path = [ pkgs.ffmpeg ];
            environment = {
              APP_VERSION = config.services.bookorbit.package.version;
              PORT = "8787";
              READ_ALOUD_WORKER_HOST = "127.0.0.1";
              READ_ALOUD_LIBRARY_ROOTS = books;
              READ_ALOUD_WORK_ROOT = "${state}/read-aloud/jobs";
              READ_ALOUD_TMP_DIR = "${cache}/tmp";
              READ_ALOUD_CTC_DEVICE = "cpu";
              XDG_DATA_HOME = cache;
              HOME = cache;
              TMPDIR = "${cache}/tmp";
            };
            serviceConfig = {
              ExecStart = lib.getExe' config.services.bookorbit.package "bookorbit-read-aloud-worker";
              EnvironmentFile = config.age.secrets.bookorbit-worker-env.path;
              User = "bookorbit";
              Group = "bookorbit";
              # Create paths before sandbox mounts, including on first activation.
              StateDirectory = "bookorbit/read-aloud/jobs";
              StateDirectoryMode = "0700";
              CacheDirectory = "bookorbit-read-aloud-worker";
              CacheDirectoryMode = "0700";
              Restart = "on-failure";
              RestartSec = 5;
              CPUQuota = "200%";
              Nice = 10;
              UMask = "0077";
              ProtectSystem = "strict";
              ProtectHome = true;
              PrivateTmp = true;
              PrivateDevices = true;
              NoNewPrivileges = true;
              ReadOnlyPaths = [ books ];
              ReadWritePaths = [
                "${state}/read-aloud/jobs"
                cache
              ];
              InaccessiblePaths = [ pgData ];
            };
          };
          environment.persistence."/persist".directories = [
            {
              directory = state;
              user = "bookorbit";
              group = "bookorbit";
              mode = "0700";
            }
            {
              directory = books;
              user = "bookorbit";
              group = "bookorbit";
              mode = "0750";
            }
            {
              directory = pgData;
              user = "postgres";
              group = "postgres";
              mode = "0700";
            }
            {
              directory = dumps;
              user = "postgres";
              group = "postgres";
              mode = "0700";
            }
          ];
          environment.persistence."/state".directories = [
            {
              directory = cache;
              user = "bookorbit";
              group = "bookorbit";
              mode = "0700";
            }
          ];
          services.postgresqlBackup = {
            enable = true;
            databases = [ "bookorbit" ];
            location = dumps;
            startAt = [ ];
          };
          systemd.services.postgresqlBackup-bookorbit.unitConfig.RequiresMountsFor = [
            dumps
            pgData
          ];
          services.restic.backups.persist.exclude = [ "/persist${pgData}" ];
          # Restic's backupPrepareCommand is a scalar string, not a mergeable hook.
          # Compose at the systemd preStart layer to preserve BookBridge's hook.
          systemd.services.restic-backups-persist.preStart = lib.mkBefore ''
            ${pkgs.systemd}/bin/systemctl start postgresqlBackup-bookorbit.service || exit $?
          '';
          services.nginx = helpers.mkNginxProxy {
            name = "bookorbit";
            inherit domain;
            address = "127.0.0.1";
            port = 3000;
            proxyWebsockets = true;
            location = {
              recommendedProxySettings = true;
              extraConfig = "proxy_request_buffering off;";
            };
            virtualHost.extraConfig = ''
              allow 127.0.0.1;
              allow ::1;
              allow 192.168.69.0/24;
              allow 192.168.178.0/24;
              deny all;
              client_max_body_size 20G;
            '';
          };
        }
      ];
    };
}
