{ pkgs, lib, config, ... }:
with lib;
let
  cfg = config.postal.dovecot;
  super = config.postal;
  create-user-maildirs = pkgs.writeScriptBin "create-user-maildirs"
      ''
      #!${pkgs.python3}/bin/python3

      import argparse
      import os, sys
      import pwd, grp
      from pathlib import Path


      mailboxes = {
      ${(concatStringsSep ", " (
        map (mailbox:
          ("'" + (concatStrings
                  (attrVals ["user"] mailbox)) +
          "': " + "[" +
            (concatStringsSep ", "
              (map
                (address: "'${address}'")
                (flatten (attrVals ["addresses"]  mailbox))
              )
            ) +
          "],"
        )) super.mailboxes
      ))}
      }
      domains = [ ${(concatStringsSep ", " (
        (map
          (x: "'${x}'")
        super.domains)
      )
      )}]

      dovecot_uid = pwd.getpwnam('${config.services.dovecot2.user}').pw_uid
      dovecot_gid = grp.getgrnam('${config.services.dovecot2.group}').gr_gid


      def create_maildirs(mailboxes: dict[str, list[str]], output_file: str):
        for domain in domains:
          root = Path(args.maildir_root)
          os.makedirs(root / domain, mode=0o771, exist_ok=True)
          os.chown(root / domain, dovecot_uid, dovecot_gid)

        for username, emails in mailboxes.items():
          try:
            user = pwd.getpwnam(username)
          except KeyError:
            print(f"User {username} not found in system passwd, skipping...",
              file=sys.stderr)
            continue

          uid = user.pw_uid
          gid = grp.getgrnam(username).gr_gid

          # The directory mail is stored
          #os.makedirs(root / domain / username, mode=0o700, exist_ok=True)
          #os.chown(root / domain / username, uid, gid)

          for email in emails:
            if not os.path.islink(root / email):
              # This directory will be used to store sieve scripts
              os.symlink(root / username, root / email)

            user, domain = email.split("@")
            # This directory will be used to store mail
            os.makedirs(root / domain / user, mode=0o700, exist_ok=True)
            os.chown(root / domain / user, uid, gid)



      if __name__ == '__main__':
        parser = argparse.ArgumentParser(prog="create-user-maildir")
        parser.add_argument('--maildir-root', required=True)
        args = parser.parse_args()

        os.makedirs(args.maildir_root, mode=0o771, exist_ok=True)
        os.chown(args.maildir_root, dovecot_uid, dovecot_gid)

        create_maildirs(mailboxes, args.maildir_root)
      '';
in {
    systemd.services.create-user-maildirs = {
      enable = true;
      wantedBy = ["multi-user.target" "sysinit-reactivation.target"];
      serviceConfig = {
        Type = "oneshot";
        User = "root";
        ExecStart = "${create-user-maildirs}/bin/create-user-maildirs --maildir-root ${cfg.mail_root}";
      };
    };
}
