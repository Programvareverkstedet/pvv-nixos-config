{ config, lib, pkgs, inputs, ... }:
let
  cfg = config.services.prometheus.exporters.blackbox;

  excludedNixosHosts = [
    "bikkje"
    "shark"
  ];

  # Non-NixOS host to ping
  extraIcmpHosts = [
    "ambidextrous"
    "balduzius"
    "blossom"
    "bubbles"
    "buskerud"
    "buttercup"
    "demiurgen"
    "dvask"
    "homeassistant"
    "innovation"
    "isvegg"
    "kana"
    "knutsen"
    "ludvigsen"
    "microbel"
    "mirage"
    "orchid"
    "principal"
    "sleipner"
    "smask"
    "sunset"
    # "tom"
    "wegonke"
  ];

  icmpHostnameOverrides = {
    ludvigsen = "ludvigsen-tap.pvv.ntnu.no";
  };

  extraCertTargets = {
    homeassistant = [
      "homeassistant.pvv.ntnu.no:8123"
    ];

    isvegg = [
      "isvegg.pvv.ntnu.no:443"
    ];

    microbel = [
      "mail.pvv.ntnu.no:465"
      "imap.pvv.ntnu.no:993"
      "pop.pvv.ntnu.no:995"
      "list.pvv.org:443"
    ];
  };

  extraHttpsTargets = {
    homeassistant = [
      "homeassistant.pvv.ntnu.no:8123"
    ];
  };

  # Hosts that don't respond 200 on /
  httpsIgnoredVhosts = [
    "hookshot.pvv.ntnu.no"
  ];

  nixosHosts = removeAttrs inputs.self.nixosConfigurations excludedNixosHosts;

  hasTLS = v:
    (v.forceSSL || v.addSSL || v.onlySSL)
    && (v.enableACME || v.useACMEHost != null);

  icmpHosts = lib.remove config.networking.hostName (lib.attrNames nixosHosts ++ extraIcmpHosts);
  mkIcmpTargets = map (hostname: {
    target = icmpHostnameOverrides.${hostname} or "${hostname}.pvv.ntnu.no";
    labels = { inherit hostname; };
  });

  httpsVhosts = lib.pipe nixosHosts [
    (lib.mapAttrs (_: nixosConfig: nixosConfig.config.services.nginx.virtualHosts))
    (lib.mapAttrs (hostname: lib.mapAttrs (vhost: vhostCfg: vhostCfg // { inherit hostname vhost; })))
    (lib.mapAttrsToList (_: lib.attrValues))
    lib.concatLists
    (lib.filter hasTLS)
  ];
  httpsVhostNames = lib.pipe httpsVhosts [
    (map (v: v // { names = [ v.vhost ] ++ v.serverAliases; }))
    (lib.concatMap (v: map (name: { inherit (v) hostname vhost; inherit name; }) v.names))
  ];
  httpsTargets = lib.pipe httpsVhosts [
    (lib.filter (v: !(lib.elem v.vhost httpsIgnoredVhosts)))
    (map (v: {
      target = v.vhost;
      labels = { inherit (v) hostname vhost; };
    }))
    (targets: targets ++
      lib.concatLists (lib.mapAttrsToList (hostname: map (target: {
        inherit target;
        labels = { inherit hostname; };
      })) extraHttpsTargets)
    )
  ];

  certificateTargets = lib.pipe httpsVhostNames [
    (map (v: {
      target = "${v.name}:443";
      labels = { inherit (v) hostname vhost; };
    }))
    (targets: targets ++
      lib.concatLists (lib.mapAttrsToList (hostname: map (target: {
        inherit target;
        labels = { inherit hostname; };
      })) extraCertTargets)
    )
  ];

  mkIcmpModule = protocol: {
    prober = "icmp";
    timeout = "5s";
    icmp = {
      preferred_ip_protocol = protocol;
      ip_protocol_fallback = false;
    };
  };

  scrapingJobs = {
    icmp4 = {
      interval = "30s";
      module = mkIcmpModule "ip4";
      targets = mkIcmpTargets icmpHosts;
    };

    icmp6 = {
      interval = "30s";
      module = mkIcmpModule "ip6";
      targets = mkIcmpTargets icmpHosts;
    };

    ntnu-gateway-icmp4 = {
      interval = "30s";
      module = mkIcmpModule "ip4";
      targets = [{
        target = "129.241.210.129";
        labels = { };
      }];
    };

    ntnu-gateway-icmp6 = {
      interval = "30s";
      module = mkIcmpModule "ip6";
      targets = [{
        target = "2001:700:300:1900::1";
        labels = { };
      }];
    };

    https = {
      interval = "1m";
      targetFormat = "https://$1/";
      module = {
        prober = "http";
        timeout = "10s";
        http = {
          method = "GET";
          fail_if_not_ssl = true;
          follow_redirects = true;
        };
      };
      targets = httpsTargets;
    };

    certificate = {
      interval = "2m";
      module = {
        prober = "tcp";
        timeout = "10s";
        tcp.tls = true;
      };
      targets = certificateTargets;
    };
  };
in
{
  services.prometheus.exporters.blackbox = {
    enable = true;
    listenAddress = "127.0.0.1";
    configFile = (pkgs.formats.yaml { }).generate "blackbox.yml" {
      modules = lib.mapAttrs (_: job: job.module) scrapingJobs;
    };
  };

  systemd.services.prometheus-blackbox-exporter.serviceConfig = {
    MemoryLow = "64M";
    MemoryHigh = "192M";
    MemoryMax = "256M";
  };

  services.fluent-bit.settings = lib.mkIf cfg.enable {
    parsers = [
      {
        name = "blackbox_exporter_logfmt";
        format = "logfmt";
      }
    ];

    pipeline.filters = lib.mkAfter (
      [
        {
          name = "modify";
          match = "journal.prometheus-blackbox-exporter.service";
          remove = [ "level" ];
        }
        {
          name = "parser";
          match = "journal.prometheus-blackbox-exporter.service";
          key_name = "message";
          parser = "blackbox_exporter_logfmt";
          reserve_data = true;
        }
      ]
      ++ (lib.mapAttrsToList (k: v: {
        name = "modify";
        match = "journal.prometheus-blackbox-exporter.service";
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
          match = "journal.prometheus-blackbox-exporter.service";
          add = [ "level info" ];
        }
      ]
    );
  };

  services.prometheus.scrapeConfigs = let
    scrapeCfgs = lib.mapAttrsToList (module: job: {
      job_name = "blackbox-${module}";
      scrape_interval = job.interval;
      metrics_path = "/probe";
      params.module = [ module ];
      static_configs = map (t: {
        targets = [ t.target ];
        inherit (t) labels;
      }) job.targets;
      relabel_configs = [
        {
          source_labels = [ "__address__" ];
          target_label = "__param_target";
          replacement = job.targetFormat or "$1";
        }
        { source_labels = [ "__param_target" ]; target_label = "instance"; }
        { source_labels = [ "__param_target" ]; target_label = "target"; }
        { target_label = "__address__"; replacement = "${cfg.listenAddress}:${toString cfg.port}"; }
      ];
    }) scrapingJobs;
  in lib.mkIf cfg.enable scrapeCfgs;
}
