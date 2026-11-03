{
  writeShellApplication,
  wakeonlan,
}:
writeShellApplication {
  name = "wake-phoebe";
  runtimeInputs = [ wakeonlan ];
  text = ''
    # Send from a machine on phoebe's LAN; the target needs standby power.
    exec wakeonlan -i 192.168.69.255 -p 9 c8:7f:54:0b:ed:c0
  '';
}
