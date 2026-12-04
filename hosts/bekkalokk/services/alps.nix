{ config, lib, ... }:
let
  cfg = config.services.alps;
in
{
  services.alps = {
    enable = true;
    settings = let
      imapServer = "imaps://imap.pvv.ntnu.no:993";
    in {
      server = {
        addr = "127.0.0.1:1323";
        trusted_proxies = [
          "127.0.0.1/32"
          "::1/128"
        ];
      };

      smtp.server = "smtps://smtp.pvv.ntnu.no:465";

      provider = {
        type = "multi";
        imap.server = imapServer;
        multi = {
          default_domain = "pvv.ntnu.no";
          default = {
            type = "imap";
            server = imapServer;
          };
        };
      };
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
