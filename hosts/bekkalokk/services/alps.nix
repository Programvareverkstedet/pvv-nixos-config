{ config, lib, ... }:
let
  cfg = config.services.alps;
in
{
  services.alps = {
    enable = true;
    settings = {
      server.addr = "127.0.0.1:1323";
      smtp.server = "smtps://smtp.pvv.ntnu.no:465";
      provider.imap.server = "imaps://imap.pvv.ntnu.no:993";
    };
  };

  services.nginx.upstreams.alps = lib.mkIf cfg.enable {
    servers."${cfg.settings.server.addr}" = { };
  };

  services.nginx.virtualHosts."alps.pvv.ntnu.no" = lib.mkIf cfg.enable {
    enableACME = true;
    locations."/" = {
      proxyPass = "http://alps";
    };
  };
}
