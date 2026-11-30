{ ... }:
{
  services.fwupd.enable = true;

  systemd.services.fwupd-refresh.serviceConfig.Slice = "system-maintenance.slice";
}
