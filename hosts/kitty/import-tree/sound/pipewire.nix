{
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
    systemWide = true;
    # WirePlumber brings up an output it has no saved volume for at 0.064
    # linear (0.40 in wpctl, about -24 dB). kitty is a headless speaker box
    # whose level is set by the AirPlay/Spotify sender, so start at full.
    wireplumber.extraConfig."10-default-volume"."wireplumber.settings" = {
      "device.routes.default-sink-volume" = 1.0;
    };
  };
}
