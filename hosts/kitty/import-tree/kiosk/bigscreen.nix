{ pkgs, home-manager, plasma-manager, ... }:
let
  bigscreen = pkgs.kdePackages.plasma-bigscreen;

  # Desktop-entry IDs (basename of the .desktop file) to hide from the
  # Bigscreen app grid. Plasma Bigscreen's launcher reads this list from
  # ~/.config/applications-blacklistrc and filters them out itself, rather
  # than us needing to touch the underlying packages' .desktop files.
  hiddenApplications = [
    "org.kde.ark"
    "org.kde.discover"
    "org.kde.dolphin"
    "org.kde.elisa"
    "org.kde.plasma.emojier"
    "org.kde.gwenview"
    "org.kde.khelpcenter"
    "org.kde.kinfocenter"
    "org.kde.kate"
    "org.kde.konsole"
    "org.kde.kwalletmanager"
    "org.kde.kwrite"
    "cups"
    "org.kde.kmenuedit"
    "nixos-manual"
    "org.kde.okular"
    "org.kde.qrca"
    "org.kde.spectacle"
    "org.kde.plasma-systemmonitor"
    "systemsettings"
    "org.kde.plasma.bigscreen.uvcviewer"
    "org.kde.drkonqi.coredump.gui"
    "org.kde.kdeconnect.app"
    "org.kde.kdeconnect.sms"
    "plasma-bigscreen-swap-session"
  ];
in
{
  imports = [ home-manager.nixosModules.default ];

  home-manager.useGlobalPkgs = true;
  home-manager.useUserPackages = true;

  home-manager.users.tv-session = {
    imports = [ plasma-manager.homeModules.plasma-manager ];
    home.stateVersion = "26.11";
    programs.plasma = {
      enable = true;
      overrideConfig = true;
      powerdevil.AC = {
        powerButtonAction = "shutDown";
        turnOffDisplay.idleTimeout = 60 * 10;
      };
      configFile."applications-blacklistrc"."Applications".blacklist =
        builtins.concatStringsSep "," hiddenApplications;
      configFile."plasmabigscreenrc"."General".pmInhibitionEnabled = false;
    };
  };

  services.displayManager = {
    defaultSession = "plasma-bigscreen-wayland";
    autoLogin = {
      enable = true;
      user = "tv-session";
    };
    gdm = {
      enable = true;
    };
    sessionPackages = [
      bigscreen
    ];
  };

  # sessionPackages only contributes the session's .desktop file, so this is
  # not redundant: plasma-bigscreen-wayland is a /bin/sh script whose line 9 is
  # `. plasma-bigscreen-common-env`. That is a bare filename, so `.` resolves
  # it through $PATH, and the file lives in this package's own bin/. Without
  # the package on the system path the source fails, the session exits in under
  # a second, and GDM silently falls back to its greeter -- which looks exactly
  # like autologin having stopped working.
  environment.systemPackages = [ bigscreen ];

  services.desktopManager.plasma6.enable = true;
  programs.stremio-vpn = {
    enable = true;
    # The kiosk autologs in as tv-session, so that's who runs Stremio.
    user = "tv-session";
  };

  # tv-session user
  users.users.tv-session = {
    isNormalUser = true;
  };

  # Necessary for bigscreen
  networking.networkmanager.enable = true;
  networking.networkmanager.unmanaged = [ "type:wifi" ];
  # wpa_supplicant owns wlo1. If NM ever ends up managing it anyway (on
  # 2026-12-04 a stray /etc/NetworkManager/conf.d/unmanaged.conf overrode the
  # line above), NM's random scan MAC takes the link down every ~7 minutes,
  # with a new DHCP lease each time, and AirPlay/Spotify sessions drop.
  networking.networkmanager.wifi.scanRandMacAddress = false;
  programs.kdeconnect.enable = true;
}
