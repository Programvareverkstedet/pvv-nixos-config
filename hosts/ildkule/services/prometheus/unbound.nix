{ ... }:
{
  services.prometheus.scrapeConfigs = [{
    job_name = "unbound";
    scheme = "http";

    static_configs = [{
      targets = [ "microbel.pvv.ntnu.no:9167" ];
    }];
  }];
}
