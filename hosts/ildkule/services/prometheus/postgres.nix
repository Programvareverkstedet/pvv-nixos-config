{ config, ... }: let
  cfg = config.services.prometheus;
in {
  sops.secrets = {
    "keys/postgres/postgres_exporter_env" = {};
  };

  services.prometheus = {
    scrapeConfigs = [
      {
        job_name = "postgres";
        static_configs = [{
          targets = [ "localhost:${toString cfg.exporters.postgres.port}" ];
          labels = {
            server = "bicep";
          };
        }];
      }
    ];

    exporters.postgres = {
      enable = true;
      extraFlags = [
        "--auto-discover-databases"
        "--collector.stat_checkpointer"
      ];
      environmentFile = config.sops.secrets."keys/postgres/postgres_exporter_env".path;
    };
  };

  systemd.services.prometheus-postgres-exporter.serviceConfig = {
    MemoryLow = "64M";
    MemoryHigh = "192M";
    MemoryMax = "384M";
  };
}
