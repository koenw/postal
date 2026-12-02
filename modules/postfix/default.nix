{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.postal.postfix;

  super = config.postal;

  virtual_mailbox_maps = pkgs.writeTextFile {
    name = "mailbox_maps";
    text = (
      concatStringsSep "\n"
      (
        lists.imap1 (i: v: "${v}    lmtp\n")
        (
          lists.flatten
          (catAttrs "addresses" super.mailboxes)
        )
      )
    );
  };

  virtual_alias_maps = pkgs.writeTextFile {
    name = "alias_maps";
    text = (
      concatStringsSep "\n"
      (attrValues (mapAttrs (from: to: "${from}         ${to}\n") super.aliases))
    );
  };

  virtual_mailbox_domains =
    concatStringsSep ", "
    (
      lists.imap1 (i: v: "${v}")
      super.domains
    );

  sender_whitelist =
    (concatStringsSep " OK\n"
      cfg.senderWhitelist)
    + " OK\n";
in {
  config = mkIf cfg.enable {
    services.postfix = {
      enable = true;

      enableSubmission = true;
      enableSubmissions = true;
      submissionOptions = {
        milter_macro_daemon_name = "ORIGINATING";
        smtpd_sasl_auth_enable = "yes";
        smtpd_tls_security_level = "encrypt";
      };
      submissionsOptions = {
        milter_macro_daemon_name = "ORIGINATING";
        smtpd_sasl_auth_enable = "yes";
      };

      settings.main = {
        myhostname = cfg.hostname;

        mynetworks = ["127.0.0.0/8"] ++ cfg.trustedNetworks;

        inet_protocols = ["ipv4" "ipv6"];

        virtual_mailbox_domains = "${virtual_mailbox_domains}";
        virtual_mailbox_maps = "texthash:${virtual_mailbox_maps}";
        virtual_alias_maps = "texthash:${virtual_alias_maps}";

        virtual_transport = "lmtp:unix:/run/dovecot2/lmtp";

        smtpd_tls_chain_files = [
          "/var/lib/acme/${cfg.hostname}/key.pem"
          "/var/lib/acme/${cfg.hostname}/fullchain.pem"
        ];

        smtpd_sasl_type = "dovecot";
        smtpd_sasl_path = "/var/run/dovecot2/auth";
        smtpd_sasl_auth_enable = true;

        message_size_limit = 51200000;

        smtpd_helo_required = true;
        smtpd_helo_restrictions = [
          "permit_mynetworks"
          "permit_sasl_authenticated"
          "reject_invalid_helo_hostname"
          "reject_non_fqdn_helo_hostname"
          "reject_unknown_helo_hostname"
        ];

        smtpd_client_restrictions = [
          "permit_mynetworks"
          "permit_sasl_authenticated"
        ];

        smtpd_relay_restrictions = [
          "permit_mynetworks"
          "permit_sasl_authenticated"
          "reject_unauth_destination"
        ];

        smtpd_recipient_restrictions = [
          "permit_mynetworks"
          "permit_sasl_authenticated"
          "reject_unauth_pipelining"
          "reject_unauth_destination"
          "reject_non_fqdn_recipient"
          "reject_unknown_recipient_domain"
          "reject_unknown_sender_domain"
          "reject_unverified_recipient" # Makes aliases difficult
          "check_policy_service unix:private/policyd-spf"
          "check_client_access texthash:/etc/postfix_sender_whitelist"
          #"reject_rbl_client zen.spamhaus.org"
          #"reject_rhsbl_reverse_client dbl.spamhaus.org"
          #"reject_rhsbl_helo dbl.spamhaus.org"
          #"reject_rhsbl_sender dbl.spamhaus.org"
        ];

        smtpd_sender_restrictions = [
          "reject_unknown_sender_domain"
          "reject_unauthenticated_sender_login_mismatch"
          "reject_known_sender_login_mismatch"
          "permit_mynetworks"
          "permit_sasl_authenticated"
          "reject_unknown_reverse_client_hostname"
          "reject_unknown_client_hostname"
        ];

        # Block clients that speak too early
        smtpd_data_restrictions = "reject_unauth_pipelining";

        smtpd_tls_security_level = "may";
        smtpd_tls_auth_only = true;
        smtpd_tls_mandatory_ciphers = "high";
        smtpd_tls_mandatory_protocols = ">=TLSv1.2";

        smtp_tls_mandatory_ciphers = "high";
        smtp_tls_mandatory_protocols = ">=TLSv1.2";

        smtp_dns_support_level = "dnssec";
        #smtp_tls_security_level = dane

        policyd-spf_time_limit = "300";

        recipient_delimiter = "+";
      };

      #masterConfig."policyd-spf" = {
      settings.master."policyd-spf" = {
        type = "unix";
        privileged = true;
        command = "spawn user=nobody argv=${pkgs.spf-engine}/bin/policyd-spf ${pkgs.spf-engine}/etc/python-policyd-spf/policyd-spf.conf";
      };
    };

    environment.etc."postfix_sender_whitelist".text = sender_whitelist;

    security.acme = mkIf super.acme.enable {
      certs."${cfg.hostname}" = {
        reloadServices = ["postfix.service"];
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

    networking.firewall.allowedTCPPorts = [587 25];

    users.groups."${cfg.milterGroup}".members = [
      "${config.services.postfix.user}"
    ];
  };

  imports = [
    ./opendkim.nix
    ./rspamd.nix
  ];
}
