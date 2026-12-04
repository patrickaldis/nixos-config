{
  pkgs,
  inputs,
  lib,
  config,
  ...
}:
{
  xdg.autostart.enable = true;

  services.udiskie = {
    enable = true;
    tray = "never";
    settings = {
      mountDir = "/mnt";
    };
  };

  home = {
    homeDirectory = "/home/patrick";
    stateVersion = "26.11";

    packages = (
      with pkgs;
      [
        ripgrep
        nurl
        wl-clipboard
        xfce4-power-manager
        teamtype
        dex
        meld
        gamescope

        joplin-desktop
        abcde
        eyed3
        lame
        opencode
        anki-bin
        gnome-online-accounts-gtk
        geary

        zulip

        # vscode
        vesktop
        emacs-pgtk
        spotify
        evince
        loupe
        nautilus
        wdisplays
        signal-desktop
        mailspring
        obs-studio
        libreoffice-fresh
        gnome-calendar
        dbeaver-bin
        github-cli

        broot
        zapzap
      ]
    );
  };
  programs = {
    direnv = {
      enable = true;
      nix-direnv.enable = true;
      silent = true;
    };
    mangohud = {
      enable = true;
    };
    zoxide.enable = true;
    git = {
      enable = true;
      settings = {
        user = {
          name = "Patrick Aldis";
          email = "patricktaldis@gmail.com";
        };
      };
      # Work repos commit under the Obsidian address; ../gpg.nix adds the
      # matching signing key for the same directory.
      includes = [
        {
          condition = "gitdir:~/Work/";
          contents.user.email = "patrick.aldis@obsidian.systems";
        }
      ];
      ignores = [
        ".direnv"
        ".envrc"
        ".nvim.lua"
      ];
    };
    ssh = {
      enable = true;
      enableDefaultConfig = false;
    };
  };

  services.xembed-sni-proxy.enable = true;
}
