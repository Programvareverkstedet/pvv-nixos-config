{ config, lib, pkgs, ... }:
let
  poolNames = [
    "idp"
    "mediawiki"
    "pvv-nettsiden"
    "roundcube"
    "snappymail"
  ];
  pools = map (pool: "phpfpm-${pool}") poolNames;
in
{
  options.services.phpfpm.pools = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule ({ name, ... }: {
      config.settings = {
        "php_admin_flag[log_errors]" = lib.mkDefault true;
        "php_admin_value[error_log]" = lib.mkDefault "syslog";
        "php_admin_value[syslog.ident]" = lib.mkDefault "php-${name}";
        "catch_workers_output" = lib.mkDefault true;
        "decorate_workers_output" = lib.mkDefault false;
        "request_terminate_timeout" = lib.mkDefault "60s";
        "ping.path" = lib.mkDefault "/ping";
      };
    }));
  };

  config.services.phpfpm.settings."log_limit" = lib.mkDefault 8192;

  # Source: https://www.pierreblazquez.com/2023/06/17/how-to-harden-apache-php-fpm-daemons-using-systemd/
  config.systemd.services = lib.genAttrs pools (_: {
    serviceConfig = let
      caps = [
        # TODO: do we need all of these?
        "CAP_NET_BIND_SERVICE"
        "CAP_SETGID"
        "CAP_SETUID"
        "CAP_CHOWN"
        "CAP_KILL"
        "CAP_IPC_LOCK"
        "CAP_DAC_OVERRIDE"
      ];
    in {
      AmbientCapabilities = lib.mkForce caps;
      CapabilityBoundingSet = lib.mkForce caps;
      DeviceAllow = [ "" ];
      ProtectHome = true;
      UMask = lib.mkOverride 90 "0077";
      KeyringMode = "private";
    };
  })
  // {
    "phpfpm-healthcheck@" = {
      description = "Ping the %i php-fpm pool";
      requisite = [ "phpfpm-%i.service" ];
      after = [ "phpfpm-%i.service" ];
      onFailure = [ "phpfpm-restart@%i.service" ];
      environment = {
        SCRIPT_NAME = "/ping";
        SCRIPT_FILENAME = "/ping";
        REQUEST_METHOD = "GET";
      };
      serviceConfig = {
        Type = "oneshot";
        Slice = "system-monitoring.slice";
        ExecStart = "${lib.getExe' pkgs.coreutils "timeout"} 90 ${lib.getExe pkgs.fcgi} -bind -connect /run/phpfpm/%i.sock";
      };
    };

    "phpfpm-restart@" = {
      description = "Restart the %i php-fpm pool";
      serviceConfig = {
        Type = "oneshot";
        Slice = "system-monitoring.slice";
        ExecStart = "${lib.getExe' config.systemd.package "systemctl"} restart phpfpm-%i.service";
      };
    };
  };

  config.systemd.timers."phpfpm-healthcheck@".timerConfig.OnCalendar = "*:0/5";
  config.systemd.targets.timers.wants = map (pool: "phpfpm-healthcheck@${pool}.timer") poolNames;
}
