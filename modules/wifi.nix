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
        # WPA2 only. The passphrase comes from the ext_password backend, which
        # wpa_supplicant consults only at connect time, but WPA3/SAE (H2E)
        # needs a password element derived when the config is loaded. Every SAE
        # attempt fails with "SAE: Could not find PT for group 19", the AP gets
        # ignore-listed, and the WPA2 fallback block never gets a turn, so a
        # mixed WPA2/WPA3 router such as the Hyperoptic one is unjoinable.
        authProtocols = [
          "WPA-PSK"
          "FT-PSK"
        ];
      });
      # With no SAE above, the fallback would only duplicate each network block.
      fallbackToWPA2 = false;
    };
  };
}
