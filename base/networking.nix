{ lib, values, ... }:
{
  systemd.network.enable = true;
  networking.domain = "pvv.ntnu.no";
  networking.useDHCP = false;

  networking.nftables.enable = true;

  networking.firewall.egress.enable = lib.mkDefault true;

  # The rest of the networking configuration is usually sourced from /values.nix
}
