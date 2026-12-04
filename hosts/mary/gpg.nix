# Puts the Obsidian signing key (ACE9 D7B3 7335 D896 D456  2542 9181 FAA6
# F949 445A) into patrick's keyring, and signs commits with it in repos under
# ~/Work only — elsewhere git has no signing key and does not sign.
#
# Public half: committed as ./gpg/<fpr>.asc and imported declaratively by
# home-manager with ultimate trust.
#
# Secret half: travels in the install payload like the SSH keys, as
# secrets/payload/mary/gpg-secret-key.age, and is imported once, on the first
# activation after install, by age.initUser; the payload is deleted right
# after. It is never in the repo or the store in plaintext, and stays
# passphrase-protected inside the keyring. Create the payload file with:
#
#   gpg --export-secret-keys --armor ACE9D7B37335D896D45625429181FAA6F949445A \
#     | nix shell nixpkgs#age -c age -R <recipients> \
#         -o secrets/payload/mary/gpg-secret-key.age
#
# Passphrase: kept in the password field of the 1Password item `opItem` below
# (found by name in any vault) and handed to gpg-agent by
# ./gpg/pinentry-1password.py, so unlocking the key takes a fingerprint touch
# (1Password's "Unlock using system authentication" -> polkit -> fprintd).
# Falls back to pinentry-gnome3 whenever 1Password can't answer.
{ config, pkgs, ... }:
let
  user = "patrick";
  home = "/home/${user}";
  gpg = "${pkgs.gnupg}/bin/gpg";
  gpgconf = "${pkgs.gnupg}/bin/gpgconf";
  asUser = "${pkgs.util-linux}/bin/runuser -u ${user} -- ${pkgs.coreutils}/bin/env HOME=${home}";

  # 1Password item whose password field holds the key's passphrase.
  opItem = "Work GPG";

  pinentry-1password = pkgs.writeScriptBin "pinentry-1password" ''
    #!${pkgs.python3}/bin/python3
    # setgid wrapper from programs._1password; needed for app integration.
    OP = "/run/wrappers/bin/op"
    OP_ITEM = ${builtins.toJSON opItem}
    # Primary [SC] and encryption subkey [E] of ACE9...445A.
    KEYGRIPS = {
        "1A8B7E9ED52335886E54A7C6BD919FFF84D7D6CE",
        "339775190823A9AE926D937EFEB6C245FD5F0E17",
    }
    FALLBACK = "${pkgs.pinentry-gnome3}/bin/pinentry-gnome3"
    ${builtins.readFile ./gpg/pinentry-1password.py}
  '';
in
{
  home-manager.users.${user} = {
    programs.gpg = {
      enable = true;
      # Mutable so the secret key imported below (and anything added by hand)
      # survives home-manager activations.
      mutableKeys = true;
      mutableTrust = true;
      publicKeys = [
        {
          source = ./gpg/ACE9D7B37335D896D45625429181FAA6F949445A.asc;
          trust = "ultimate";
        }
      ];
    };

    programs.git = {
      # No signing key and no signing outside of ~/Work; the work key is
      # switched on per-repo by the includeIf below. format/signer are still
      # set globally so gpg.program points at this gnupg.
      signing = {
        format = "openpgp";
        signByDefault = false;
      };

      # A trailing slash makes git append `**`, so this covers every repo
      # anywhere under ~/Work.
      includes = [
        {
          condition = "gitdir:~/Work/";
          contents = {
            user.signingKey = "ACE9D7B37335D896D45625429181FAA6F949445A";
            commit.gpgSign = true;
            tag.gpgSign = true;
          };
        }
      ];
    };

    # `op read` only works while the desktop app is running.
    wayland.windowManager.sway.config.startup = [
      { command = "${config.programs._1password-gui.package}/bin/1password --silent"; }
    ];

    services.gpg-agent = {
      enable = true;
      pinentry.package = pinentry-1password;
      defaultCacheTtl = 3600;
      maxCacheTtl = 7200;
    };
  };

  age.initUser = pl: /* sh */ ''
    if [ -f ${pl}/gpg-secret-key ]; then
      install -d -m 700 -o ${user} -g users ${home}/.gnupg
      # --batch imports the key still protected by its passphrase, so no
      # pinentry is needed here.
      ${asUser} ${gpg} --batch --import < ${pl}/gpg-secret-key
      # The import auto-starts an agent; don't leave it running (under
      # nixos-install it would keep the chroot busy).
      ${asUser} ${gpgconf} --kill gpg-agent
    fi
  '';
}
