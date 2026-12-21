{ lib, values, ... }:
{
  services.fail2ban = {
    enable = lib.mkDefault true;

    maxretry = 5;

    # Ignoring NTNU IPs here, unlikely to be malicious most of the time.
    #
    # Try to keep this list in sync with salt.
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
