{ config, lib, ... }:
let
  inherit (config.lib.grafana.alerts) mkPromAlert mkGroup hostDown;

  blackboxDashboard = "https://grafana.pvv.ntnu.no/d/pS6ZuGV7z/prometheus-blackbox-exporter?from=now-6h&to=now";

  phpSites = {
    website = { pool = "pvv-nettsiden"; vhosts = [ "www.pvv.ntnu.no" "pvv.ntnu.no" "www.pvv.org" "pvv.org" ]; };
    wiki = { pool = "mediawiki"; vhosts = [ "wiki.pvv.ntnu.no" ]; };
    idP = { pool = "idp"; vhosts = [ "idp.pvv.ntnu.no" ]; };
    roundcube = { pool = "roundcube"; vhosts = [ "webmail.pvv.ntnu.no" ]; };
    snappymail = { pool = "snappymail"; vhosts = [ "snappymail.pvv.ntnu.no" ]; };
  };

  probes = vhosts: ''probe_success{job="blackbox-https", vhost=~"${lib.concatStringsSep "|" vhosts}"}'';
  anyDown = vhosts: "min(${probes vhosts}) < 1";

  scrapeTimedOut = selector: "(scrape_duration_seconds{${selector}} >= bool 9)";

  mkSiteAlerts = name: { pool, vhosts }: let
    slug = lib.toLower name;
  in [
    (mkPromAlert {
      uid = "web-${slug}-down";
      title = "${name} down";
      severity = "critical";
      expr = ''
        ${probes vhosts}
          unless on (hostname) (${hostDown})
      '';
      threshold = { type = "lt"; params = [ 1 ]; };
      subject = "{{ $labels.vhost }}";
      summary = "HTTPS probing of {{ $labels.instance }} has failed for 5 minutes.";
      description = "Check `journalctl -eu phpfpm-${pool}` and nginx on {{ $labels.hostname }}.";
      dashboardUrl = blackboxDashboard;
    })

    (mkPromAlert {
      uid = "web-${slug}-phpfpm-down";
      title = "${name} php-fpm pool down";
      expr = ''
        phpfpm_up{job="phpfpm", pool="${pool}"}
          unless on () (${anyDown vhosts})
      '';
      threshold = { type = "lt"; params = [ 1 ]; };
      subject = "${pool} on {{ $labels.hostname }}";
      summary = "php-fpm exporter can't read the ${pool} pool status, but ${name} still answers.";
      description = "Check `journalctl -eu phpfpm-${pool}` on {{ $labels.hostname }}.";
    })

    (mkPromAlert {
      uid = "web-${slug}-phpfpm-saturated";
      title = "${name} php-fpm pool saturated";
      expr = let
        selector = ''job="phpfpm", pool="${pool}"'';
      in ''
        max by (hostname, pool) (
          ${scrapeTimedOut selector}
            or (increase(phpfpm_max_children_reached{${selector}}[5m]) > bool 0)
        )
          unless on () (${anyDown vhosts})
      '';
      threshold = { type = "gt"; params = [ 0 ]; };
      subject = "${pool} on {{ $labels.hostname }}";
      summary = "All ${pool} workers busy for 5 minutes.";
    })
  ];
in
{
  services.grafana.provision.alerting.rules.settings.groups = [
    (mkGroup "web" (
      lib.mapAttrsToList mkSiteAlerts phpSites
      ++ [
        (mkPromAlert {
          uid = "web-phpfpm-exporter-down";
          title = "phpfpm exporter down";
          expr = ''
            up{job="phpfpm"}
              unless on (hostname) (${hostDown})
              unless on () (${anyDown phpSites.website.vhosts})
          '';
          threshold = { type = "lt"; params = [ 1 ]; };
          subject = "{{ $labels.instance }}";
          summary = "Unscrapeable for 5 minutes, but the host answers ping and the website is up.";
        })
      ]
    ))
  ];
}
