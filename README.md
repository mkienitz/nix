# nix

> 🚧 **always WIP** - nix is a rabbit hole and continuously evolving 🔨

My NixOS, nix-darwin and home-manager config for all my machines.

It's a [flake-parts](https://flake.parts)-based flake currently set up in the
[dendritic pattern](https://github.com/mightyiam/dendritic). This means that `.nix` files (=*features*)
under `modules/` gets auto-imported by
[`vic/import-tree`](https://github.com/vic/import-tree).

## My current Hosts

| Host       | Platform         | Kind   | Role                                                                   |
| ---------- | ---------------- | ------ | ---------------------------------------------------------------------- |
| `io`       | `aarch64-darwin` | darwin | M1 MBP, main machine                                                   |
| `phoebe`   | `x86_64-linux`   | linux  | Remote workstation                                                     |
| `iapetus`  | `x86_64-linux`   | linux  | N100, main home server (Paperless, Home Assistant, coffee-vault, ...)  |
| `gonggong` | `aarch64-linux`  | linux  | Hetzner VServer, public server                                         |
| `hygiea`   | `aarch64-linux`  | linux  | Raspberry Pi 4                                                         |

## Phoebe control

The `wake-phoebe` feature (`modules/features/wake-phoebe.nix`) installs
`phoebe-control` on the workstation, arms Wake-on-LAN on Phoebe and puts
`wakeonlan` on Iapetus, the relay:

- `phoebe-control wake` sends the Wake-on-LAN packet through Iapetus.
- `phoebe-control poweroff` runs `systemctl poweroff` over initrd SSH (port 4)
  or normal NixOS SSH (port 22). It only reports Windows 11 or an apparently
  offline machine; an online machine with an unknown OS is left alone.
- `phoebe-control start windows` wakes Phoebe if needed, waits for initrd or normal
  SSH, and runs `switch-to-windows`. It leaves an already detected Windows boot alone.
- `phoebe-control start linux` wakes Phoebe if needed, opens the interactive LUKS
  unlock prompt in initrd, and waits for normal SSH to confirm the unlock. If
  NixOS is already unlocked or Windows is running, it only reports that state.
- `phoebe-control status` reports its best guess of the current boot stage,
  naming NixOS or Windows 11 explicitly, or stating that the OS is undetermined.

Detection probes Phoebe's registered address: SSH port 22 suggests unlocked NixOS, port 4
suggests initrd, and a live NetBIOS response naming `PHOEBE-WIN` identifies Windows.
If NetBIOS (UDP 137) is blocked, SMB port 445 is a weaker Windows signal. Remote
Desktop is not required. TCP refusals indicate an online machine with an unknown
stage; no replies suggest offline, but can also mean booting or filtered traffic.
Cached DNS names are not used to identify the running OS.

The boot wait defaults to 180 seconds, configurable with `PHOEBE_BOOT_TIMEOUT`.
SSH commands have a separate 60-second timeout, including authentication, except
the interactive LUKS prompt, which defaults to 300 seconds and can be changed with
`PHOEBE_UNLOCK_TIMEOUT`. Linux unlock requires a terminal and gets a fresh boot
wait afterward for normal SSH to become available. A successful Windows boot
request confirms the command returned successfully, not
that Windows has finished starting. Probes require LAN or VPN access to Phoebe.

Run the mocked regression checks with
`python3 -B packages/phoebe-control/tests.py`.

## Login gate

`modules/services/authelia.nix` runs Authelia on `gonggong` at
`auth.maxkienitz.com`. A vhost is put behind the login by importing
`inputs.self.factory.autheliaGuard { domain = ...; }`; its nginx then asks
Authelia over the tailnet before passing a request on. Set up once:

1. Hash a password: `nix run nixpkgs#authelia -- crypto hash generate argon2`.
2. `agenix edit secrets/authelia-users.age` with:
   ```yaml
   users:
     max:
       displayname: Max
       email: contact@maxkienitz.com
       password: "<hash>"
   ```
3. `agenix generate && agenix rekey -a` for the random Authelia secrets, and
   add the new files to git.
4. To add a passkey, sign in and open the settings at `auth.maxkienitz.com/settings`.
   The one-time code is in `/var/lib/authelia-main/notification.txt` on
   `gonggong`.

## Tailnet

`modules/features/tailnet.nix` runs Headscale on `gonggong` at
`hs.maxkienitz.com`. Hosts get MagicDNS names under `ts.maxkienitz.com`.
Settings and the access policy are declared in Nix. The policy is read from
a file, so the CLI cannot change it. A few things live only in Headscale's
database and are set up by hand once:

1. The `hs.maxkienitz.com` DNS record must be **DNS only** in Cloudflare.
   Headscale does not work behind the Cloudflare proxy.
2. Create the user: `headscale users create max`.
3. Create a key for the servers, valid for a year:
   `headscale preauthkeys create --reusable --tags tag:server --expiration 8760h`.
   Tagged nodes belong to the tag, not a user, so no `--user`. Store it with
   `agenix edit secrets/tailnet-preauth-key.age`, then run `agenix rekey -a`.
   The key only matters when a host first joins; after it expires, existing
   nodes keep working.
4. Join `io` by hand, since nix-darwin cannot pass a key:
   `sudo tailscale up --login-server=https://hs.maxkienitz.com --accept-routes`,
   then on `gonggong` run `headscale auth register --user max --auth-id <ID>`
   with the auth ID it prints.

Every NixOS host joins on its own as a `tag:server` node. `iapetus` advertises
both LAN subnets (home and Second Home Network), and the policy approves them.
SSH targets and remote builders use `<host>.ts.maxkienitz.com`.
`gonggong-public` reaches gonggong by its public IP when the tailnet is down.

## Packaging Python helpers

Use `pkgs.writers.writePython3` for a helper referenced by its executable path,
and `pkgs.writers.writePython3Bin` for a command installed into `bin/`. Pass the
Python source path directly; these helpers supply the interpreter and run Flake8
at build time. Keep those checks enabled. Declare Python dependencies with
`libraries` and external commands with `makeWrapperArgs` and `lib.makeBinPath`.
Source-only regression tests can still run directly with `python3 -B`.

## Projects this builds on

- [flake-parts](https://flake.parts) - for modular flake outputs
- [dendritic](https://github.com/mightyiam/dendritic), the file-as-module pattern this repo follows
- [home-manager](https://github.com/nix-community/home-manager) for user-level config
- [nix-darwin](https://github.com/lnl7/nix-darwin) - nix for  macOS
- [agenix](https://github.com/ryantm/agenix) + [agenix-rekey](https://github.com/oddlama/agenix-rekey) for age-encrypted secrets
- [disko](https://github.com/nix-community/disko) for declarative disk layout
- [impermanence](https://github.com/nix-community/impermanence) makes junk ephemeral
- [lanzaboote](https://github.com/nix-community/lanzaboote) for easy secure boot
- [mvim](https://github.com/mkienitz/mvim) - my custom neovim config
