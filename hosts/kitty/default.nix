{
  modules = [

    {
      age.init = pl: /* sh */ ''
        install -D -m 600 ${pl}/kitty /etc/ssh/ssh_host_ed25519_key
        install -D -m 644 ${pl}/kitty.pub /etc/ssh/ssh_host_ed25519_key.pub
        install -D -m 600 ${pl}/root_kitty /root/.ssh/id_ed25519
        install -D -m 644 ${pl}/root_kitty.pub /root/.ssh/id_ed25519.pub
      '';
    }

    ({ pkgs, system, ... }: {
      nixpkgs.hostPlatform = system;
      system.stateVersion = "26.05";
      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;

      environment.systemPackages = [ pkgs.git ];
    })

    ({ import-tree, ... }: { imports = [ (import-tree ./import-tree) ]; })
  ];
}
