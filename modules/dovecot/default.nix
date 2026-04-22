{ config, lib, pkgs, ... }:
with lib;
let
  cfg = config.postal.dovecot;

  super = config.postal;

  exporter-config = ''
    service old-stats {
        unix_listener old-stats {
          user = dovecot-exporter
          group = dovecot-exporter
          mode = 0660
        }
        fifo_listener old-stats-mail {
          mode = 0660
          user = ${config.services.dovecot2.user}
          group = ${config.services.dovecot2.group}
        }
        fifo_listener old-stats-user {
          mode = 0660
          user = ${config.services.dovecot2.user}
          group = ${config.services.dovecot2.group}
        }
      }
      plugin {
        old_stats_refresh = 30 secs
        old_stats_track_cmds = yes
      }
  '';

in {
  config = mkIf cfg.enable {
    services.dovecot2 = {
      enable = true;

      enableLmtp = false;
      enableImap = true;
      enablePop3 = false;

      sslServerKey = mkIf super.acme.enable "/var/lib/acme/${cfg.hostname}/key.pem";
      sslServerCert = mkIf super.acme.enable "/var/lib/acme/${cfg.hostname}/fullchain.pem";

      enableDHE = true;

      enablePAM = false;

      mailLocation = "maildir:${cfg.mail_root}/%d/%n";

      mailPlugins.globally.enable = [] ++ (lib.optionals super.prometheus.enable ["old_stats"]);

      extraConfig = ''
        ssl = yes
        disable_plaintext_auth = yes
        auth_mechanisms = plain

        mail_max_userip_connections = 25

        protocols = imap lmtp sieve

        userdb {
          driver = passwd-file
          args = ${cfg.userdb}
        }

        passdb {
          driver = passwd-file
          #args = username_format=%n ${cfg.shadow}
          args = ${cfg.shadow}
        }

        service auth {
          unix_listener /var/run/dovecot2/auth {
            mode = 0660
            user = ${config.services.postfix.user}
            group = ${config.services.postfix.group}
          }
        }

        service lmtp {
          unix_listener lmtp {
            mode = 0660
            user = ${config.services.postfix.user}
            group = ${config.services.postfix.group}
          }
        }

        namespace inbox {
          inbox = yes
          separator = /

          mailbox "Archives" {
            auto = subscribe
            special_use = \Archive
          }
          mailbox Trash {
            auto = no
            special_use = \Trash
          }
          mailbox Drafts {
            auto = subscribe
            special_use = \Drafts
          }
          mailbox Sent {
            auto = subscribe
            special_use = \Sent
          }
          mailbox Spam {
            auto = create
            special_use = \Junk
          }
          mailbox All {
            auto = no
            special_use = \All
          }
        }

        mail_attribute_dict = file:${cfg.mail_root}/%u/dovecot-attributes

        protocol imap {
          mail_plugins = $mail_plugins imap_zlib imap_sieve
          imap_metadata = yes
        }

        protocol lmtp {
          mail_plugins = $mail_plugins sieve
        }

        plugin {
          sieve_plugins = sieve_imapsieve
          sieve_implicit_extensions = +vnd.dovecot.report +imapflags
          sieve = file:${cfg.mail_root}/%u/sieve;active=${cfg.mail_root}/%u/.dovecot.sieve
          sieve_extensions = +vacation +vacation-seconds
          imapsieve_url = "sieve://${cfg.hostname}"
        }

        ${if super.prometheus.enable then exporter-config else ""}
      '';
    };

    environment.systemPackages = with pkgs; [
      dovecot_pigeonhole
    ];

    security.acme = mkIf super.acme.enable {
      certs."${cfg.hostname}" = {
        reloadServices = [ "dovecot2.service" ];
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

    networking.firewall.allowedTCPPorts = [ 993 ];
  };

  imports = [
    ./create_user_maildirs.nix
    ./sync-dovecot-userdb.nix
    ./sieve_examples.nix
  ];
}
