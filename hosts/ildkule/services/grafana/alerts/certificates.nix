{ config, ... }:
let
  inherit (config.lib.grafana.alerts) mkPromAlert mkGroup;

  certificateJob = ''job="blackbox-certificate"'';

  mkExpiryAlert = { days, severity }: mkPromAlert {
    inherit severity;
    uid = "certificates-expiring-${toString days}";
    title = "TLS certificate expires in < ${toString days} days";
    # NOTE: using the last seen value from the previous 7d ensures that
    #       the issue doesn't temporarily resolve on network outages etc.
    expr = ''
      (last_over_time(probe_ssl_last_chain_expiry_timestamp_seconds{${certificateJob}}[7d]) - time()) / 86400
    '';
    threshold = { type = "lt"; params = [ days ]; };
    for = "0s";
    noDataState = "OK";
    labels.notify = "once";
    subject = "{{ $labels.instance }}";
    description = "Check the acme renewal unit or certbot to see if it's spitting errors";
  };
in
{
  services.grafana.provision.alerting.rules.settings.groups = [
    (mkGroup "certificates" [
      (mkExpiryAlert { days = 28; severity = "warning"; })
      (mkExpiryAlert { days = 7; severity = "critical"; })

      (mkPromAlert {
        uid = "certificates-acme-renewal-failed";
        title = "ACME renewal failed";
        expr = ''systemd_unit_state{name=~"acme-.+\\.service", state="failed"}'';
        for = "15m";
        noDataState = "OK";
        subject = "{{ $labels.name }} on {{ $labels.hostname }}";
        description = "Check `journalctl -eu {{ $labels.name }}` on {{ $labels.hostname }}.";
      })
    ])
  ];
}
