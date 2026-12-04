# Pinned so an unattended clone doesn't trip StrictHostKeyChecking, and so no
# host has to accept-new on first contact. Imported by every machine via the
# import-tree over ./modules in flake.nix.
#
# This is GitHub's ed25519 host key. If GitHub ever rotates it, clones start
# failing with a host key mismatch on every machine at once -- the current
# value is published at https://api.github.com/meta under ssh_keys.
{
  programs.ssh.knownHosts.github = {
    hostNames = [
      "github.com"
      "ssh.github.com"
    ];
    publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";
  };
}
