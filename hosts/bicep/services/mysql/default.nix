{ config, pkgs, lib, values, ... }:
let
  cfg = config.services.mysql;
  innodbBufferPoolMB = 128;
  keyBufferMB = 128;
  ariaPagecacheMB = 128;

  # NOTE: there is some slight memory overhead needed in order to use preallocated hugepages.
  # Run:
  #   `sudo grep -B1 'KernelPageSize: *2048 kB' /proc/$(systemctl show -p MainPID --value mysql.service)/smaps | grep '^Size'`
  # And sum together the values, and divide by 2048 to get the total page count.
  largePagesOverheadMB = 16;
in
{
  imports = [
    ./backup.nix
    ./timed-jobs.nix
  ];

  sops.secrets."mysql/password" = {
    owner = "mysql";
    group = "mysql";
  };

  users.mysql.passwordFile = config.sops.secrets."mysql/password".path;

  services.mysql = {
    enable = true;
    package = pkgs.mariadb_118;
    settings = {
      mysqld = {
        # PVV allows a lot of connections at the same time
        max_connect_errors = 10000;
        bind-address = values.services.mysql.ipv4;
        skip-networking = 0;

        # Useful for the mysqld prometheus exporter
        userstat = 1;

        # Memory settings
        innodb_buffer_pool_size = "${toString innodbBufferPoolMB}M";
        key_buffer_size = "${toString keyBufferMB}M";
        aria_pagecache_buffer_size = "${toString ariaPagecacheMB}M";
        "large-pages" = 1;

        # This was needed in order to be able to use all of the old users
        # during migration from knakelibrak to bicep in Sep. 2023
        secure_auth = 0;

        secure_file_priv = "/var/lib/mysql-files";
        local_infile = 0;

        slow-query-log = 1;
        slow-query-log-file = "/var/log/mysql/mysql-slow.log";

        # /var/lib/mysql/.snapshots is btrfs snapshot automount
        # (see hosts/bicep/disks.nix)
        ignore_db_dirs = ".snapshots";
      };
    };

    # Note: This user also has MAX_USER_CONNECTIONS set to 3, and
    #       a password which can be found in /secrets/ildkule/ildkule.yaml
    #       We have also changed both the host and auth plugin of this user
    #       to be 'ildkule.pvv.ntnu.no' and 'mysql_native_password' respectively.
    ensureUsers = [{
      name = "prometheus_mysqld_exporter";
      ensurePermissions = {
        "*.*" = "PROCESS, REPLICATION CLIENT, SELECT, SLAVE MONITOR";
      };
    }];
  };

  boot.kernel.hugepages.reservations.mysql = lib.mkIf cfg.enable (
    builtins.ceil (
      (innodbBufferPoolMB + keyBufferMB + ariaPagecacheMB + largePagesOverheadMB)
      / (config.boot.kernel.hugepages.size * 1.0)
    )
  );

  networking.firewall.allowedTCPPorts = lib.mkIf cfg.enable [ 3306 ];

  systemd.tmpfiles.settings."10-mysql-files" = lib.mkIf cfg.enable {
    ${cfg.settings.mysqld.secure_file_priv}.d = {
      user = cfg.user;
      group = cfg.group;
      mode = "0750";
    };
  };

  systemd.services.mysql = lib.mkIf cfg.enable {
    after = [ "sops-install-secrets.service" ];
    requires = [
      "sops-install-secrets.service"
    ];

    serviceConfig = {
      LogsDirectory = "mysql";

      IPAddressDeny = "any";
      IPAddressAllow = [
        values.ipv4-space
        values.ipv6-space
        values.hosts.ildkule.ipv4
        values.hosts.ildkule.ipv6
      ];
    };
  };

  services.logrotate = lib.mkIf (cfg.settings.mysqld.slow-query-log == 1) {
    enable = true;
    settings.mysql-slowlog = {
      files = [ cfg.settings.mysqld.slow-query-log-file ];
      frequency = "weekly";
      rotate = 12;
      create = "0660 mysql mysql";
      minsize = "1M";
      compress = true;
    };
  };
}
