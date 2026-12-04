{
  wifi.enable = true;
  networking.wireless.scanOnLowSignal = false;
  services.avahi = {
    enable = true;
    publish = {
      enable = true;
      addresses = true;
    };
  };
}
