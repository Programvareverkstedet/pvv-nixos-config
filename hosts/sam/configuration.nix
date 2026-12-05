{ fp, lib, pkgs, values, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ./disks.nix

    (fp /base)
  ];

  nix.settings.trusted-users = [ "@nix-builder-users" ];

  boot.binfmt.emulatedSystems = [
    "aarch64-linux"
    "armv7l-linux"
  ];

  boot.kernelPackages = pkgs.linuxPackages;

  systemd.network.networks."30-ens18" = values.defaultNetworkConfig // {
    matchConfig.Name = "ens18";
    address = with values.hosts.sam; [ (ipv4 + "/25") (ipv6 + "/64") ];
  };

  # GRID K2s are ooold, we'd need NVIDIA 367.xx drivers or something,
  # which AFAIK don't apply cleanly to the kernel anymore.
  # So nouveau + Mesa OpenCL it is i guess...
  hardware.graphics = {
    enable = true;
    extraPackages = [ pkgs.mesa.opencl ];
  };
  boot.kernelModules = [ "nouveau" ];
  environment.variables.RUSTICL_ENABLE = "nouveau";
  environment.systemPackages = [
    pkgs.clinfo
    pkgs.nvitop
  ];

  services.qemuGuest.enable = true;

  # Don't change (even during upgrades) unless you know what you are doing.
  # See https://search.nixos.org/options?show=system.stateVersion
  system.stateVersion = "26.11";
}
