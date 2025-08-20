{ pkgs, lib, config, ... }:
with lib;
let
  cfg = config.postal.dovecot;
  super = config.postal;
  sync-dovecot-userdb = pkgs.writeScriptBin "sync-dovecot-userdb"
    ''
      #!${pkgs.python3}/bin/python3


      import argparse
      import os, stat
      import pwd, grp, spwd
      import typing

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

      def get_shadow_line(user: str, f: typing.IO) -> str:
        for line in f:
          user_, *rest = line.split(":")
          if user_ == user:
            return line
        raise KeyError


      def set_userdb_perms(dbfile: str | os.PathLike):
        uid = pwd.getpwnam('${config.services.dovecot2.user}').pw_uid
        gid = grp.getgrnam('${config.services.dovecot2.group}').gr_gid
        os.chown(dbfile, uid, gid)
        os.chmod(dbfile, stat.S_IRUSR | stat.S_IRGRP)


      def set_shadow_perms(dbfile: str | os.PathLike):
        gid = grp.getgrnam('${config.services.dovecot2.group}').gr_gid
        os.chown(dbfile, 0, gid)
        os.chmod(dbfile, stat.S_IRUSR | stat.S_IRGRP)


      def generateUserdb(mailboxes: dict[str, list[str]], output_userdb: str | os.PathLike, output_shadow: str | os.PathLike):
        tmp_shadow = open(f"{output_userdb}.tmp", 'w')
        tmp_userdb = open(f"{output_shadow}.tmp", 'w')

        for username, emails in mailboxes.items():
          try:
            user = pwd.getpwnam(username)
          except KeyError:
            print(f"User {username} not found in system passwd, skipping...",
              file=sys.stderr)
            continue

          for email in emails:
            print(f"{email}:x:{user.pw_uid}:{user.pw_gid}:{user.pw_gecos}:{user.pw_dir}:{user.pw_shell}", file=tmp_userdb)
            with open("/etc/shadow", "r") as f:
              _user, *rest = get_shadow_line(username, f).split(":")
              tmp_shadow.write(f"{email}:{':'.join(rest)}")

        set_userdb_perms(tmp_userdb.name)
        set_shadow_perms(tmp_shadow.name)
        os.rename(tmp_userdb.name, output_userdb)
        os.rename(tmp_shadow.name, output_shadow)



      if __name__ == '__main__':
        parser = argparse.ArgumentParser(prog="sync-dovecot-userdb")
        parser.add_argument('--userdb', required=True)
        parser.add_argument('--shadow', required=True)
        args = parser.parse_args()

        generateUserdb(mailboxes, args.userdb, args.shadow)
    '';
in {
    systemd.services.sync-dovecot-userdb = {
      enable = true;
      wantedBy = ["multi-user.target" "sysinit-reactivation.target"];
      serviceConfig = {
        Type = "oneshot";
        User = "root";
        ExecStart = "${sync-dovecot-userdb}/bin/sync-dovecot-userdb --userdb ${cfg.userdb} --shadow ${cfg.shadow}";
      };
    };
}
