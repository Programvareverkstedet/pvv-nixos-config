# Feel free to change the structure of this file
let
  ntnu-ipv4 = suffix: "129.241.${toString suffix}";
  ntnu-ipv6 = suffix: "2001:700:300:${toString suffix}";
  pvv-ipv4 = suffix: ntnu-ipv4 "210.${toString suffix}";
  pvv-ipv6 = suffix: ntnu-ipv6 "1900::${toString suffix}";

  mkNginxFilterable = name: space: space // {
    nginxAllowFilter = "# ${name}\n" + builtins.concatStringsSep "" (map (range: "allow ${range};\n") (space.ipv4 ++ space.ipv6));
  };
in rec {
  ntnu = {
    stackit = mkNginxFilterable "NTNU StackIT" {
      ipv4 = [ (ntnu-ipv4 "100.0/24") ];
      ipv6 = [ "2001:700:305::/48" ];
    };

    # NTNUNET, Trondheim
    ntnunet = mkNginxFilterable "NTNUNET, Trondheim" {
      ipv4 = [
        (ntnu-ipv4 "0.0/16")
        # Various WLAN DHCP pools
        "78.91.0.0/18"
        "78.91.64.0/20"
        "78.91.80.0/22"
      ];
      ipv6 = [ (ntnu-ipv6 ":/44") ];
    };

    all = mkNginxFilterable "NTNU, all campuses" {
      ipv4 = ntnu.ntnunet.ipv4;
      ipv6 = ntnu.ntnunet.ipv6 ++ [
        "2001:700:b00::/48" # HIST-NETT, Trondheim
        "2001:700:1d00::/47" # HIG-nett, Gjøvik
        "2001:700:1200::/48" # HIALS, Ålesund
      ];
    };
  };

  pvv = mkNginxFilterable "PVV" {
    ipv4 = [
      (pvv-ipv4 "128/25")
      "${hosts.ildkule.ipv4}/32"
      "${hosts.gluttony.ipv4}/32"
    ];
    ipv6 = [
      (pvv-ipv6 "/64")
      "${hosts.ildkule.ipv6}/128"
      "${hosts.gluttony.ipv6}/128"
    ];
  };

  services = {
    matrix = {
      inherit (hosts.bicep) ipv4 ipv6;
    };
    postgres = {
      inherit (hosts.bicep) ipv4 ipv6;
    };
    mysql = {
      inherit (hosts.bicep) ipv4 ipv6;
    };
    # Also on bicep
    turn = {
      ipv4 = pvv-ipv4 213;
      ipv6 = pvv-ipv6 213;
    };

    knutsen-vpn = pvv-ipv4 191;
    knutsen-tap = pvv-ipv4 253;
    ludvigsen-tap = pvv-ipv4 254;
  };

  hosts = {
    gateway = pvv-ipv4 129;
    gateway6 = pvv-ipv6 1;

    bekkalokk = {
      ipv4 = pvv-ipv4 168;
      ipv6 = pvv-ipv6 168;
    };
    ildkule = {
      ipv4 = "129.241.100.145";
      ipv6 = "2001:700:305:8a0f:f816:3eff:fef5:e400";
    };
    sam = {
      ipv4 = pvv-ipv4 238;
      ipv6 = pvv-ipv6 238;
    };
    vrengern = {
      ipv4 = pvv-ipv4 239;
      ipv6 = pvv-ipv6 239;
    };
    bicep = {
      ipv4 = pvv-ipv4 209;
      ipv6 = pvv-ipv6 209;
    };
    knutsen = {
      ipv4 = pvv-ipv4 191;
    };
    shark = {
      ipv4 = pvv-ipv4 196;
      ipv6 = pvv-ipv6 196;
    };
    brzeczyszczykiewicz = {
      ipv4 = pvv-ipv4 205;
      ipv6 = pvv-ipv6 205;
    };
    georg = {
      ipv4 = pvv-ipv4 204;
      ipv6 = pvv-ipv6 204;
    };
    kommode = {
      ipv4 = pvv-ipv4 223;
      ipv6 = pvv-ipv6 223;
    };
    microbel = {
      ipv4 = pvv-ipv4 179;
      ipv6 = pvv-ipv6 "1:2";
    };
    principal = {
      ipv4 = pvv-ipv4 233;
      ipv6 = pvv-ipv6 "4:233";
    };
    skrot = {
      ipv4 = pvv-ipv4 237;
      ipv6 = pvv-ipv6 237;
    };
    temmie = {
      ipv4 = pvv-ipv4 167;
      ipv6 = pvv-ipv6 167;
    };
    gluttony = {
      ipv4 = "129.241.100.37";
      ipv6 = "2001:700:305:8a0f:f816:3eff:fe9b:7a46";
    };
    wenche = {
      ipv4 = pvv-ipv4 240;
      ipv6 = pvv-ipv6 240;
    };
    lupine-1 = {
      ipv4 = pvv-ipv4 224;
      ipv6 = pvv-ipv6 224;
    };
    lupine-2 = {
      ipv4 = pvv-ipv4 225;
      ipv6 = pvv-ipv6 225;
    };
    lupine-3 = {
      ipv4 = pvv-ipv4 226;
      ipv6 = pvv-ipv6 226;
    };
    lupine-4 = {
      ipv4 = pvv-ipv4 227;
      ipv6 = pvv-ipv6 227;
    };
    lupine-5 = {
      ipv4 = pvv-ipv4 228;
      ipv6 = pvv-ipv6 228;
    };
    homer = {
      ipv4 = pvv-ipv4 229;
      ipv6 = pvv-ipv6 "4:229";
    };
  };

  defaultNetworkConfig = {
    dns = [
      (ntnu-ipv4 "0.200")
      (ntnu-ipv4 "0.201")
      (ntnu-ipv6 ":200")
      (ntnu-ipv6 ":201")
    ];
    domains = ["pvv.ntnu.no" "pvv.org"];
    gateway = [hosts.gateway hosts.gateway6];

    networkConfig.IPv6AcceptRA = "no";
    DHCP = "no";
  };

  openstackNetworkConfig = {
    inherit (defaultNetworkConfig) dns domains;
    DHCP = "ipv4";
    networkConfig.IPv6AcceptRA = true;
    ipv6AcceptRAConfig.UseAutonomousPrefix = false;
  };
}
