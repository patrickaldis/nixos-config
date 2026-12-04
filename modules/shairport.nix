{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.shairport;
in
{
  options.shairport = {
    enable = lib.mkEnableOption "an AirPlay 2 receiver (shairport-sync) playing through PipeWire";
    name = lib.mkOption {
      type = lib.types.str;
      default = config.networking.hostName;
      defaultText = lib.literalExpression "config.networking.hostName";
      description = "Name the receiver advertises to AirPlay clients.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.shairport-sync = {
      enable = true;
      arguments = "-a ${lib.escapeShellArg cfg.name}";
      package = pkgs.shairport-sync-airplay2;
      openFirewall = true;
      settings = {
        diagnostics = {
          log_verbosity = 1;
        };
        general = {
          output_backend = "pipewire";
        };
      };
    };
    security.rtkit.enable = true;
    users.users.shairport.extraGroups = [ "pipewire" ];
  };
}
