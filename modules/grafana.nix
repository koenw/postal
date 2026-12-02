{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.postal.grafana;
  super = config.postal;
in {
  config = mkIf cfg.enable {
    postal.prometheus.enable = true;

    services.grafana = {
      enable = true;
      settings = {
        server = {
          http_port = 2342;
          http_addr = "127.0.0.1";
          domain = cfg.domain;
          serve_from_sub_path = false;
          root_url = "https://${cfg.domain}/";
          enable_gzip = true;
        };
        security.secret_key = cfg.secret_key;
        auth = {
          "anonymous.enabled" = false;
          "anonymous.org_name" = "anonymous";
        };
      };
      provision.datasources.settings.datasources = [
        {
          name = "prometheus";
          editable = false;
          type = "prometheus";
          url = "http://localhost:${toString config.services.prometheus.port}/";
        }
      ];
    };

    networking.firewall = {
      allowedTCPPorts = [80 443];
    };

    services.nginx = {
      enable = true;
      recommendedProxySettings = true;
      recommendedTlsSettings = true;
      virtualHosts."${cfg.domain}" = {
        addSSL = true;
        enableACME = true;
        locations."/" = {
          proxyPass = "http://${toString config.services.grafana.settings.server.http_addr}:${toString config.services.grafana.settings.server.http_port}/";
          proxyWebsockets = true;
        };
      };
    };
  };
}
