{ config, lib, pkgs, values, ... }:
let
  cfg = config.services.prometheus.exporters.node;
  socketPath = "/run/prometheus-node-exporter.sock";
in
{
  services.prometheus.exporters.node = {
    enable = lib.mkDefault true;
    listenAddress = "127.0.0.1";
    port = 9100;

    enabledCollectors = [
      "ethtool"
      "logind"
      "mountstats"
      "processes"
      "qdisc"
      "softirqs"
      "systemd"
      "tainted"
      "tcpstat"
    ];
  };

  # https://github.com/NixOS/nixpkgs/issues/510379
  systemd.sockets.prometheus-node-exporter = lib.mkIf cfg.enable {
    wantedBy = [ "sockets.target" ];
    socketConfig = {
      ListenStream = socketPath;
      SocketGroup = if config.services.nginx.enable then config.services.nginx.group else "nobody";
      SocketMode = "0660";
    };
  };

  users.groups.rapl = lib.mkIf cfg.enable { };
  services.udev.extraRules = let
    chgrp = lib.getExe' pkgs.coreutils "chgrp";
    chmod = lib.getExe' pkgs.coreutils "chmod";
  in lib.mkIf cfg.enable ''
    ACTION=="add|change", SUBSYSTEM=="powercap", TEST=="energy_uj", RUN+="${chgrp} rapl /sys%p/energy_uj", RUN+="${chmod} 0440 /sys%p/energy_uj"
  '';

  systemd.services = lib.mkIf cfg.enable {
    "prometheus-node-exporter" = {
      wantedBy = lib.mkForce [ ];
      requires = [ "prometheus-node-exporter.socket" ];
      after = [ "prometheus-node-exporter.socket" ];

      serviceConfig = {
        SupplementaryGroups = [ "rapl" ];
        Slice = "system-monitoring.slice";
        ManagedOOMPreference = "avoid";
        MemoryLow = "64M";
        MemoryHigh = "192M";
        MemoryMax = "256M";
        ExecStart = let
          args = lib.cli.toCommandLineShellGNU { } (
               (lib.listToAttrs (map (x: lib.nameValuePair "collector.${x}" true) cfg.enabledCollectors))
            // (lib.listToAttrs (map (x: lib.nameValuePair "no-collector.${x}" true) cfg.disabledCollectors))
            // { "web.systemd-socket" = true; }
          );
        in lib.mkForce "${pkgs.prometheus-node-exporter}/bin/node_exporter ${args} ${lib.escapeShellArgs cfg.extraFlags}";
      };
    };
  };

  services.nginx = lib.mkIf cfg.enable {
    enable = lib.mkDefault true;

    upstreams.prometheus-node-exporter = lib.mkIf config.services.nginx.enable {
      servers."unix:${socketPath}" = { };
    };

    virtualHosts.${config.networking.fqdn} = lib.mkIf config.services.nginx.enable {
      enableACME = true;

      locations."/prometheus-node-exporter/metrics" = {
        proxyPass = "http://prometheus-node-exporter/metrics";

        extraConfig = ''
          allow 127.0.0.1;
          allow ::1;
          allow ${values.hosts.ildkule.ipv4};
          allow ${values.hosts.ildkule.ipv6};
          deny all;
        '';
      };
    };
  };

  services.fluent-bit.settings = lib.mkIf cfg.enable {
    parsers = [
      {
        name = "node_exporter_logfmt";
        format = "logfmt";
      }
    ];

    pipeline.filters = lib.mkAfter (
      [
        {
          name = "modify";
          match = "journal.prometheus-node-exporter.service";
          remove = [ "level" ];
        }
        {
          name = "parser";
          match = "journal.prometheus-node-exporter.service";
          key_name = "message";
          parser = "node_exporter_logfmt";
          reserve_data = true;
        }
      ]
      ++ (lib.mapAttrsToList (k: v: {
        name = "modify";
        match = "journal.prometheus-node-exporter.service";
        condition = "Key_value_equals level ${k}";
        set = "level ${v}";
      }) {
        ERROR = "error";
        WARN = "warning";
        INFO = "info";
        DEBUG = "debug";
      })
      ++ [
        {
          name = "modify";
          match = "journal.prometheus-node-exporter.service";
          add = [ "level info" ];
        }
      ]
    );
  };
}
