{
  writeShellApplication,
  openssh,
}:
writeShellApplication {
  name = "wake-phoebe";
  runtimeInputs = [ openssh ];
  text = ''
    # Send from iapetus on phoebe's LAN, including when connected over WireGuard.
    exec ssh iapetus wakeonlan -i 192.168.69.255 -p 9 c8:7f:54:0b:ed:c0
  '';
}
