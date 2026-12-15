{
  # askpass.py prompts through pinentry-mac.
  flake.modules.darwin.ssh.homebrew.brews = [ "pinentry-mac" ];

  # SSH client for machines that only use an agent forwarded from elsewhere
  # (ForwardAgent from the client, or `rex forward ssh-agent`): no keys, no
  # host aliases, no local agent.
  flake.modules.homeManager.ssh-forwarded = {
    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;
    };
    home.persistence."/state".files = [
      "/.ssh/known_hosts"
    ];
  };

  flake.modules.homeManager.ssh =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    let
      # Keep the PIN prompt in the runtime closure, independent of the flake source.
      askpass = pkgs.writers.writePython3 "ssh-askpass" { } ./askpass.py;
      agentDirectory = "${config.home.homeDirectory}/.ssh/agent";
      agentSocket = "${agentDirectory}/socket";
    in
    lib.mkMerge [
      {
        programs.ssh = {
          enableDefaultConfig = false;
          enable = true;
          extraConfig = ''
            IdentityFile ~/.ssh/id_ed25519_sk2
            IdentityFile ~/.ssh/id_ed25519_sk
          '';
          settings = rec {
            "*" = {
              addKeysToAgent = "yes";
              controlMaster = "auto";
              controlPersist = "5m";
              controlPath = "~/.ssh/sockets/%r@%h-%p";
            };
            lxhalle = {
              hostname = "lxhalle.in.tum.de";
              user = "kienitz";
              port = 22;
            };
            gonggong = {
              hostname = "88.99.122.44";
              user = "root";
              port = 22;
            };
            hygiea = {
              hostname = "192.168.69.101";
              user = "root";
              port = 22;
            };
            iapetus = {
              hostname = "192.168.69.100";
              user = "root";
              port = 22;
            };
            phoebe = {
              hostname = "192.168.69.103";
              user = "root";
              port = 22;
            };
            phoebe-max = {
              hostname = "192.168.69.103";
              user = "root";
              port = 22;
              RemoteCommand = "su -l max";
              RequestTTY = "yes";
            };
            sbox1 = {
              hostname = "u368782.your-storagebox.de";
              user = "u368782";
              port = 23;
            };
            sbox1-synology = sbox1 // {
              user = "${sbox1.user}-sub1";
            };
            sbox2 = {
              hostname = "u400140.your-storagebox.de";
              user = "u400140";
              port = 23;
            };
            sbox2-iapetus = sbox2 // {
              user = "${sbox2.user}-sub1";
            };
            "artemis.tum.de" = {
              hostname = "artemis.tum.de";
              user = "git";
              port = 7921;
              identityFile = "~/.ssh/tum_ed25519";
            };
          };
        };
      }
      (lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
        home.persistence = {
          "/state".files = [
            "/.ssh/id_ed25519"
            "/.ssh/id_ed25519.pub"
            "/.ssh/id_ed25519_sk"
            "/.ssh/id_ed25519_sk.pub"
            "/.ssh/id_ed25519_sk2"
            "/.ssh/id_ed25519_sk2.pub"
            "/.ssh/known_hosts"
          ];
          "/state".directories = [
            "/.ssh/sockets"
          ];
        };
      })
      (lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
        launchd.agents.ssh-agent = {
          enable = true;
          config = {
            KeepAlive.SuccessfulExit = false;
            RunAtLoad = true;
            ProgramArguments = [
              (toString (
                pkgs.writeShellScript "setup-ssh-agent-sock" ''
                  set -eu
                  umask 077
                  agent_dir=${lib.escapeShellArg agentDirectory}
                  agent_socket=${lib.escapeShellArg agentSocket}
                  if [ -L "$agent_dir" ]; then
                    echo "Refusing a symlink as the SSH agent directory" >&2
                    exit 1
                  fi
                  ${pkgs.coreutils}/bin/mkdir -p "$agent_dir"
                  ${pkgs.coreutils}/bin/chmod 700 "$agent_dir"

                  # A running agent may have no keys (ssh-add status 1).
                  # Only remove a stale socket, never an active agent's socket.
                  if [ -L "$agent_socket" ]; then
                    echo "Refusing a symlink as the SSH agent socket" >&2
                    exit 1
                  elif [ -S "$agent_socket" ]; then
                    status=0
                    SSH_AUTH_SOCK="$agent_socket" ${pkgs.openssh}/bin/ssh-add -l >/dev/null 2>&1 || status=$?
                    case "$status" in
                      0|1) exit 0 ;;
                      2) ${pkgs.coreutils}/bin/rm -- "$agent_socket" ;;
                      *) exit "$status" ;;
                    esac
                  elif [ -e "$agent_socket" ]; then
                    echo "Refusing to replace a non-socket SSH agent path" >&2
                    exit 1
                  fi

                  # Retain only the preceding run's log; never log PIN prompts.
                  if [ -e "$agent_dir/agent.log" ]; then
                    ${pkgs.coreutils}/bin/mv -f -- "$agent_dir/agent.log" "$agent_dir/agent.log.previous"
                  fi
                  exec ${pkgs.openssh}/bin/ssh-agent -D -a "$agent_socket" > /dev/null 2> "$agent_dir/agent.log"
                ''
              ))
            ];
            EnvironmentVariables = {
              SSH_ASKPASS = toString askpass;
              SSH_ASKPASS_REQUIRE = "force";
            };
          };
        };

        # GUI apps (e.g. Rex) get their environment from launchd, not the shell.
        # Without this they use Apple's agent, which can't sign with sk keys.
        launchd.agents.ssh-auth-sock = {
          enable = true;
          config = {
            RunAtLoad = true;
            ProgramArguments = [
              "/bin/launchctl"
              "setenv"
              "SSH_AUTH_SOCK"
              agentSocket
            ];
          };
        };

        home.sessionVariables = {
          SSH_ASKPASS = toString askpass;
          SSH_ASKPASS_REQUIRE = "force";
          SSH_AUTH_SOCK = agentSocket;
        };
      })
    ];
}
