{ config, pkgs, lib, ... }:
let
  cfg = config.services.roundcube;
  domain = "webmail.pvv.ntnu.no";
  user = "roundcube";
in
{
  sops.secrets."roundcube/postgres_password" = {
    owner = user;
    group = user;
    restartUnits = [ "phpfpm-roundcube.service" ];
  };
  sops.secrets."roundcube/des_key" = {
    owner = user;
    group = user;
    restartUnits = [ "phpfpm-roundcube.service" ];
  };

  services.roundcube = {
    enable = true;

    package = pkgs.roundcube.withPlugins (plugins: with plugins; [
      contextmenu
      custom_from
      persistent_login
      thunderbird_labels
    ]);

    plugins = [
      "contextmenu"
      "custom_from"
      "persistent_login"
      "thunderbird_labels"

      # Bundled with roundcube
      "archive"
      "attachment_reminder"
      "vcard_attachments"
      "zipdownload"
    ];

    dicts = with pkgs.aspellDicts; [ en nb nn fr de it ];
    maxAttachmentSize = 20;
    hostName = domain;

    database = {
      host = "postgres.pvv.ntnu.no";
      passwordFile = config.sops.secrets."roundcube/postgres_password".path;
    };

    extraConfig = let
      phpFormat = pkgs.formats.php { };

      # See https://github.com/roundcube/roundcubemail/blob/master/config/defaults.inc.php
      settings = {
        imap_host = "ssl://imap.pvv.ntnu.no:993";
        smtp_host = "ssl://smtp.pvv.ntnu.no:465";
        mail_domain = "pvv.ntnu.no";
        log_logins = true;
        session_samesite = "Strict";
        trusted_host_patterns = [ domain ];
        # NOTE: this should probably be default upstream.
        cipher_method = "AES-256-CBC";
        des_key = phpFormat.lib.mkRaw "trim(file_get_contents('${config.sops.secrets."roundcube/des_key".path}'))";
        ifpl_use_auth_tokens = true;
      };
    in ''
      $config = array_merge($config, require '${phpFormat.generate "roundcube-pvv-config.php" settings}');
    '';
  };

  users.users.${user} = {
    group = user;
    isSystemUser = true;
  };
  users.groups.${user} = { };

  services.phpfpm.pools.roundcube = {
    user = lib.mkForce user;
    group = user;
    settings = {
      "pm.max_children" = 8;
      "pm.max_spare_servers" = 4;
    };
  };

  systemd.services."phpfpm-roundcube" = {
    after = [ "sops-install-secrets.service" ];
    requires = [ "sops-install-secrets.service" ];
  };

  systemd.services.roundcube-setup.serviceConfig.User = lib.mkForce user;

  # TODO: move this back to `webmail.pvv.ntnu.no/roundcube` subpath

  services.nginx.upstreams.phpfpm-roundcube.servers."unix:${config.services.phpfpm.pools.roundcube.socket}" = { };

  services.nginx.virtualHosts.${domain} = {
    # NOTE: it is important that this location keeps the same name as upstream:
    # https://github.com/NixOS/nixpkgs/blob/master/nixos/modules/services/mail/roundcube.nix#L195
    locations."~* \\.php(/|$)".extraConfig = lib.mkForce ''
      fastcgi_pass phpfpm-roundcube;
      fastcgi_param PATH_INFO $fastcgi_path_info;
      fastcgi_split_path_info ^(.+\.php)(/.+)$;
      include ${config.services.nginx.package}/conf/fastcgi.conf;

      client_max_body_size ${toString cfg.maxAttachmentSize};
    '';
  };
}
