{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.postal.postfix;

  super = config.postal;
in {
  config = mkIf cfg.enable {
    systemd.services.opendmarc = {
      enable = true;
      wantedBy = ["multi-user.target" "postfix.service"];
      serviceConfig = {
        Type = "forking";
        DynamicUser = true;
        RuntimeDirectory = "opendmarc";
      };
    };

    systemd.sockets.opendmarc = {
      enable = true;
      wantedBy = ["opendmarc.service"];
    };
  };
}
