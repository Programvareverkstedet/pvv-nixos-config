{ config, lib, fp, values, ... }:
let
  cfg = config.services.mjolnir;
in
{
  sops.secrets."matrix/mjolnir/access_token" = {
    sopsFile = fp /secrets/bicep/matrix.yaml;
    key = "mjolnir/access_token";
    owner = config.users.users.mjolnir.name;
    group = config.users.users.mjolnir.group;
    restartUnits = [ "mjolnir.service" ];
  };

  services.mjolnir = {
    enable = true;
    pantalaimon.enable = false;
    homeserverUrl = "https://matrix.pvv.ntnu.no";
    accessTokenFile = config.sops.secrets."matrix/mjolnir/access_token".path;
    managementRoom = "!gsdeCoWjvYRBrzuiRq:pvv.ntnu.no";
    protectedRooms = map (a: "https://matrix.to/#/${a}") [
      "#pvv:pvv.ntnu.no"
      "#stand:pvv.ntnu.no"
      "#music:pvv.ntnu.no"
      "#arts-and-crafts:pvv.ntnu.no"
      "#programming:pvv.ntnu.no"
      "#talks-and-texts:pvv.ntnu.no"
      "#job-offers:pvv.ntnu.no"
      "#vaffling:pvv.ntnu.no"
      "#pvv-fadder:pvv.ntnu.no"
      "#offsite:pvv.ntnu.no"
      "#help:pvv.ntnu.no"
      "#garniske-algoritmer:pvv.ntnu.no"
      "#bouldering:pvv.ntnu.no"
      "#filmclub:pvv.ntnu.no"
      "#video-games:pvv.ntnu.no"
      "#board-games:pvv.ntnu.no"
      "#tabletop-rpgs:pvv.ntnu.no"
      "#anime:pvv.ntnu.no"
      "#general:pvv.ntnu.no"
      "#announcements:pvv.ntnu.no"
      "#memes:pvv.ntnu.no"

      "#drift:pvv.ntnu.no"
      "#notifikasjoner:pvv.ntnu.no"
      "#forespoersler:pvv.ntnu.no"
      "#krisekanalen:pvv.ntnu.no"

      "#styret:pvv.ntnu.no"
    ];

    settings = {
      admin.enableMakeRoomAdminCommand = true;

      health.openMetrics = {
        enabled = true;
        port = 6791;
        address = "127.0.0.1";
        endpoint = "/metrics";
      };

      health.healthz = {
        enabled = true;
        port = 6792;
        address = "127.0.0.1";
        endpoint = "/healthz";
      };

      encryption.username = "bot_admin";
    };

    # Module wants it even when not using pantalaimon
    # TODO: Fix upstream module in nixpkgs
    pantalaimon.username = "bot_admin";
  };

  services.nginx.upstreams = lib.mkIf config.services.mjolnir.enable {
    mjolnir-metrics.servers."127.0.0.1:${toString cfg.settings.health.openMetrics.port}" = { };
    mjolnir-healthz.servers."127.0.0.1:${toString cfg.settings.health.healthz.port}" = { };
  };

  services.nginx.virtualHosts."matrix.pvv.ntnu.no" = lib.mkIf config.services.mjolnir.enable {
    locations."/prometheus-mjolnir/metrics" = {
      proxyPass = "http://mjolnir-metrics/metrics";
      extraConfig = ''
        allow 127.0.0.1;
        allow ::1;
        allow ${values.hosts.ildkule.ipv4};
        allow ${values.hosts.ildkule.ipv6};
        deny all;
      '';
    };

    locations."/mjolnir/healthz" = {
      proxyPass = "http://mjolnir-healthz${cfg.settings.health.healthz.endpoint}";
      extraConfig = ''
        allow 127.0.0.1;
        allow ::1;
        allow ${values.hosts.ildkule.ipv4};
        allow ${values.hosts.ildkule.ipv6};
        deny all;
      '';
    };
  };

  systemd.services.mjolnir = {
    requires = [ "sops-install-secrets.service" ];
    after = [ "sops-install-secrets.service" ];

    serviceConfig = {
      Slice = "system-matrix.slice";
      DynamicUser = true;
      RuntimeDirectory = [ "mjolnir/root-mnt" ];
      RootDirectory = "/run/mjolnir/root-mnt";
      BindReadOnlyPaths = [
        config.sops.secrets."matrix/mjolnir/access_token".path
        builtins.storeDir
        "/etc"
        "/run/nscd"
        "/var/run/nscd"
      ];

      AmbientCapabilities = "";
      CapabilityBoundingSet = "";
      LockPersonality = true;
      MemoryDenyWriteExecute = false; # node needs this
      NoNewPrivileges = true;
      PrivateDevices = true;
      PrivateMounts = true;
      PrivateTmp = true;
      PrivateUsers = true;
      ProcSubset = "pid";
      ProtectClock = true;
      ProtectControlGroups = true;
      ProtectHome = true;
      ProtectHostname = true;
      ProtectKernelLogs = true;
      ProtectKernelModules = true;
      ProtectKernelTunables = true;
      ProtectProc = "invisible";
      ProtectSystem = "strict";
      RemoveIPC = true;
      RestrictAddressFamilies = [
        "AF_INET"
        "AF_INET6"
        "AF_UNIX"
      ];
      RestrictNamespaces = true;
      RestrictRealtime = true;
      RestrictSUIDSGID = true;
      SystemCallArchitectures = "native";
      SystemCallFilter = [
        "@system-service"
        "~@privileged"
        "~@resources"
      ];
      UMask = "0077";
    };
  };
}
