{ lib, ... }:
{
  services.nginx.virtualHosts =
    let
      mkSubdomain = subdomain: [
        "${subdomain}.pvv.ntnu.no"
        "www.${subdomain}.pvv.ntnu.no"
        "${subdomain}.pvv.org"
        "www.${subdomain}.pvv.org"
      ];
      pvvDomains = [
        "pvv.ntnu.no"
        "www.pvv.ntnu.no"
        "pvv.org"
        "www.pvv.org"
      ];
      mta-sts = mkSubdomain "mta-sts";
    in
    {
      "${lib.head pvvDomains}" = {
        serverAliases = lib.tail pvvDomains;
        locations = {
          "^~ /.well-known/" = {
            alias = (toString ./root) + "/";
          };

          # Proxy the matrix well-known files
          # Host has be set before proxy_pass
          # The header must be set so nginx on the other side routes it to the right place
          "^~ /.well-known/matrix/" = {
            extraConfig = ''
              proxy_set_header Host matrix.pvv.ntnu.no;
              proxy_ssl_server_name on;
              proxy_pass https://matrix.pvv.ntnu.no/.well-known/matrix/;
            '';
          };

        };
      };
      "${lib.head mta-sts}" = {
        enableACME = true;
        serverAliases = lib.tail mta-sts;

        locations = {
          "= /.well-known/mta-sts.txt" = {
            alias = lib.toFile "mta-sts.txt" ''
              version: STSv1
              mode: testing
              mx: microbel.pvv.ntnu.no
              max_age: 604800
            '';
          };
        };
      };
    };
}
