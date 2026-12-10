# Options exist in a separate file to make it more convenient to generate
# documentation for them.
{
  config,
  lib,
  ...
}:
with lib; let
  cfg = config.postal;
in {
  options.postal = {
    enable = mkOption {
      type = types.bool;
      default = false;
      description = mdDoc "Enable the postal mail server";
    };

    fqdn = mkOption {
      type = types.str;
      default = strings.concatStrings [config.networking.hostName "." config.networking.domain];
      example = "mail.example.com";
      description = mdDoc "The FQDN";
    };

    aliases = mkOption {
      type = types.attrsOf types.str;
      default = {};
      example = {
        "some_alias@example.com" = "me@example.com";
        "some_other_alias@example.com" = "me@som_other_domain.example.com";
      };
      description = mdDoc "Maps to postfix virtual aliases";
    };

    mailboxes = mkOption {
      type = types.listOf (types.submodule {
        options = {
          user = mkOption {
            type = types.str;
          };
          addresses = mkOption {
            type = types.listOf types.str;
          };
        };
      });
      default = [];
      example = [
        {
          user = "koen";
          addresses = ["me@example.com"];
        }
      ];
    };

    domains = mkOption {
      type = types.listOf types.str;
      default = [];
      example = ["example.com" "another.example"];
      description = "Domains to receive mail for";
    };
  };

  options.postal.acme = {
    enable = mkOption {
      type = types.bool;
      default = config.security.acme.acceptTerms;
      description = mdDoc ''
        Enable ACME integration

        This will enable a nginx server on port 80 to solve the ACME
        challenges and sync the key & certificate with chrony.

        This requires your fqdn to be resolvable by the ACME servers and if
        you're behind a NAT perhaps additionally port-forwarding.

        Default: config.security.acme.acceptTerms
      '';
    };

    email = mkOption {
      default = config.security.acme.defaults.email;
      example = "hello@example.com";
      description = mdDoc ''
        E-mail to use for the NTS ACME certificates
      '';
    };
  };

  options.postal.postfix = {
    enable = mkOption {
      default = config.postal.enable;
      type = types.bool;
      description = mdDoc "Enable the Postfix SMTP Server";
    };

    hostname = mkOption {
      type = types.str;
      default = cfg.fqdn;
      example = "smtp.example.com";
      description = "FQDN for the mail server";
    };

    domains = mkOption {
      type = types.listOf types.str;
      default = cfg.domains;
      example = ["example.com" "another.example"];
      description = "Domains to receive mail for";
    };

    senderWhitelist = mkOption {
      type = types.listOf types.str;
      default = [];
      example = ["1.2.3.4" "smtp.example.net"];
      description = "List of hosts that are always allowed to send mail to us";
    };

    trustedNetworks = mkOption {
      type = types.listOf types.str;
      default = [];
      description = "Hosts to forward mail for without authentication";
    };

    milterGroup = mkOption {
      type = types.str;
      default = "milters";
      description = "System group common to the milters and postfix, used to own the communication sockets.";
    };
  };

  options.postal.opendkim = {
    enable = mkOption {
      type = types.bool;
      default = config.postal.postfix.enable;
      description = "OpenDKIM daemon to check DKIM signatures and sign our own";
    };

    selector = mkOption {
      type = types.str;
      description = "Selector when signing in the opendkim milter";
      default = replaceStrings ["."] ["_"] config.networking.fqdn;
    };
  };

  options.postal.dovecot = {
    enable = mkOption {
      default = config.postal.enable;
      type = types.bool;
      description = mdDoc "Enable the (dovecot) IMAP Server";
    };

    hostname = mkOption {
      type = types.str;
      default = cfg.fqdn;
      example = "imap.example.com";
    };

    userdb = mkOption {
      type = types.str;
      default = "/etc/dovecot/userdb";
      description = "Path to the dovecot userdb. Automatically updated by us.";
    };

    shadow = mkOption {
      type = types.str;
      default = "/etc/dovecot/shadow";
      description = "Path to the dovecot shadow file. Automatically updated by us.";
    };

    mail_root = mkOption {
      type = types.str;
      default = "/srv/mail";
      description = "Path to maildir root";
    };

    user = mkOption {
      type = types.str;
      default = "dovecot2";
    };

    group = mkOption {
      type = types.str;
      default = "dovecot2";
      description = "Group to run dovecot as";
    };
  };

  options.postal.rspamd = {
    enable = mkOption {
      type = types.bool;
      default = config.postal.postfix.enable;
      description = "Enable rspamd integration";
    };
    enableBayesianClassifier = mkOption {
      type = types.bool;
      description = "Enable and configure bayesian classifier using redis";
      default = config.postal.rspamd.enable;
    };
  };

  options.postal.autoconfig = {
    enable = mkOption {
      type = types.bool;
      default = config.postal.enable;
    };
  };

  options.postal.mta-sts = {
    enable = mkOption {
      type = types.bool;
      default = config.postal.enable;
    };
  };

  options.postal.prometheus = {
    enable = mkOption {
      type = types.bool;
      default = false;
      example = true;
      description = "Enable prometheus exporters";
    };
  };

  options.postal.grafana = {
    enable = mkOption {
      type = types.bool;
      default = false;
      example = true;
      description = mdDoc "Enable local grafana instance (with tls + acme)";
    };

    secret_key = mkOption {
      type = types.str;
      default = "SW2YcwTIb9zpOOhoPsMm";
      description = "See https://grafana.com/docs/grafana/latest/setup-grafana/configure-security/configure-database-encryption/#re-encrypt-secrets on how to re-encrypt.";
    };

    domain = mkOption {
      type = types.str;
      default = strings.concatStrings ["grafana" "." cfg.fqdn];
      example = "grafana.mail.example.com";
      description = mdDoc "The domain that grafana will be listening on. This domain should be globally resolvable for ACME and point to us.";
    };
  };
}
