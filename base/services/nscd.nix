{ lib, ... }:
{
  systemd.services.nscd.serviceConfig.ManagedOOMPreference = lib.mkDefault "avoid";
}
