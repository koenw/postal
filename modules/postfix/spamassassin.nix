{ config, lib, pkgs, ... }:
with lib;
let
  cfg = config.postal.spamAssassin;
in {
  config = mkIf cfg.enable {
    services.spamassassin = {
      enable = true;
    };

    services.postfix.masterConfig."spamassassin" = {
      type = "unix";
      privileged = false;
      command = "pipe user=spamd argv=${pkgs.spamassassin}/bin/spamc -f -e ${pkgs.postfix}/bin/sendmail -oi -f $${sender} $${recipient}";
    };
  };
}
