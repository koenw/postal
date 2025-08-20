{ ... }:
{ config, lib, pkgs, ... }:
with lib;
let
  cfg = config.postal;
in {
  config = mkIf cfg.enable {
    environment.etc."postal/flake.nix".source = ./flake.nix.example;
    environment.etc."postal/README.md".source = ./README.md;
  };

  imports = [
    ./modules/options.nix
    ./modules/acme.nix
    ./modules/autoconfig.nix
    ./modules/mta-sts.nix
    ./modules/postfix
    ./modules/dovecot
  ];
}
