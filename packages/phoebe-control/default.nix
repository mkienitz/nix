{
  lib,
  writers,
  openssh,
  # Where Phoebe is, and the host that relays its Wake-on-LAN packet.
  host,
  mac,
  wolRelay,
  wolBroadcast,
}:
writers.writePython3Bin "phoebe-control" {
  makeWrapperArgs = [
    "--prefix"
    "PATH"
    ":"
    (lib.makeBinPath [ openssh ])
    "--set"
    "PHOEBE_HOST"
    host
    "--set"
    "PHOEBE_MAC"
    mac
    "--set"
    "PHOEBE_WOL_RELAY"
    wolRelay
    "--set"
    "PHOEBE_WOL_BROADCAST"
    wolBroadcast
  ];
} ./phoebe-control.py
