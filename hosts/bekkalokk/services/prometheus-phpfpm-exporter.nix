{ config, lib, values, ... }:
let
  cfg = config.services.prometheus.exporters.php-fpm;
  pools = lib.imap0 (i: name: { inherit name; port = cfg.port + i; }) [
    "idp"
    "mediawiki"
    "pvv-nettsiden"
    "roundcube"
    "snappymail"
  ];

  forEachPool = f: lib.pipe pools [
    (map (pool: {
      name = "prometheus-php-fpm-exporter-${pool.name}";
      value = f pool;
    }))
    lib.listToAttrs
  ];
in
{
  services.phpfpm.pools = lib.genAttrs (map (pool: pool.name) pools) (_: {
    settings."pm.status_path" = "/status";
  });

  services.prometheus.exporters.php-fpm = {
    enable = true;
    listenAddress = "127.0.0.1";
  };

  systemd.services = lib.mkMerge [
    {
      prometheus-php-fpm-exporter = {
        enable = false;
        serviceConfig = {
          Slice = "system-monitoring.slice";
          ManagedOOMPreference = "avoid";
          MemoryLow = "16M";
          MemoryHigh = "96M";
          MemoryMax = "128M";
          SupplementaryGroups = [ config.services.nginx.group ];
          RestrictAddressFamilies = lib.mkForce [
            "AF_INET"
            "AF_INET6"
            "AF_UNIX"
          ];
        };
      };
    }

    (lib.mkIf cfg.enable (forEachPool (pool: {
      description = "Prometheus php-fpm exporter for the ${pool.name} pool";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" "phpfpm-${pool.name}.service" ];
      serviceConfig = config.systemd.services.prometheus-php-fpm-exporter.serviceConfig // {
        ExecStart = lib.escapeShellArgs [
          (lib.getExe' cfg.package "php-fpm_exporter")
          "server"
          "--web.listen-address=${cfg.listenAddress}:${toString pool.port}"
          "--web.telemetry-path=/metrics"
          "--phpfpm.scrape-uri=unix://${config.services.phpfpm.pools.${pool.name}.socket};/status"
        ];
      };
    })))
  ];

  services.fluent-bit.settings = lib.mkIf cfg.enable {
    parsers = [
      {
        name = "phpfpm_exporter_logfmt";
        format = "logfmt";
      }
    ];

    pipeline.filters = lib.mkAfter [
      {
        name = "modify";
        match = "journal.prometheus-php-fpm-exporter-*.service";
        remove = [ "level" ];
      }
      {
        name = "parser";
        match = "journal.prometheus-php-fpm-exporter-*.service";
        key_name = "message";
        parser = "phpfpm_exporter_logfmt";
        reserve_data = true;
      }
      {
        name = "modify";
        match = "journal.prometheus-php-fpm-exporter-*.service";
        add = [ "level info" ];
      }
    ];
  };

  services.nginx = lib.mkIf cfg.enable {
    upstreams = forEachPool (pool: {
      servers."${cfg.listenAddress}:${toString pool.port}" = { };
    });

    virtualHosts."www.pvv.ntnu.no" = lib.mkIf config.services.nginx.enable {
      enableACME = true;

      locations = lib.listToAttrs (map (pool: lib.nameValuePair "/prometheus-php-fpm-exporter/${pool.name}/metrics" {
        proxyPass = "http://prometheus-php-fpm-exporter-${pool.name}/metrics";

        extraConfig = ''
          allow 127.0.0.1;
          allow ::1;
          allow ${values.hosts.ildkule.ipv4};
          allow ${values.hosts.ildkule.ipv6};
          deny all;
        '';
      }) pools);
    };
  };
}
