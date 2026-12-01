{ config, lib, pkgs, values, ... }:
let
  cfg = config.services.httpd;
  mcfg = config.services.pvv-userweb;
in
{
  services.httpd = {
    enable = true;
    adminAddr = "drift@pvv.ntnu.no";

    # TODO: consider upstreaming systemd support
    # TODO: mod_log_journald in v2.5
    package = pkgs.apacheHttpd.overrideAttrs (prev: {
      nativeBuildInputs = prev.nativeBuildInputs ++ [ pkgs.pkg-config ];
      buildInputs = prev.buildInputs ++ [ pkgs.systemdLibs ];
      configureFlags = prev.configureFlags ++ [ "--enable-systemd" ];
    });

    enablePHP = true;
    phpPackage = mcfg.php.env;
    phpOptions = mcfg.php.options;

    # NOTE: Perl scripts run as plain CGI scripts, using the perl env from FHS.
    enablePerl = false;

    # NOTE: we include `mod_userdir` in `extraModules` and configure this in `extraConfig` ourselves.
    # enableUserDir = false;

    # TODO: mod_log_journald in v2.5
    extraModules = [
      "remoteip"
      "systemd"
      "userdir"
    ];

    logPerVirtualHost = false;

    extraConfig = lib.mkIf mcfg.debugMode ''
      TraceEnable on
      LogLevel warn rewrite:trace3
    '';

    virtualHosts."temmie.pvv.ntnu.no" = {
      listen = [{
        ip = "127.0.0.1";
        port = mcfg.httpdPort;
      }];

      serverAliases = [
        "www2.pvv.ntnu.no"
      ];

      servedDirs = [
        {
          urlPath = "/environment";
          dir = mcfg.environmentListing;
        }
      ];

      extraConfig = ''
        ServerName https://temmie.pvv.ntnu.no:443
        UseCanonicalName Off

        RemoteIPHeader X-Forwarded-For
        RemoteIPInternalProxy 127.0.0.1 ${values.hosts.bekkalokk.ipv4} ${values.hosts.bekkalokk.ipv6}
        SetEnvIf X-Forwarded-Proto "^https$" HTTPS=on

        <Directory "${pkgs.emptyDirectory}">
          Require all denied
          LogLevel authz_core:crit
        </Directory>

        CustomLog "${cfg.logDir}/access.log" combined
        CustomLog "/run/httpd-log-processor-access.fifo" combined
        ErrorLog "/run/httpd-log-processor-error.fifo"
        ScriptLog "${cfg.logDir}/cgi.log"

        UserDir web-docs

        UserDir disabled root
        UserDir disabled pvv

        AddHandler cgi-script .cgi .pl .pm .py .sh .bash

        DirectoryIndex ${lib.concatStringsSep " " [
          "index.htm"
          "index.html"
          "index.html.var"

          "index.shtml"
          "index.xhtml"

          "index.php"
          "index.php3"
          "index.php4"
          "index.php5"
          "index.php7"
          "index.php8"
          "index.pht"
          "index.phtml"

          "index.cgi"
          "index.txt"

          "meg.html"
        ]}

        SetEnvIf Request_URI "^/~([^/]+)" USERDIR_USER=$1

        <Directory "/home/pvv/?/*/web-docs">
          Options MultiViews Indexes SymLinksIfOwnerMatch ExecCGI IncludesNoExec
          AllowOverride All
          Require all granted
        </Directory>

        ${lib.concatMapStringsSep "\n" (d: ''
          <DirectoryMatch "/${d}(/|$)">
            Require all denied
          </DirectoryMatch>
        '') mcfg.deniedDirectories}

        ${lib.concatMapStringsSep "\n" (f: ''
          <Files "${f}">
            Require all denied
          </Files>
        '') mcfg.deniedFiles}

        <FilesMatch ".+\.ph(p[34578]?|t|tml)$">
            SetHandler application/x-httpd-php
        </FilesMatch>

        <FilesMatch ".+\.phps$">
            SetHandler application/x-httpd-php-source
            Require all denied
        </FilesMatch>

        <FilesMatch "\.(php[34578]?|pht|phtml|pl|pm|py|sh|bash|cgi)[.~!_#-]">
            Require all denied
        </FilesMatch>

        <DirectoryMatch "/(uploads?|sites/[^/]+/files)(/|$)">
            <FilesMatch "\.(php[34578]?|pht|phtml|pl|pm|py|sh|bash|cgi)$">
                Require all denied
            </FilesMatch>
        </DirectoryMatch>
      '';
    };
  };

  systemd.sockets.httpd = {
    description = "HTTPD socket";
    wantedBy = [ "sockets.target" ];
    requiredBy = [ "userweb.target" ];
    listenStreams = [
      "127.0.0.1:${toString mcfg.httpdPort}"
    ];
    socketConfig = {
      Slice = "system-userweb.slice";
    };
  };

  # NOTE: 54 -> 33, this is the UID/GID we used for www-data on tom in the past.
  #       Any files accessed by or created by httpd will do so over NFS with this
  #       UID/GID pair as its credentials.
  #       This overlaps with the hardcoded `disnix` uid in nixpkgs, but we *probably*
  #       won't be using that for the foreseeable future.
  users.users."wwwrun".uid = lib.mkForce 33;
  users.groups."wwwrun".gid = lib.mkForce 33;

  systemd.targets.userweb = {
    description = "PVV HTTPD UserWeb";
  };

  systemd.slices.system-userweb = {
    description = "PVV HTTPD UserWeb";
    sliceConfig = {
      MemoryHigh = "80%";
      MemoryMax = "90%";
      TasksMax = 8192;
      CPUWeight = 50;
    };
  };

  systemd.services.httpd = {
    after = [
      "pvv-homedirs.target"
      "httpd-log-processor@access.socket"
      "httpd-log-processor@error.socket"
      "httpd-passwd-sync.service"
      "systemd-resolved.service"
      "httpd.socket"
    ];
    requires = [
      "httpd.socket"
      "pvv-homedirs.target"
      "httpd-log-processor@access.socket"
      "httpd-log-processor@error.socket"
    ];
    wants = [
      "httpd-passwd-sync.service"
      "systemd-resolved.service"
    ];
    partOf = [ "systemd-resolved.service" ];
    requiredBy = [ "userweb.target" ];

    environment = {
      PATH = lib.mkForce "/usr/bin";

      # NOTE: NSS usually just asks nscd/nsncd, but since that's not available in the sandbox,
      #       we need glibc to talk with systemd directly. In order not to recompile glibc and
      #       the entire world that follow, we just inject the required library via LD_LIBRARY_PATH.
      LD_LIBRARY_PATH = lib.makeLibraryPath [
        (pkgs.linkFarm "userweb-nss-resolve" {
          "lib/libnss_resolve.so.2" = "${lib.getLib config.systemd.package}/lib/libnss_resolve.so.2";
        })
      ];
    };

    serviceConfig = {
      Type = lib.mkForce "notify";
      ExecStart = lib.mkForce "${cfg.package}/bin/httpd -D FOREGROUND -f /etc/httpd/httpd.conf -k start";
      ExecReload = lib.mkForce "${cfg.package}/bin/httpd -f /etc/httpd/httpd.conf -k graceful";
      ExecStop = lib.mkForce "";
      KillMode = "mixed";
      Slice = "system-userweb.slice";

      ConfigurationDirectory = [ "httpd" ];
      LogsDirectory = [ "httpd" ];
      LogsDirectoryMode = "0750";

      AmbientCapabilities = lib.mkForce (lib.optionals mcfg.debugMode [ "CAP_SYS_PTRACE" ]);
      CapabilityBoundingSet = if mcfg.debugMode then [ "CAP_SYS_PTRACE" ] else [ "" ];
      LockPersonality = !mcfg.debugMode;
      PrivateDevices = true;
      PrivateTmp = true;
      PrivateUsers = "full";
      ProtectClock = true;
      ProtectControlGroups = true;
      ProtectHome = "tmpfs";
      ProtectKernelLogs = true;
      ProtectKernelModules = true;
      ProtectSystem = true;
      RemoveIPC = true;
      RestrictAddressFamilies = [
        "AF_INET"
        "AF_INET6"
        "AF_UNIX"
        "AF_NETLINK"
      ];
      RestrictNamespaces = true;
      RestrictRealtime = true;
      RestrictSUIDSGID = true;
      SocketBindDeny = "any";
      SystemCallArchitectures = "native";
      SystemCallFilter = lib.mkIf (!mcfg.debugMode) [ "@system-service" ];
      UMask = "0027";

      RuntimeDirectoryMode = "0750";
      RuntimeDirectory = [ "httpd/root-mnt" ];
      RootDirectory = "/run/httpd/root-mnt";
      MountAPIVFS = true;
      BindReadOnlyPaths = [
        builtins.storeDir
        "/etc"
        "/dev/null"

        "${pkgs.writeText "userweb-httpd-nsswitch.conf" ''
          passwd:    files
          group:     files
          # There is nothing interesting here anyway. Setting it to `none`
          # ensures that the auditd tripwire only triggers for non-glibc
          # reads, which is much more likely to be some attack.
          shadow:    none

          hosts:     resolve [!UNAVAIL=return] files dns
          networks:  files

          ethers:    files
          services:  files
          protocols: files
          rpc:       files
        ''}:/etc/nsswitch.conf"
        "/run/systemd/resolve/io.systemd.Resolve"
        "/run/systemd/resolve/stub-resolv.conf"

        "/var/lib/httpd-passwd-sync/passwd:/etc/passwd"
        "/var/lib/httpd-passwd-sync/group:/etc/group"

        # For CGI binaries compiled on FHS distros
        "${pkgs.stdenv.cc.bintools.dynamicLinker}:/lib64/ld-linux-x86-64.so.2"

        "${mcfg.fhsEnv}/bin:/bin"
        "${mcfg.fhsEnv}/sbin:/sbin"
        "${mcfg.fhsEnv}/lib:/lib"
        "${mcfg.fhsEnv}/share:/share"
      ] ++ (lib.mapCartesianProduct ({ parent, child }: "${mcfg.fhsEnv}${child}:${parent}${child}") {
        parent = [
          "/local"
          "/opt"
          "/opt/local"
          "/store"
          "/store/gnu"
          "/usr"
          "/usr/local"
          "/run/current-system/sw"
        ];
        child = [
          "/bin"
          "/sbin"
          "/lib"
          "/libexec"
          "/include"
          "/share"
        ];
      });
      BindPaths = (lib.mapCartesianProduct ({ directoryFn, letter }: "/run/pvvhome/${letter}:${directoryFn letter}${letter}") {
        directoryFn = [
          (_: "/home/pvv/")
          (l: "/amd/homepvv${l}/")
        ];
        letter = mcfg.homeLetters;
      }) ++ [
        "/run/httpd-log-processor-access.fifo"
        "/run/httpd-log-processor-error.fifo"
      ];
    };
  };

  # TODO: create phpfpm pools with php environments that contain packages similar to those present on tom
}
