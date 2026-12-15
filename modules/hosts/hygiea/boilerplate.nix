{
  flake.hosts.hygiea = {
    class = "nixos";
    system = "aarch64-linux";
    address = "192.168.69.101";
    hostPubkey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERuCQLB+iYaaZ7IIXkV1m014orlGAWF+NJqLkteTc9";
  };
}
