{ lib, values, ... }:
{
  services.fail2ban = {
    enable = lib.mkDefault true;

    maxretry = 5;

    ignoreIP =
       values.ntnu.ntnunet.ipv4
    ++ values.ntnu.ntnunet.ipv6
    ++ values.pvv.ipv4
    ++ values.pvv.ipv6;

    bantime-increment = {
      enable = true;
      maxtime = "4w";
    };

    daemonSettings.Definition = {
      logtarget = "SYSTEMD-JOURNAL";
      dbpurgeage = "30d";
    };
  };
}
