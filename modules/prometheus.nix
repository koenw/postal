{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.postal.prometheus;
  super = config.postal;
in {
  config = mkIf cfg.enable {
    services.prometheus = {
      enable = true;
      exporters = {
        postfix.enable = true;
        dovecot = {
          enable = true;
          socketPath = "/var/run/dovecot2/old-stats";
        };
        node.enable = true;
      };
      globalConfig.scrape_interval = "10s";
      scrapeConfigs = [
        {
          job_name = "postfix";
          static_configs = [
            {
              targets = ["localhost:${toString config.services.prometheus.exporters.postfix.port}"];
            }
          ];
        }
        {
          job_name = "dovecot";
          static_configs = [
            {
              targets = ["localhost:${toString config.services.prometheus.exporters.dovecot.port}"];
            }
          ];
        }
        {
          job_name = "node";
          static_configs = [
            {
              targets = ["localhost:${toString config.services.prometheus.exporters.node.port}"];
            }
          ];
        }
      ];
    };
  };
}
