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
      locals = {
        "milter_headers.conf".text = ''
          skip_local = false;
        '';
      };
    };

    services.postfix.settings.main = {
      milter_default_action = "accept";
      milter_protocol = 6;
    };
  };
}
