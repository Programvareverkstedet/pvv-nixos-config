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

    locations."/" = {
      proxyPass = "https://homeassistant";
      proxyWebsockets = true;
    };
  };
}
