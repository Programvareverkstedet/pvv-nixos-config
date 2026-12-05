{ config, fp, lib, pkgs, ... }:
let
  cfg = config.services.alps;
in
{
  services.alps = {
    enable = true;

    package = pkgs.alps.overrideAttrs (
      finalAttrs: old: {
        version = "1.2.1";

        src = pkgs.fetchFromGitHub {
          owner = "migadu";
          repo = "alps";
          tag = "v${finalAttrs.version}";
          hash = "sha256-wKrbXYX6GYkwd90h6J+I0Anv1fxdAiGhpEDEVhkdllI=";
        };

        vendorHash = "sha256-TKBO76kTL2m2/FBwnw6u5wCG+uJjXWlkLVXDlCz1gxM=";

        passthru = old.passthru // {
          frontend = old.passthru.frontend.overrideAttrs (frontendOld: {
            npmDeps = pkgs.fetchNpmDeps {
              inherit (frontendOld) src sourceRoot postPatch;
              name = "${frontendOld.pname}-${frontendOld.version}-npm-deps";
              hash = "sha256-UybfjBDE0+QKwvLOclGuasSKN9ZOcpmMaCCoGfVw1dw=";
            };
          });
        };
      }
    );

    settings = let
      imapServer = "imaps://imap.pvv.ntnu.no:993";
    in {
      server = {
        addr = "127.0.0.1:1323";
        trusted_proxies = [
          "127.0.0.1/32"
          "::1/128"
        ];
      };

      smtp.server = "smtps://smtp.pvv.ntnu.no:465";

      branding.logo = pkgs.runCommand "alps-pvv-logo" { nativeBuildInputs = [ pkgs.imagemagick ]; } ''
        mkdir "$out"
        cp '${fp /assets/logo_blue_regular.svg}' "$out"/favicon.svg
        magick '${fp /assets/logo_blue_regular.png}' -resize 512x512 "$out"/web-app-manifest-512x512.png
        magick '${fp /assets/logo_blue_regular.png}' -resize 192x192 "$out"/web-app-manifest-192x192.png
        magick '${fp /assets/logo_blue_regular.png}' -resize 180x180 "$out"/apple-touch-icon.png
        magick '${fp /assets/logo_blue_regular.png}' -resize 96x96   "$out"/favicon-96x96.png
        magick '${fp /assets/logo_blue_regular.png}' -resize 48x48   "$out"/favicon.ico
      '';

      provider = {
        type = "multi";
        imap.server = imapServer;
        multi = {
          default_domain = "pvv.ntnu.no";
          default = {
            type = "imap";
            server = imapServer;
          };
        };
      };
    };
  };

  services.nginx.upstreams.alps = lib.mkIf cfg.enable {
    servers."${cfg.settings.server.addr}" = { };
  };

  services.nginx.virtualHosts."alps.pvv.ntnu.no" = lib.mkIf cfg.enable {
    enableACME = true;
    locations."/" = {
      proxyPass = "http://alps";
    };
  };
}
