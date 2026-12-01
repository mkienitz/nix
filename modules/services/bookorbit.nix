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
      fileSecretsPackage = pkgs.symlinkJoin {
        name = "bookorbit-${pkgs.bookorbit.version}-file-secrets";
        inherit (pkgs.bookorbit) version meta;
        paths = [ pkgs.bookorbit ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          for executable in bookorbit bookorbit-migrate bookorbit-read-aloud-worker; do
            wrapProgram "$out/bin/$executable" \
              --prefix PATH : ${lib.makeBinPath [ pkgs.coreutils ]} \
              --run '. ${pkgs.bookorbit.src}/server/file-env.sh; load_file_env || exit 1'
          done
        '';
      };

    in
    {
      imports = [ inputs.self.modules.nixos.acme-maxkienitz-com ];
      config = lib.mkMerge [
        (helpers.mkAcmeCert domain)
        (helpers.mkAcmeStatePersistence domain)
        {
          age.secrets =
            lib.genAttrs
              [
                "bookorbit-jwt-secret"
                "bookorbit-setup-bootstrap-token"
                "bookorbit-worker-token"
              ]
              (_: {
                owner = config.services.bookorbit.user;
                group = config.services.bookorbit.group;
                mode = "0400";
                generator.script = { pkgs, ... }: "${pkgs.openssl}/bin/openssl rand -hex 32";
              });
          services.bookorbit = {
            enable = true;
            package = fileSecretsPackage;
            environment = {
              JWT_SECRET_FILE = config.age.secrets.bookorbit-jwt-secret.path;
              SETUP_BOOTSTRAP_TOKEN_FILE = config.age.secrets.bookorbit-setup-bootstrap-token.path;
              READ_ALOUD_WORKER_TOKEN_FILE = config.age.secrets.bookorbit-worker-token.path;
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
              READ_ALOUD_WORKER_TOKEN_FILE = config.age.secrets.bookorbit-worker-token.path;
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
