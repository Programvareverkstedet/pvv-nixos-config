{ pkgs, lib, config, ... }:
let
  format = pkgs.formats.php { };
  cfg = config.services.pvv-nettsiden;
in {
  imports = [
    ./fetch-gallery.nix
  ];

  sops.secrets = lib.genAttrs [
    "nettsiden/door_secret"
    "nettsiden/mysql_password"
    "nettsiden/simplesamlphp/admin_password"
    "nettsiden/simplesamlphp/cookie_salt"
  ] (_: {
    owner = config.services.phpfpm.pools.pvv-nettsiden.user;
    group = config.services.phpfpm.pools.pvv-nettsiden.group;
    restartUnits = [ "phpfpm-pvv-nettsiden.service" ];
  });

  security.acme.certs."www.pvv.ntnu.no" = {
    extraDomainNames = [
      "pvv.ntnu.no"
      "www.pvv.org"
      "pvv.org"
    ];
  };

  services.idp.sp-remote-metadata = [
    "https://www.pvv.ntnu.no/simplesaml/"
  ];

  services.pvv-nettsiden = {
    enable = true;

    package = pkgs.pvv-nettsiden.override {
      extra_files = {
        "${pkgs.pvv-nettsiden.passthru.simplesamlphpPath}/metadata/saml20-idp-remote.php" = (pkgs.formats.php { finalVariable = "metadata"; }).generate "pvv-nettsiden-saml20-idp-remote.php" (import ../idp-simplesamlphp/idp-remote-metadata.nix);
        "${pkgs.pvv-nettsiden.passthru.simplesamlphpPath}/config/authsources.php" = pkgs.writeText "pvv-nettsiden-authsources.php" ''
          <?php
          $config = array(
              'admin' => array(
                'core:AdminPassword'
              ),
              'default-sp' => array(
                  'saml:SP',
                  'entityID' => 'https://${cfg.domainName}/simplesaml/',
                  'idp' => 'https://idp.pvv.ntnu.no/',
              ),
          );
        '';
      };
    };

    domainName = "www.pvv.ntnu.no";

    settings = let
      includeFromSops = path: format.lib.mkRaw "file_get_contents('${config.sops.secrets."nettsiden/${path}".path}')";
    in {
      DOOR_SECRET = includeFromSops "door_secret";

      DB = {
        DSN = "mysql:dbname=www-data_nettside;host=mysql.pvv.ntnu.no";
        USER = "www-data_nettsi";
        PASS = includeFromSops "mysql_password";
      };

      # TODO: set up postgres session for simplesamlphp
      SAML = {
        COOKIE_SALT = includeFromSops "simplesamlphp/cookie_salt";
        COOKIE_SECURE = true;
        ADMIN_NAME = "PVV Drift";
        ADMIN_EMAIL = "drift@pvv.ntnu.no";
        ADMIN_PASSWORD = includeFromSops "simplesamlphp/admin_password";
        TRUSTED_DOMAINS = [
          "www.pvv.ntnu.no"
        ];
      };
    };
  };

  services.phpfpm.pools."pvv-nettsiden".settings = {
    "pm.max_children" = 4;
    "pm.max_spare_servers" = 4;

    "php_admin_value[max_execution_time]" = "30";
    "request_terminate_timeout" = "60s";

    "php_admin_value[sendmail_path]" = let
      fakeSendmail = pkgs.writeShellApplication {
        name = "fake-sendmail";
        text = ''
          TIMESTAMP="$(date +%Y-%m-%d-%H-%M-%S-%N)"
          (
            echo "SENDMAIL ARGS:"
            echo "$@"
            echo "SENDMAIL STDIN:"
            cat -
          ) > "/var/lib/pvv-nettsiden/emails/$TIMESTAMP.mail"
        '';
      };
    in lib.getExe fakeSendmail;

    "php_admin_value[disable_functions]" = lib.concatStringsSep "," [
      "curl_exec"
      "curl_multi_exec"
      "exec"
      "parse_ini_file"
      "passthru"
      "popen"
      "proc_open"
      "shell_exec"
      "show_source"
      "system"
    ];
  };

  systemd.services."phpfpm-pvv-nettsiden" = {
    after = [ "sops-install-secrets.service" ];
    requires = [ "sops-install-secrets.service" ];
  };

  services.nginx.virtualHosts."pvv.ntnu.no" = {
    globalRedirect = cfg.domainName;
    redirectCode = 307;
    useACMEHost = "www.pvv.ntnu.no";
  };

  services.nginx.virtualHosts."www.pvv.org" = {
    globalRedirect = cfg.domainName;
    redirectCode = 307;
    useACMEHost = "www.pvv.ntnu.no";
  };

  services.nginx.virtualHosts."pvv.org" = {
    globalRedirect = cfg.domainName;
    redirectCode = 307;
    useACMEHost = "www.pvv.ntnu.no";
  };

  services.nginx.upstreams."temmie".servers."temmie.pvv.ntnu.no:443" = { };

  services.nginx.virtualHosts.${cfg.domainName} = {
    locations = {
      "^~ /static/gallery".extraConfig = ''
        disable_symlinks on from=$document_root;
      '';
      "^~ /static/slideshow".extraConfig = ''
        disable_symlinks on from=$document_root;
      '';

      # Proxy home directories
      "^~ /~" = {
        extraConfig = ''
          proxy_pass https://temmie;
          proxy_ssl_server_name on;
          proxy_ssl_name temmie.pvv.ntnu.no;
          proxy_redirect https://temmie.pvv.ntnu.no/ /;
          proxy_set_header Host temmie.pvv.ntnu.no;
          proxy_set_header X-Real-IP $remote_addr;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_set_header X-Forwarded-Proto $scheme;
        '';
      };

      # Redirect the old webmail/wiki paths from spikkjeposche
      "^~ /webmail".return = "301 https://webmail.pvv.ntnu.no";
      "~ /pvv/([^\\n\\r]*)".return = "301 https://wiki.pvv.ntnu.no/wiki/$1";
      "= /pvv".return = "301 https://wiki.pvv.ntnu.no/";

      # Redirect old wiki entries
      "/disk".return = "301 https://wiki.pvv.ntnu.no/wiki/Diskkjøp";
      "/dok/boker.php".return = "301 https://wiki.pvv.ntnu.no/wiki/Bokhyllen";
      "/styret/lover/".return = "301 https://wiki.pvv.ntnu.no/wiki/Lover";
      "/styret/".return = "301 https://wiki.pvv.ntnu.no/wiki/Styret";
      "/info/".return = "301 https://wiki.pvv.ntnu.no/wiki/";
      "/info/maskinpark/".return = "301 https://wiki.pvv.ntnu.no/wiki/Maskiner";
      "/medlemssider/meldinn.php".return = "301 https://wiki.pvv.ntnu.no/wiki/Medlemskontingent";
      "/diverse/medlems-sider.php".return = "301 https://wiki.pvv.ntnu.no/wiki/Medlemssider";
      "/cert/".return = "301 https://wiki.pvv.ntnu.no/wiki/CERT";
      "/drift".return = "301 https://wiki.pvv.ntnu.no/wiki/Drift";
      "/diverse/abuse.php".return = "301 https://wiki.pvv.ntnu.no/wiki/CERT/Abuse";
      "/nerds/".return = "301 https://wiki.pvv.ntnu.no/wiki/Nerdepizza";
    };
  };
}
