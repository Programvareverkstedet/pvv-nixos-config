{ lib, values, ... }:
{
  services.resolved = {
    enable = lib.mkDefault true;
    settings.Resolve = {
      DNSSEC = false; # Supposedly this keeps breaking and the default is to allow downgrades
      LLMNR = false;
      MulticastDNS = false;

      Domains = values.defaultNetworkConfig.domains;

      # Use Quad9 as fallback if NTNU's DNS go poof.
      FallbackDNS = [
        "9.9.9.10"
        "149.112.112.10"
        "2620:fe::10"
        "2620:fe::fe:10"
      ];

      StaleRetentionSec = "1h";
    };
  };
}
