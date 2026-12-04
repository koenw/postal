{
  description = "Simple NixOS mail server";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/release-26.11";
  };

  outputs = {
    self,
    nixpkgs,
  } @ inputs: let
    devSystems = [
      "x86_64-linux"
      "aarch64-linux"
      "aarch64-darwin"
    ];

    forAllDevSystems = fn:
      nixpkgs.lib.genAttrs devSystems
      (system:
        fn {
          pkgs = import nixpkgs {inherit system;};
        });
  in {
    nixosModules = rec {
      postal = import ./default.nix {};
      default = postal;
    };

    checks = forAllDevSystems ({pkgs}: {
      postal = pkgs.callPackage ./checks/postal.nix {inherit self;};
      postfix = pkgs.callPackage ./checks/postfix.nix {inherit self;};
      dovecot = pkgs.callPackage ./checks/dovecot.nix {inherit self;};
      rspamd = pkgs.callPackage ./checks/rspamd.nix {inherit self;};
      fmt = pkgs.stdenv.mkDerivation {
        name = "fmt-check";
        src = ./.;
        doCheck = true;
        nativeBuildInputs = with pkgs; [
          alejandra
        ];
        checkPhase = ''
          alejandra --check .
        '';
        buildPhase = "touch $out";
      };
    });

    devShells = forAllDevSystems ({pkgs}: {
      default = pkgs.mkShell {
        buildInputs = with pkgs; [
          just
          alejandra
        ];

        shellHook = ''
          cat <<EOF
          $(just -l |sed 's/^Available recipes:/The following `just` recipes are available:/')
          EOF
          user_shell=$(getent passwd "$(whoami)" |cut -d: -f 7)
          exec "$user_shell"
        '';
      };
    });
  };
}
