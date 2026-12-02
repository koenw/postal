{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.postal.acme;
  super = config.postal;
in {
  config = mkIf cfg.enable {
    security.acme = {
      certs."${super.fqdn}" = {
        reloadServices =
          [
          ]
          ++ lib.optionals (super.postfix.enable) ["postfix.service"]
          ++ lib.optionals (super.dovecot.enable) ["dovecot2.service"];
        email = cfg.email;
        webroot = config.services.nginx.virtualHosts."${super.fqdn}".acmeRoot;
      };
    };

    networking.firewall.allowedTCPPorts = [80];

    services.nginx = {
      enable = true;
      virtualHosts = {
        "${super.fqdn}" = {
          enableACME = true;
          root = "/var/empty";
        };
      };
    };
  };
}
