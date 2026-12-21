{ fp, pkgs, values, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ./disks.nix

    (fp /base)

    ./services/alps.nix
    ./services/bluemap.nix
    ./services/homeassistant.nix
    # ./services/radicale.nix
    ./services/rustical.nix
    ./services/idp-simplesamlphp
    ./services/kerberos.nix
    ./services/mediawiki
    ./services/nettsiden-ssg.nix
    ./services/nginx.nix
    ./services/phpfpm.nix
    ./services/prometheus-phpfpm-exporter.nix
    ./services/vaultwarden.nix
    ./services/webmail
    ./services/website
    ./services/well-known
    ./services/qotd
  ];

  systemd.network.networks."30-enp2s0" = values.defaultNetworkConfig // {
    matchConfig.Name = "enp2s0";
    address = with values.hosts.bekkalokk; [ (ipv4 + "/25") (ipv6 + "/64") ];
  };

  # Don't change (even during upgrades) unless you know what you are doing.
  # See https://search.nixos.org/options?show=system.stateVersion
  system.stateVersion = "25.11";
}
