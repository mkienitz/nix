{
  writeShellApplication,
  openssh,
  python3,
}:
writeShellApplication {
  name = "phoebe-control";
  runtimeInputs = [
    openssh
    python3
  ];
  text = ''
    exec python3 ${./phoebe-control.py} "$@"
  '';
}
