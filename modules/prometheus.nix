{ config, lib, pkgs, ... }:
with lib;
let
  cfg = config.postal.prometheus;
  super = config.postal;
in {
  config = mkIf cfg.enable {
    services.prometheus.exporters = {
      postfix.enable = true;
      dovecot.enable = true;
      rspamd.enable = true;
    };

    services.prometheus.enable = true;
  };
}
