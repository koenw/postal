{
  self,
  pkgs,
}:
pkgs.testers.runNixOSTest {
  name = "Postal basic test";

  node.pkgsReadOnly = false;

  nodes.example = {
    config,
    pkgs,
    ...
  }: {
    imports = [
      self.nixosModules.postal
    ];

    system.stateVersion = "26.05";
  };

  testScript = "";
}
