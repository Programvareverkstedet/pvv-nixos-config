{ config, values, ... }:
let
  denyNtnu = {
    inherit (values.ntnu.all) ipv4 ipv6;
    enforce = false;
  };
in {
  networking.firewall.egress.byUser = {
    gitea = {
      uid = config.users.users.gitea.uid;

      deniedRanges.ntnu = denyNtnu;

      allowedTCPPorts = [
        22
        80
        443
      ];

      allowedDestinations = {
        postgres = {
          inherit (values.services.postgres) ipv4 ipv6;
          tcpPorts = [ 5432 ];
        };

        mail = {
          inherit (values.hosts.microbel) ipv4 ipv6;
          tcpPorts = [ 587 ];
        };

        idp = {
          inherit (values.hosts.bekkalokk) ipv4 ipv6;
          tcpPorts = [ 443 ];
        };

        # For mirroring
        gitlab-stud-idi = {
          ipv4 = "129.241.113.75";
          tcpPorts = [
            22
            443
          ];
        };

        # NOTE: Lupine runners connect to Gitea, not the other way around.
        #       They do not need any allowlisting here.

        # TODO: NTNU GitHub?
      };
    };

    gitea-web = {
      uid = config.users.users.gitea-web.uid;
      allowLoopback = false;
      deniedRanges.ntnu = denyNtnu;
    };
  };
}
