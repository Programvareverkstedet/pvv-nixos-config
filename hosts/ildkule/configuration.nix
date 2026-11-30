{
  config,
  fp,
  pkgs,
  lib,
  values,
  ...
}: {
  imports = [
    ./hardware-configuration.nix
    ./disks.nix
    (fp /base)

    ./services/gatus
    ./services/grafana
    ./services/journald-remote.nix
    ./services/loki.nix
    ./services/tuwunel.nix
    ./services/nginx
    ./services/prometheus
    ./services/scrutiny.nix
  ];

  boot.loader.grub.enable = true;
  boot.loader.systemd-boot.enable = lib.mkForce false;
  boot.tmp.cleanOnBoot = true;

  networking.tempAddresses = "disabled";
  systemd.network.networks."30-ens3" = values.openstackNetworkConfig // {
    matchConfig.Name = "ens3";
    address = with values.hosts.ildkule; [ (ipv4 + "/32") (ipv6 + "/64") ];
  };

  services.qemuGuest.enable = true;

  # rwhod can't reach anyone in OpenStack
  services.roowho2.settings.rwhod.enable = false;

  # Don't change (even during upgrades) unless you know what you are doing.
  # See https://search.nixos.org/options?show=system.stateVersion
  system.stateVersion = "23.11";
}
