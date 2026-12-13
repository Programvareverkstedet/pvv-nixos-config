{ ... }:
let
  pools = [
    "idp"
    "mediawiki"
    "pvv-nettsiden"
    "roundcube"
    "snappymail"
  ];
in
{
  services.prometheus.scrapeConfigs = [{
    job_name = "phpfpm";
    scheme = "https";
    honor_labels = true;

    static_configs = map (pool: {
      labels = {
        hostname = "bekkalokk";
        inherit pool;
        __metrics_path__ = "/prometheus-php-fpm-exporter/${pool}/metrics";
      };
      targets = [ "www.pvv.ntnu.no:443" ];
    }) pools;
  }];
}
