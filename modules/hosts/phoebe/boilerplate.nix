{
  flake.hosts.phoebe = {
    class = "nixos";
    system = "x86_64-linux";
    address = "192.168.69.103";
    hostPubkey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBivT5T9lDMrIL+hhRNEPr03lsBsgBV5jsELi61FGcIo";
  };
}
