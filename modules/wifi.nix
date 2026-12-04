{
  config,
  lib,
  secrets,
  ...
}:
let
  cfg = config.wifi;
in
{
  options.wifi = {
    enable = lib.mkEnableOption "wpa_supplicant with the shared home networks, keyed from secrets/network/wifi.age";
    networks = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "BTWholeHome-QXR"
        "Patricks iPhone"
        "Hyperoptic Fibre 87F3"
      ];
      description = ''
        SSIDs to join. Each needs a `PSK_<ssid>=<passphrase>` line in
        secrets/network/wifi.age.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    age.secrets.wifi = {
      file = secrets + "/network/wifi.age";
      mode = "0440";
      group = "wpa_supplicant";
    };
    networking.wireless = {
      enable = true;
      secretsFile = config.age.secrets.wifi.path;
      networks = lib.genAttrs cfg.networks (name: {
        pskRaw = "ext:PSK_${name}";
      });
    };
  };
}
