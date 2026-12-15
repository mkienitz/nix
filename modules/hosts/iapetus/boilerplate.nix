{
  flake.hosts.iapetus = {
    class = "nixos";
    system = "x86_64-linux";
    address = "192.168.69.100";
    hostPubkey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIG68RXutaqd1nUsLJU25GJo/GGWiikTiPd/asvSnQ2Gp";
  };
}
