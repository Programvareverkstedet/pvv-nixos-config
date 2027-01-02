# Egress firewall

The normal NixOS firewall mostly filters what comes in to the machine, not out. This module abstracts away a lot
of the jumbo mumbo of nftables, and lets you specify what the system should be allowed to reach, as well as what
each user individually should be allowed to reach. The intention here is to be able to limit each service to
only what it needs, as well as blanket blocking some high-risk SSRF destinations that we know we're not going
to use anyway.

Note that the firewall is only as good as `root` perms on the box, with `root` you can just flush the ruleset.

## Usage

```nix
{ config, values, ... }:
{
  networking.firewall.egress = {
    enable = true;

    # Whether or not to enforce `deniedRanges` + `allowedDestinations`.
    # If false, the service just logs what would have been denied.
    enforce = false;

    # Whether or not to log rejected connections.
    # Note that unenforced rule violations are always logged, ignoring this setting.
    enableLogging = true;

    # Named address ranges to deny.
    # You may specify a single address, a CIDR range, a range from two IPs with a hyphen between.
    # Alternatively, you may specify a list of any of the above.
    deniedRanges.ntnu = {
      inherit (values.ntnu.all) ipv4 ipv6;

      # You may also specify `enforce` and `enableLogging` per denied range.
      enforce = true;
      enableLogging = false;
    };

    # allowedDestinations lets you specify exceptions to the ranges, letting certain address-port combinations through.
    allowedDestinations.dns = {
      ipv4 = "129.241.0.200";

      # If you don't specify ports, all ports to this address/address range are allowed.
      tcpPorts = [ 53 ];
      udpPorts = [ 53 ];
    };

    # byUser lets you specify deniedRanges + allowedDestinations for unix users on the system.
    byUser.service-user = {
      # Should be pinned, otherwise loading the nft rules might fail.
      uid = config.users.users.my-service.uid;

      # `enforce` and `enableLogging` may be specified per user as well.
      # A range that specifies either of these itself takes precedence over this.
      enforce = true;
      enableLogging = false;

      # Everything on the machine itself can be reached by default, including through its own external addresses.
      allowLoopback = false;

      # These are shorthands that let you allow ports for any destination outside `deniedRanges`.
      allowedTCPPorts = [ 443 ];
      allowedUDPPorts = [ 53 ];

      # Deny even more than just NTNU's ranges.
      deniedRanges.sikt = {
        inherit (values.sikt.all) ipv4 ipv6;
      };

      # Exceptions within the denied ranges.
      # Note that these does not combine with the host-wide `allowedDestinations`, you may have to repeat yourself here.
      allowedDestinations.postgres = {
        inherit (values.services.postgres) ipv4 ipv6;
        tcpPorts = [ 5432 ];
      };
    };
  };
}
```

> [!WARNING]
> Existing connections are not reset upon reloading nft rulesets.

## Inspecting the generated ruleset

Rules are matched from top to bottom, so the order in the generated ruleset decides what wins. You may
inspect the contents statically using `nix eval`:

```console
nix eval --raw .#nixosConfigurations.<host>.config.networking.nftables.tables.pvv-nixos-fw-egress.content
```

To see what is currently loaded on a machine, run this as `root`:

```console
nft list table inet pvv-nixos-fw-egress
```
