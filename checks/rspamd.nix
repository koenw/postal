{
  self,
  pkgs,
}:
pkgs.testers.runNixOSTest {
  name = "rspamd basic tests";

  node.pkgsReadOnly = false;

  nodes.basic_rspamd = {
    config,
    pkgs,
    ...
  }: {
    imports = [
      self.nixosModules.postal
    ];

    system.stateVersion = "26.11";

    networking.hostName = "rspamd";
    networking.domain = "example.com";

    postal.enable = true;
  };

  testScript = ''
    basic_rspamd.wait_for_unit("default.target")
    basic_rspamd.wait_for_unit("rspamd.service")
  '';
}
