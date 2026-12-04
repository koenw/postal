{
  self,
  pkgs,
}:
pkgs.testers.runNixOSTest {
  name = "Postal basic test";

  node.pkgsReadOnly = false;

  nodes.basic_example = {
    config,
    pkgs,
    ...
  }: {
    imports = [
      self.nixosModules.postal
    ];

    system.stateVersion = "26.11";
  };

  testScript = ''
    basic_example.wait_for_unit("default.target")
  '';
}
