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
        "redis.conf".text = mkIf cfg.enableBayesianClassifier ''
          servers = "${config.services.redis.servers.rspamd.unixSocket}";
        '';
        "classifier-bayes.conf".text = mkIf cfg.enableBayesianClassifier ''
          backend = "redis";
          autolearn = true;
        '';
      };
    };

    services.redis.servers.rspamd = mkIf cfg.enableBayesianClassifier {
      enable = true;
      # Disable TCP listener
      port = 0;
      user = config.services.rspamd.user;
    };

    services.postfix.settings.main = {
      milter_default_action = "accept";
      milter_protocol = 6;
    };
  };
}
