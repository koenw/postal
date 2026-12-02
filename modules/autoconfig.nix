{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.postal.autoconfig;
  super = config.postal;
in {
  config = mkIf cfg.enable {
    services.nginx = {
      enable = true;
      virtualHosts = listToAttrs (map (domain: {
          "name" = "autoconfig.${domain}";
          value = {
            addSSL = true;
            enableACME = true;
            root = "/etc/www/autoconfig/${domain}";
          };
        })
        super.postfix.domains);
    };

    networking.firewall.allowedTCPPorts = [443];

    environment.etc = listToAttrs (map (domain: {
        name = "www/autoconfig/${domain}/mail/config-v1.1.xml";
        value = {
          text = ''
            <?xml version="1.0"?>
            <clientConfig version="1.1">
              <emailProvider id="${domain}">
                <domain>${domain}</domain>

                <displayName>${domain}</displayName>

                <incomingServer type="imap">
                  <hostname>${super.dovecot.hostname}</hostname>
                  <socketType>SSL</socketType>
                  <port>993</port>
                  <username>%EMAILADDRESS%</username>
                  <authentication>password-cleartext</authentication>
                </incomingServer>

                <outgoingServer type="smtp">
                  <hostname>${super.postfix.hostname}</hostname>
                  <socketType>STARTTLS</socketType>
                  <port>587</port>
                  <username>%EMAILADDRESS%</username>
                  <authentication>password-cleartext</authentication>
                  <addThisServer>true</addThisServer>
                  <useGlobalPreferredServer>true</useGlobalPreferredServer>
                </outgoingServer>

              </emailProvider>
            </clientConfig>
          '';
          mode = "0444";
        };
      })
      super.postfix.domains);
  };
}
