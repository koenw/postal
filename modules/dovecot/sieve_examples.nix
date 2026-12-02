{
  pkgs,
  lib,
  config,
  ...
}:
with lib; let
  cfg = config.postal.dovecot;
  super = config.postal;
  generate-sieve-examples =
    pkgs.writeScriptBin "generate-sieve-examples"
    ''
      #!${pkgs.python3}/bin/python3

      import argparse
      import os, stat, sys
      import pwd
      from pathlib import Path


      mailboxes = {
      ${(concatStringsSep ", " (
        map (mailbox: (
          "'"
          + (concatStrings
            (attrVals ["user"] mailbox))
          + "': "
          + "["
          + (
            concatStringsSep ", "
            (
              map
              (address: "'${address}'")
              (flatten (attrVals ["addresses"] mailbox))
            )
          )
          + "]"
        ))
        super.mailboxes
      ))}
      }

      examples = {
        "vacation": """
      require [ "vacation", "date", "relational" ];

      if allof (currentdate :value "ge" "date" "2025-08-01", currentdate :value "le" "date" "2025-08-20") {
      vacation :subject "Ik ben op vakantie"
          "Zoals ik zei, ik ben er nu niet :D";
          }
        """
      }


      def generate_sieve_examples(mailboxes: dict[str, list[str]], root):
        for username in mailboxes.keys():
          try:
            user = pwd.getpwnam(username)
          except KeyError:
            print(f"User {username} not found in system passwd, skipping...",
              file=sys.stderr)
            continue

          sieve_dir = Path(root) / Path(username) / Path("sieve")

          os.makedirs(sieve_dir, mode=0o771, exist_ok=True)

          for name, example in examples.items():
            path = sieve_dir / Path(name + ".sieve.example")
            with open(path, "w") as f:
              f.write(example)
              os.chown(path, user.pw_uid, -1)


      if __name__ == '__main__':
        parser = argparse.ArgumentParser(prog="generate-sieve-examples")
        parser.add_argument('--maildir-root', required=True)
        args = parser.parse_args()

        generate_sieve_examples(mailboxes, args.maildir_root)
    '';
in {
  systemd.services.generate-sieve-examples = {
    enable = true;
    wantedBy = ["multi-user.target" "sysinit-reactivation.target"];
    requires = ["create-user-maildirs.service"];
    serviceConfig = {
      Type = "oneshot";
      User = "root";
      ExecStart = "${generate-sieve-examples}/bin/generate-sieve-examples --maildir-root ${cfg.mail_root}";
    };
  };
}
