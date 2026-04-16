{ ... }:
{ config, lib, pkgs, ... }:
with lib;
let
  cfg = config.postal;
in {
  config = mkIf cfg.enable {
    environment.etc."postal/flake.nix".source = ./flake.nix.example;
    environment.etc."postal/README.md".source = ./README.md;
    environment.etc."postal/default.nix".source = ./default.nix;

    environment.etc."postal/modules/options.nix".source = ./modules/options.nix;
    environment.etc."postal/modules/acme.nix".source = ./modules/acme.nix;
    environment.etc."postal/modules/autoconfig.nix".source = ./modules/autoconfig.nix;
    environment.etc."postal/modules/mta-sts.nix".source = ./modules/mta-sts.nix;

    environment.etc."postal/modules/postfix/opendmarc.nix".source = ./modules/postfix/opendmarc.nix;
    environment.etc."postal/modules/postfix/rspamd.nix".source = ./modules/postfix/rspamd.nix;
    environment.etc."postal/modules/postfix/spamassassin.nix".source = ./modules/postfix/spamassassin.nix;
    environment.etc."postal/modules/postfix/spf-engine.nix".source = ./modules/postfix/spf-engine.nix;
    environment.etc."postal/modules/postfix/opendkim.nix".source = ./modules/postfix/opendkim.nix;
    environment.etc."postal/modules/postfix/default.nix".source = ./modules/postfix/default.nix;

    environment.etc."postal/modules/dovecot/default.nix".source = ./modules/dovecot/default.nix;
    environment.etc."postal/modules/dovecot/sync-dovecot-userdb.nix".source = ./modules/dovecot/sync-dovecot-userdb.nix;
    environment.etc."postal/modules/dovecot/create_user_maildirs.nix".source = ./modules/dovecot/create_user_maildirs.nix;
    environment.etc."postal/modules/dovecot/sieve_examples.nix".source = ./modules/dovecot/sieve_examples.nix;

    environment.etc."postal/modules/prometheus.nix".source = ./modules/prometheus.nix;
    environment.etc."postal/modules/grafana.nix".source = ./modules/grafana.nix;
  };

  imports = [
    ./modules/options.nix
    ./modules/acme.nix
    ./modules/autoconfig.nix
    ./modules/mta-sts.nix
    ./modules/postfix
    ./modules/dovecot
    ./modules/prometheus.nix
    ./modules/grafana.nix
  ];
}
