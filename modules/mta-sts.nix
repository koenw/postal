{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.postal.mta-sts;
  super = config.postal;
in {
  config = mkIf cfg.enable {
    services.nginx = {
      enable = true;
      virtualHosts = listToAttrs (map (domain: {
          "name" = "mta-sts.${domain}";
          value = {
            addSSL = true;
            enableACME = true;
            root = "/etc/www/mta-sts/${domain}";
          };
        })
        super.postfix.domains);
    };

    networking.firewall.allowedTCPPorts = [443];

    environment.etc = listToAttrs (map (domain: {
        name = "www/mta-sts/${domain}/.well-known/mta-sts.txt";
        value = {
          text = ''
            version: STSv1
            mode: enforce
            max_age: 31004
            mx: ${super.postfix.hostname}
          '';
          mode = "0444";
        };
      })
      super.postfix.domains);
  };
}
