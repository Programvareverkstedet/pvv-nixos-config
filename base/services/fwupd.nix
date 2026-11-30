{ config, lib, ... }:
let
  cfg = config.services.fwupd;
in
{
  services.fwupd.enable = !config.services.qemuGuest.enable;

  systemd.services.fwupd-refresh = lib.mkIf cfg.enable {
    serviceConfig.Slice = "system-maintenance.slice";
  };
}
