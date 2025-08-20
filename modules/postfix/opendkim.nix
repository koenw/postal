{ config, lib, pkgs, ... }:
with lib;
let
  cfg = config.postal.opendkim;

  super = config.postal;
in {
  config = mkIf cfg.enable {
    services.opendkim = {
      enable = true;
      group = "${super.postfix.milterGroup}";
      domains = "csl:${(concatStringsSep "," super.domains)}";
      selector = cfg.selector;
      configFile = "/etc/opendkim/opendkim.conf";
    };

    services.postfix.config = {
      smtpd_milters = [
        "unix:/run/opendkim/opendkim.sock"
      ];
      non_smtpd_milters = [
        "unix:/run/opendkim/opendkim.sock"
      ];
    };

    environment.etc."opendkim/opendkim.conf".text = ''
      UMask 007
    '';
  };
}
