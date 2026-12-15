{
  flake.hosts.iapetus = {
    class = "nixos";
    address = "192.168.69.100";
    system = "x86_64-linux";
    hostPubkey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIG68RXutaqd1nUsLJU25GJo/GGWiikTiPd/asvSnQ2Gp";
  };
}
