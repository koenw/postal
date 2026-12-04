{
  self,
  pkgs,
}:
pkgs.testers.runNixOSTest {
  name = "Dovecot basic tests";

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
      dovecot.hostname = "imap.dovecot.basictest";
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
      dovecot.hostname = "imap.dovecot.basictest";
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
      openssl
      netcat
    ];

    system.stateVersion = "26.11";
  };

  testScript = ''
    server.wait_for_unit("default.target")
    server.wait_for_unit("dovecot.service")
    server_2605.wait_for_unit("default.target")
    client.wait_for_unit("default.target")
    # client.succeed("openssl s_client -connect server:993 <<< 'Q'")
    client.succeed("nc -w 1 server 993")
    client.succeed("nc -w 1 server_2605 993")
  '';
}
