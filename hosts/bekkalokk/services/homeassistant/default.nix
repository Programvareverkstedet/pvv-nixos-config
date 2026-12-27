{ values, ... }:
let
  homer = values.hosts.homer;
in {
  services.nginx.upstreams.homeassistant.servers = {
    "${homer.ipv4}:8123" = { };
    "[${homer.ipv6}]:8123" = { };
  };

  services.nginx.virtualHosts."homeassistant.pvv.ntnu.no" = {
    enableACME = true;

    listen = [
      { addr = "0.0.0.0"; port = 80; }
      { addr = "[::0]"; port = 80; }

      { addr = "0.0.0.0"; port = 443; ssl = true; }
      { addr = "[::0]"; port = 443; ssl = true; }

      { addr = "0.0.0.0"; port = 8123; ssl = true; extraParameters = [ "reuseport" ]; }
      { addr = "[::0]"; port = 8123; ssl = true; extraParameters = [ "reuseport" ]; }
    ];

    locations."/" = {
      proxyPass = "https://homeassistant";
      proxyWebsockets = true;
      extraConfig = ''
        proxy_ssl_verify on;
        proxy_ssl_trusted_certificate ${./homer-selfsigned.crt};
        proxy_ssl_name homer.pvv.ntnu.no;
      '';
    };
  };

  networking.firewall = {
    allowedTCPPorts = [ 8123 ];
    allowedUDPPorts = [ 8123 ];
  };
}
