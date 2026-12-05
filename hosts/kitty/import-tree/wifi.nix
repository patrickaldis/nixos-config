{
  wifi.enable = true;
  networking.wireless.scanOnLowSignal = false;
  # The Hyperoptic router snoops IGMP: it only forwards IPv4 multicast (mDNS
  # on 224.0.0.251 included) to wifi clients that answer its membership
  # queries. The NixOS firewall drops IGMP on INPUT, and rpfilter drops the
  # snooping queries because they come from 0.0.0.0, so kitty never answered.
  # The router then stopped forwarding IPv4 multicast to kitty. AirPlay and
  # Spotify Connect were only discoverable over IPv6 link-local, and phones
  # didn't list kitty.
  networking.firewall.extraCommands = ''
    iptables -t mangle -I nixos-fw-rpfilter 1 -p igmp -j RETURN
    iptables -I nixos-fw 1 -p igmp -j nixos-fw-accept
  '';
  services.avahi = {
    enable = true;
    publish = {
      enable = true;
      addresses = true;
    };
  };
}
