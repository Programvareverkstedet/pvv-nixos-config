{ config, lib, ... }:
{
  options.security.acme.certs = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule {
      config.group = lib.mkOverride 900 "acme";
    });
  };

  config = {
    security.acme = {
      acceptTerms = true;
      defaults.email = "drift@pvv.ntnu.no";
    };

    systemd.services.nginx.serviceConfig.SupplementaryGroups = lib.mkIf config.services.nginx.enable [ "acme" ];

    # Let's not spam LetsEncrypt in `nixos-rebuild build-vm` mode:
    virtualisation.vmVariant = {
      security.acme.defaults.server = "https://127.0.0.1";
    };
  };
}
