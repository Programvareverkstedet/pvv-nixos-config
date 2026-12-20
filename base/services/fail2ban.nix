{ lib, values, ... }:
{
  services.fail2ban = {
    enable = lib.mkDefault true;

    maxretry = 5;

    ignoreIP = [
      values.ntnu.ipv4-space
      values.ntnu.ipv6-space
      values.hosts.ildkule.ipv4
      values.hosts.ildkule.ipv6
    ];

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
