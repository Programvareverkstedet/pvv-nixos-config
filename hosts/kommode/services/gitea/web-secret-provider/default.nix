{ config, pkgs, lib, values, ... }:
let
  organizations = [
    "Drift"
    "Projects"
    "Grzegorz"
    "Kurs"
  ];

  domain = "pages.pvv.ntnu.no";

  giteaCfg = config.services.gitea;

  webDir = "/var/lib/gitea-web/web";
  authorizedKeysDir = "/var/lib/gitea-web-authorized-keys";

  ciRunnerAddresses = lib.concatMap
    (host: with values.hosts.${host}; [ ipv4 ipv6 ])
    [ "lupine-1" "lupine-2" "lupine-3" "lupine-4" "lupine-5" ];

  giteaWebSecretProviderScript = pkgs.writers.writePython3 "gitea-web-secret-provider" {
    libraries = with pkgs.python3Packages; [ requests ];
    flakeIgnore = [
      "E501" # Line over 80 chars lol
      "E201" # "whitespace after {"
      "E202" # "whitespace after }"
      "E251" # unexpected spaces around keyword / parameter equals
      "W391" # Newline at end of file
    ];
    makeWrapperArgs = [
      "--prefix PATH : ${(lib.makeBinPath [ pkgs.openssh ])}"
    ];
  } (builtins.readFile ./gitea-web-secret-provider.py);
in
{
  users.groups."gitea-web" = { };
  users.users."gitea-web" = {
    group = "gitea-web";
    isSystemUser = true;
    useDefaultShell = true;
  };

  users.groups."gitea-web-secret-provider" = { };
  users.users."gitea-web-secret-provider" = {
    group = "gitea-web-secret-provider";
    isSystemUser = true;
  };

  sops.secrets."gitea/web-secret-provider/token" = {
    restartUnits = [
      "gitea-web-secret-provider@"
    ] ++ (map (org: "gitea-web-secret-provider@${org}") organizations);
  };

  systemd.slices.system-giteaweb = {
    description = "Gitea web directories";
  };

  # https://www.freedesktop.org/software/systemd/man/latest/systemd.unit.html#Specifiers
  # %i - instance name (after the @)
  # %d - secrets directory
  systemd.services."gitea-web-secret-provider@" = {
    description = "Ensure all repos in %i has an SSH key to push web content";
    after = [
      "sops-install-secrets.service"
      "gitea.service"
      "network-online.target"
    ];
    requires = [
      "sops-install-secrets.service"
      "gitea.service"
      "network-online.target"
    ];
    serviceConfig = {
      Slice = "system-giteaweb.slice";
      Type = "oneshot";
      ExecStart = let
        args = lib.cli.toCommandLineShellGNU { } {
          org = "%i";
          token-path = "%d/token";
          api-url = "${giteaCfg.settings.server.ROOT_URL}api/v1";
          key-dir = "%t/gitea-web-secret-provider/%i/keys";
          authorized-keys-path = "%t/gitea-web-secret-provider/%i/authorized_keys";
          rrsync-script = pkgs.writeShellScript "rrsync-chown" ''
            ${lib.getExe' pkgs.coreutils "mkdir"} -p -- "$1"
            exec ${lib.getExe pkgs.rrsync} -wo -munge "$1"
          '';
          web-dir = webDir;
          ssh-from = lib.concatStringsSep "," ciRunnerAddresses;
        };
      in "${giteaWebSecretProviderScript} ${args}";
      ExecStartPost = "+${pkgs.coreutils}/bin/install -Dm0644 -o root -g root %t/gitea-web-secret-provider/%i/authorized_keys ${authorizedKeysDir}/gitea-web/%i";

      User = "gitea-web-secret-provider";
      Group = "gitea-web-secret-provider";

      RuntimeDirectory = "gitea-web-secret-provider/%i";
      RuntimeDirectoryMode = "0700";
      LoadCredential = [
        "token:${config.sops.secrets."gitea/web-secret-provider/token".path}"
      ];

      UMask = "0077";
      CapabilityBoundingSet = "";
      NoNewPrivileges = true;
      PrivateTmp = true;
      PrivateDevices = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      ProtectProc = "invisible";
      ProcSubset = "pid";
      ProtectClock = true;
      ProtectHostname = true;
      ProtectControlGroups = true;
      ProtectKernelLogs = true;
      ProtectKernelModules = true;
      ProtectKernelTunables = true;
      RestrictAddressFamilies = [
        "AF_INET"
        "AF_INET6"
        "AF_UNIX"
      ];
      RestrictNamespaces = true;
      RestrictRealtime = true;
      RestrictSUIDSGID = true;
      MemoryDenyWriteExecute = true;
      LockPersonality = true;
      SystemCallArchitectures = "native";
      SystemCallFilter = [
        "@system-service"
        "~@privileged"
        "~@resources"
      ];
    };
  };

  systemd.timers."gitea-web-secret-provider@" = {
    description = "Ensure all repos in %i has an SSH key to push web content";
    timerConfig = {
      RandomizedDelaySec = "1h";
      Persistent = true;
      Unit = "gitea-web-secret-provider@%i.service";
      OnCalendar = "daily";
    };
  };

  systemd.targets.timers.wants = map (org: "gitea-web-secret-provider@${org}.timer") organizations;

  services.openssh.authorizedKeysFiles = map (org: "${authorizedKeysDir}/%u/${org}") organizations;

  users.users.nginx.extraGroups = [ "gitea-web" ];
  services.nginx.virtualHosts.${domain} = {
    enableACME = true;
    root = webDir;
    extraConfig = ''
      disable_symlinks on from=$document_root;
    '';
  };

  environment.robots-txt."gitea-web" = {
    virtualHosts.${domain} = true;
    enableAntiScrapingRules = true;
  };
}
