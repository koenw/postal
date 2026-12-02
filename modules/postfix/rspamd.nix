{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.postal.rspamd;
  super = config.postal;
in {
  config = mkIf (super.enable && super.postfix.enable && cfg.enable) {
    services.rspamd = {
      enable = true;
      postfix.enable = true;
    };

    services.postfix.settings.main = {
      smtpd_milters = [
        "unix:/run/rspamd/rspamd-milter.sock"
      ];
      milter_default_action = "accept";
    };
  };
}
