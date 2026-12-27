{ config, lib, ... }:
{
  options.services.nginx.virtualHosts = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule ({ name, config, ... }: let
      vhostName = name;
      vhost = config;
    in {
      options.locations = lib.mkOption {
        type = lib.types.attrsOf (lib.types.submodule ({ name, config, ... }: let
          cfg = config.cookieChallenge;
          id = lib.substring 0 12 (builtins.hashString "sha256" "${vhostName} ${name}");
        in {
          options.cookieChallenge = {
            enable = lib.mkEnableOption "";

            cookie.name = lib.mkOption {
              type = lib.types.strMatching "[A-Za-z0-9_]+";
              default = "pvv_cookie_challenge";
            };

            cookie.maxAge = lib.mkOption {
              type = lib.types.ints.positive;
              default = 7 * 24 * 60 * 60;
              defaultText = lib.literalExpression "7 * 24 * 60 * 60";
            };

            path = lib.mkOption {
              type = lib.types.str;
              internal = true;
              readOnly = true;
              default = "/.cookie-challenge/${id}";
            };

            resultVar = lib.mkOption {
              type = lib.types.str;
              readOnly = true;
              default = "$cookie_challenge_result_${cfg.cookie.name}";
              defaultText = lib.literalExpression ''"$cookie_challenge_result_<cookie.name>"'';
              description = "Nginx variable containing `1` if the request should be challenged, `0` otherwise.";
            };
          };

          config.extraConfig = lib.mkIf cfg.enable (lib.mkBefore ''
            if (${cfg.resultVar}) {
              rewrite ^ ${cfg.path} last;
            }
          '');
        }));
      };

      config.extraConfig = lib.pipe vhost.locations [
        lib.attrValues
        (map (location: location.cookieChallenge))
        (lib.filter (challenge: challenge.enable))
        (map ({ path, cookie, ... }: let
          serverNames = lib.concatMapStringsSep "|" lib.escapeRegex (
            [ (if vhost.serverName != null then vhost.serverName else vhostName) ] ++ vhost.serverAliases
          );

          # <script> preserves path, query params and document fragment
          # <noscript> only preserves path and query params, but hey, at least it works without js
          content = ''
            <!DOCTYPE html>
            <html lang="no">
              <head>
                <meta charset="utf-8">
                <title>Kjekssjekk</title>
                <script>location.replace("${path}/continue" + location.hash)</script>
                <noscript><meta http-equiv="refresh" content="0;url=${path}/continue"></noscript>
              </head>
              <body>
                Lookie here, cookie here: <a href="${path}/continue">Gå videre</a>
              </body>
            </html>
          '';
        in ''
          location = ${path} {
            internal;
            default_type text/html;
            add_header Cache-Control "no-store" always;
            return 403 '${content}';
          }

          location = ${path}/continue {
            add_header Set-Cookie "${cookie.name}=$remote_addr; Path=/; Max-Age=${toString cookie.maxAge}; Secure; HttpOnly; SameSite=Lax" always;
            add_header Cache-Control "no-store" always;

            # Strip domain, so we don't refer outside of our own site
            if ($http_referer ~ "^https?://(?:${serverNames})(/[^/].*)$") {
              return 302 $1;
            }
            return 302 /;
          }
        ''))
        lib.concatLines
      ];
    }));
  };

  config.services.nginx.appendHttpConfig = lib.pipe config.services.nginx.virtualHosts [
    lib.attrValues
    (lib.concatMap (vhost: lib.attrValues vhost.locations))
    (map (location: location.cookieChallenge))
    (lib.filter (challenge: challenge.enable))

    # Read these as:
    # 1. Don't challenge POST/PUT/whatnot
    # 2. if remote_addr = cookie_content (regex capture remote_addr, matches \1 in next column) -> don't challenge
    # 3. Otherwise, time to duel
    (map ({ cookie, resultVar, ... }: ''
      map "$request_method|$remote_addr|$cookie_${cookie.name}" ${resultVar} {
        default 0;
        "~^GET\|([^|]+)\|\1$" 0;
        "~^GET\|" 1;
      }
    ''))
    lib.unique
    lib.concatLines
  ];
}
