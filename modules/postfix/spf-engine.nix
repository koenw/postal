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
    systemd.services."pyspf-milter" = {
      enable = true;
      wantedBy = ["multi-user.target" "postfix.service"];
      after = ["network.target"];
      serviceConfig = {
        Type = "simple";
        PIDFile = "%t/";
      };
    };
  };
}
