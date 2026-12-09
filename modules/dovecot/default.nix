{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.postal.dovecot;

  super = config.postal;

  exporter-config = {
    "service old-stats" = {
      "unix_listener old-stats" = {
        user = "dovecot-exporter";
        group = "dovecot-exporter";
        mode = 0660;
      };
      "fifo_listener old-stats-mail" = {
        mode = 0660;
        user = "${cfg.user}";
        group = "${cfg.group}";
      };
      "fifo_listener old-stats-user" = {
        mode = 0660;
        user = "${cfg.user}";
        group = "${cfg.group}";
      };
    };
  };
in {
  config = mkIf cfg.enable {
    services.dovecot2 = {
      enable = true;

      settings =
        {
          dovecot_config_version = "2.4.5";
          dovecot_storage_version = "2.3.21";

          mail_driver = "maildir";
          mail_path = "${cfg.mail_root}/%{user|domain}/%{user|username}";

          # If config.services.dovecot2.createMailUser is true (which is the default),
          # the user defined in mail_uid and mail_gid will be automatically created.
          mail_uid = "${cfg.user}";
          mail_gid = "${cfg.group}";
          first_valid_uid = 40;

          ssl = "required";
          ssl_server_key_file = mkIf super.acme.enable "/var/lib/acme/${cfg.hostname}/key.pem";
          ssl_server_cert_file = mkIf super.acme.enable "/var/lib/acme/${cfg.hostname}/fullchain.pem";
          ssl_min_protocol = "TLSv1.3";
          ssl_server_prefer_ciphers = "client";
          ssl_curve_list = "X25519MLKEM768:X25519:X448:secp384r1";
          ssl_cipher_suites = "TLS_AES_256_GCM_SHA384:TLS_CHACHA20_POLY1305_SHA256:TLS_AES_128_GCM_SHA256";

          protocols = {
            lmtp = true;
            imap = true;
            sieve = true;
            pop3 = false;
          };

          auth_allow_cleartext = "no";
          auth_mechanisms = ["plain"];

          mail_max_userip_connections = 25;

          "userdb passwd-file" = {
            driver = "passwd-file";
            passwd_file_path = "${cfg.userdb}";
          };

          "passdb passwd-file" = {
            driver = "passwd-file";
            passwd_file_path = "${cfg.shadow}";
          };

          "service auth" = {
            "unix_listener /var/run/dovecot2/auth" = {
              mode = 0660;
              user = "${config.services.postfix.user}";
              group = "${config.services.postfix.group}";
            };
          };

          "service lmtp" = {
            "unix_listener ltmp" = {
              mode = 0660;
              user = "${config.services.postfix.user}";
              group = "${config.services.postfix.group}";
            };
          };

          "namespace inbox" = {
            inbox = "yes";
            separator = "/";

            "mailbox Archives" = {
              auto = "subscribe";
              special_use = "\\Archive";
            };

            "mailbox Trash" = {
              auto = "subscribe";
              special_use = "\\Trash";
            };

            "mailbox Drafts" = {
              auto = "subscribe";
              special_use = "\\Drafts";
            };

            "mailbox Sent" = {
              auto = "subscribe";
              special_use = "\\Sent";
            };

            "mailbox Spam" = {
              auto = "subscribe";
              special_use = "\\Junk";
            };

            "mailbox All" = {
              auto = "no";
              special_use = "\\All";
            };
          };

          mail_attribute = {
            "dict file" = {
              path = "file:${cfg.mail_root}/%{user}/dovecot-attributes";
            };
          };

          "protocol imap" = {
            mail_plugins = "imap_sieve";
            imap_metadata = "yes";
          };

          "protocol lmtp" = {
            mail_plugins = "sieve";
          };

          "sieve_script personal" = {
            type = "personal";
            path = "${cfg.mail_root}/%{user}/sieve";
            active_path = "${cfg.mail_root}/%{user}/.dovecot.sieve";
          };

          sieve_extensions = ["vacation" "vacation-seconds" "fileinto" "envelope" "variables" "subaddress"];
          sieve_implicit_extensions = ["vnd.dovecot.report"];
          sieve_plugins = ["sieve_imapsieve"];
          imapsieve_url = "sieve://${cfg.hostname}";
        }
        // (lib.optionalAttrs (super.prometheus.enable) exporter-config);

      enablePAM = false;
    };

    environment.systemPackages = with pkgs; [
      dovecot_pigeonhole
    ];

    security.acme = mkIf super.acme.enable {
      certs."${cfg.hostname}" = {
        reloadServices = ["dovecot2.service"];
        email = super.acme.email;
        webroot = config.services.nginx.virtualHosts."${cfg.hostname}".acmeRoot;
      };
    };

    services.nginx = mkIf super.acme.enable {
      enable = true;
      virtualHosts = {
        "${cfg.hostname}" = {
          enableACME = true;
          root = "/var/empty";
        };
      };
    };

    networking.firewall.allowedTCPPorts = [993];
  };

  imports = [
    ./create_user_maildirs.nix
    ./sync-dovecot-userdb.nix
    ./sieve_examples.nix
  ];
}
