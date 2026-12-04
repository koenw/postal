{
  self,
  pkgs,
}:
pkgs.testers.runNixOSTest {
  name = "Postfix basic test";

  node.pkgsReadOnly = false;

  nodes.server_2605 = {
    config,
    pkgs,
    ...
  }: {
    imports = [
      self.nixosModules.postal
    ];
    networking = {
      hostName = "server_2605";
      domain = "example.com";
    };

    postal = {
      enable = true;
      postfix.hostname = "smtp.postfix.basictest";
    };

    system.stateVersion = "26.05";
  };

  nodes.server = {
    config,
    pkgs,
    ...
  }: {
    imports = [
      self.nixosModules.postal
    ];
    networking = {
      hostName = "server";
      domain = "example.com";
    };

    postal = {
      enable = true;
      postfix.hostname = "smtp.postfix.basictest";
    };

    system.stateVersion = "26.11";
  };

  nodes.client = {
    config,
    pkgs,
    ...
  }: {
    imports = [
    ];

    environment.systemPackages = with pkgs; [
      netcat
    ];

    system.stateVersion = "26.05";
  };

  testScript = ''
    server.wait_for_unit("default.target")
    server_2605.wait_for_unit("default.target")
    client.wait_for_unit("default.target")
    client.succeed("nc -w 1 server 25 |head -n1 |grep -qe '^220 smtp.postfix.basictest ESMTP Postfix'")
    client.succeed("nc -w 1 server_2605 25 |head -n1 |grep -qe '^220 smtp.postfix.basictest ESMTP Postfix'")
  '';
}
