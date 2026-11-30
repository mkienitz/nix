{
  lib,
  writers,
  openssh,
}:
writers.writePython3Bin "phoebe-control" {
  makeWrapperArgs = [
    "--prefix"
    "PATH"
    ":"
    (lib.makeBinPath [ openssh ])
  ];
} ./phoebe-control.py
