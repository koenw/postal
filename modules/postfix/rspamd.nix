{ config, lib, pkgs, ... }:
with lib;
let
  cfg = config.postal.rspamd;
in {
  config = mkIf cfg.enable {
    services.rspamd = {
      enable = true;
      postfix.enable = true;
    };

    services.postfix.config = {
      smtpd_milters = [
        "unix:/run/rspamd/rspamd-milter.sock"
      ];
      milter_default_action = "accept";
    };
  };
}
