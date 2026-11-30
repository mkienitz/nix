{ inputs, ... }:
{
  flake.modules.nixos.gonggong =
    { config, ... }:
    {
      age.secrets = {
        gonggong-wg-private-key.rekeyFile = inputs.secrets + "/gonggong-wg-private-key.age";
        gonggong-wg-preshared-key.rekeyFile = inputs.secrets + "/gonggong-wg-preshared-key.age";
      };

      networking.wg-quick.interfaces.wg-home = {
        address = [
          "192.168.69.204/24"
          "fdf8:73b4:d148::204/64"
        ];
        privateKeyFile = config.age.secrets.gonggong-wg-private-key.path;

        # Keep the existing resolver and route only home A/B traffic through the tunnel.
        dns = [ ];
        peers = [
          {
            publicKey = "nDFOZHmEDU4hiSiyYh4vJOpvftmQ12kKh2qYBxMIJwk=";
            presharedKeyFile = config.age.secrets.gonggong-wg-preshared-key.path;
            endpoint = "lm8r7u48lddx8spn.myfritz.net:59067";
            persistentKeepalive = 25;
            allowedIPs = [
              "192.168.69.0/24"
              "192.168.178.0/24"
              "fd1b:2805:7f35::/64"
              "fdf8:73b4:d148::/64"
            ];
          }
        ];
      };
    };
}
