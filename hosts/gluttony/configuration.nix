{
  fp,
  values,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ./services/bluemap.nix
    (fp /base)
  ];

  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  boot.loader = {
    systemd-boot.enable = false; # no uefi support on this device
    grub.device = "/dev/sda";
    grub.enable = true;
  };
  boot.tmp.cleanOnBoot = true;

  networking.tempAddresses = "disabled";
  systemd.network.networks."30-ens3" = values.openstackNetworkConfig // {
    matchConfig.Name = "ens3";
    address = with values.hosts.gluttony; [
      (ipv4 + "/32")
      (ipv6 + "/64")
    ];
  };

  services.qemuGuest.enable = true;

  # rwhod can't reach anyone in OpenStack
  services.roowho2.settings.rwhod.enable = false;

  # Don't change (even during upgrades) unless you know what you are doing.
  # See https://search.nixos.org/options?show=system.stateVersion
  system.stateVersion = "25.11";
}
