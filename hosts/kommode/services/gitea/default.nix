{ config, values, lib, pkgs, unstablePkgs, ... }:
let
  cfg = config.services.gitea;
  domain = "git.pvv.ntnu.no";
  sshPort  = 2222;
in {
  imports = [
    ./customization
    ./egress-firewall.nix
    ./gpg.nix
    ./import-users
    ./nginx.nix
    ./web-secret-provider
  ];

  sops.secrets = let
    defaultConfig = {
      owner = "gitea";
      group = "gitea";
      restartUnits = [ "gitea.service" ];
    };
  in {
    "gitea/database" = defaultConfig;
    "gitea/email-password" = defaultConfig;
    "gitea/lfs-jwt-secret" = defaultConfig;
    "gitea/oauth2-jwt-secret" = defaultConfig;
    "gitea/secret-key" = defaultConfig;
  };

  services.gitea = {
    enable = true;
    appName = "PVV Git";

    package = unstablePkgs.gitea;

    database = {
      type = "postgres";
      host = "postgres.pvv.ntnu.no";
      port = config.services.postgresql.settings.port;
      passwordFile = config.sops.secrets."gitea/database".path;
      createDatabase = false;
    };

    mailerPasswordFile = config.sops.secrets."gitea/email-password".path;

    # https://docs.gitea.com/administration/config-cheat-sheet
    settings = {
      server = {
        ROOT_URL = "https://${domain}/";
        PROTOCOL = "http+unix";
        SSH_PORT = sshPort;
        LANDING_PAGE = "explore";
        START_SSH_SERVER = true;
        START_LFS_SERVER = true;
        LFS_JWT_SECRET = lib.mkForce "";
        LFS_JWT_SECRET_URI = "file:${config.sops.secrets."gitea/lfs-jwt-secret".path}";
      };
      oauth2 = {
        JWT_SECRET = lib.mkForce "";
        JWT_SECRET_URI = "file:${config.sops.secrets."gitea/oauth2-jwt-secret".path}";
      };
      "git.timeout" = {
        MIGRATE = 3600;
        MIRROR = 1800;
      };
      mailer = {
        ENABLED = true;
        FROM = "gitea@pvv.ntnu.no";
        PROTOCOL = "smtp";
        SMTP_ADDR = "smtp.pvv.ntnu.no";
        SMTP_PORT = 587;
        USER = "gitea@pvv.ntnu.no";
        SUBJECT_PREFIX = "[pvv-git]";
      };
      audit = {
        RECORD_OUTPUT = "database";
        RETENTION_DAYS = 30;
      };
      log = {
        # Disable the router logs, nginx takes care of that
        "logger.router.MODE" = "";
      };
      metrics = {
        ENABLED = true;
        ENABLED_ISSUE_BY_LABEL = true;
        ENABLED_ISSUE_BY_REPOSITORY = true;
      };
      indexer.REPO_INDEXER_ENABLED = true;
      service = {
        DISABLE_REGISTRATION = true;
        ENABLE_NOTIFY_MAIL = true;
        AUTO_WATCH_NEW_REPOS = false;
      };
      admin.DEFAULT_EMAIL_NOTIFICATIONS = "onmention";

      # NOTE: some of these already default to the value they are set to,
      #       but we set them explicitly for documentation and clarity.
      "git.config" = {
        # Let path+-limited `git log -- <path>` skip commits that didn't touch the path,
        # insted of opening every tree.
        "core.commitGraph" = true;
        "gc.writeCommitGraph" = true;
        "fetch.writeCommitGraph" = true;
        "commitGraph.changedPathsVersion" = 2;

        # Enable reachability bitmaps for all pack/repack operations, which allows
        # `git-upload-pack` (clone/fetch) to answer with O(1) instead of walking history.
        # https://git-scm.com/docs/git-config#Documentation/git-config.txt-repackwriteBitmaps
        "pack.writeBitmaps" = true;
        "repack.writeBitmaps" = true;
      };

      "cache.last_commit" = {
        ITEM_TTL = "72h";
        COMMITS_COUNT = 100;
      };

      queue.MAX_WORKERS = 4;
      security = {
        SECRET_KEY = lib.mkForce "";
        SECRET_KEY_URI = "file:${config.sops.secrets."gitea/secret-key".path}";
        EGRESS_MODE = "lax";
      };
      cache = {
        ADAPTER = "redis";
        HOST = "redis+socket://${config.services.redis.servers.gitea.unixSocket}?db=0";
        ITEM_TTL = "72h";
      };
      session = {
        COOKIE_SECURE = true;
        PROVIDER = "redis";
        PROVIDER_CONFIG = "redis+socket://${config.services.redis.servers.gitea.unixSocket}?db=1";
      };
      queue = {
        TYPE = "redis";
        CONN_STR = "redis+socket://${config.services.redis.servers.gitea.unixSocket}?db=2";
      };
      database = {
        SSL_MODE = lib.mkForce "require";
        LOG_SQL = false;
        MAX_IDLE_CONNS = 100;
        MAX_OPEN_CONNS = 100;
      };
      repository = {
        PREFERRED_LICENSES = lib.concatStringsSep "," [
          "AGPL-3.0-only"
          "AGPL-3.0-or-later"
          "Apache-2.0"
          "BSD-3-Clause"
          "CC-BY-4.0"
          "CC-BY-NC-4.0"
          "CC-BY-NC-ND-4.0"
          "CC-BY-NC-SA-4.0"
          "CC-BY-ND-4.0"
          "CC-BY-SA-4.0"
          "CC0-1.0"
          "GPL-2.0-only"
          "GPL-3.0-only"
          "GPL-3.0-or-later"
          "LGPL-3.0-linking-exception"
          "LGPL-3.0-only"
          "LGPL-3.0-or-later"
          "MIT"
          "MPL-2.0"
          "Unlicense"
        ];
        DEFAULT_REPO_UNITS = lib.concatStringsSep "," [
          "repo.code"
          "repo.issues"
          "repo.pulls"
          "repo.releases"
        ];
        ALLOW_FORK_INTO_SAME_OWNER = true;
      };
      picture = {
        AVATAR_MAX_FILE_SIZE = 1024 * 1024 * 5;
        # NOTE: go any bigger than this, and gitea will freeze your gif >:(
        AVATAR_MAX_ORIGIN_SIZE = 1024 * 1024 * 4;
      };
      actions.ENABLED = true;
    };

    dump = {
      enable = true;
      interval = "weekly";
      type = "tar.gz";
    };
  };

  users.users.gitea.uid = 991;
  users.users.gitea-web.uid = 990;

  environment.systemPackages = [ cfg.package ];

  systemd.services.gitea = lib.mkIf cfg.enable {
    after = [
      "sops-install-secrets.service"
      "redis-gitea.service"
    ];
    requires = [
      "sops-install-secrets.service"
      "redis-gitea.service"
    ];

    serviceConfig = {
      CPUSchedulingPolicy = "batch";
      CacheDirectory = "gitea/repo-archive";
      BindPaths = [
        "%C/gitea/repo-archive:${cfg.stateDir}/data/repo-archive"
      ];
    };
  };

  services.redis.servers.gitea = lib.mkIf cfg.enable {
    enable = true;
    user = config.services.gitea.user;
    save = [ ];
    openFirewall = false;
    port = 5698;
  };

  networking.firewall.allowedTCPPorts = [ sshPort ];

  services.rsync-pull-targets = {
    enable = true;
    locations.${cfg.dump.backupDir} = {
      user = "root";
      rrsyncArgs.ro = true;
      authorizedKeysAttrs = [
        "restrict"
        "from=\"principal.pvv.ntnu.no,${values.hosts.principal.ipv6},${values.hosts.principal.ipv4}\""
        "no-agent-forwarding"
        "no-port-forwarding"
        "no-pty"
        "no-X11-forwarding"
      ];
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGpMVrOppyqYaDiAhqmAuOaRsubFvcQGBGyz+NHB6+0o gitea rsync backup";
    };
  };

  systemd.services.gitea-dump = {
    after = [ "sops-install-secrets.service" ];
    requires = [ "sops-install-secrets.service" ];

    serviceConfig.ExecStart = let
      args = lib.cli.toCommandLineShellGNU { } {
        type = cfg.dump.type;

        # This should be declarative on nixos, no need to backup.
        skip-custom-dir = true;

        # This can be regenerated, no need to backup
        skip-index = true;

        # Logs are stored in the systemd journal
        skip-log = true;
      };
    in lib.mkForce "${lib.getExe cfg.package} dump ${args}";

    # Only keep a single backup file at a time.
    postStop = ''
      ${lib.getExe' pkgs.coreutils "mv"} '${cfg.dump.backupDir}'/gitea-dump-*.tar.gz gitea-dump.tar.gz
    '';
  };
}
