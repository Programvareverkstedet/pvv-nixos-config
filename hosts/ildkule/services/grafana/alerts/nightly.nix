{ config, ... }:
let
  inherit (config.lib.grafana.alerts) mkPromAlert mkGroup;
in
{
  services.grafana.provision.alerting.rules.settings.groups = [
    (mkGroup "nightly" [
      (mkPromAlert {
        uid = "nightly-nixos-upgrade-failing";
        title = "Nightly NixOS upgrade failed twice in a row";
        severity = "warning";
        expr = ''max_over_time(systemd_unit_state{name="nixos-upgrade.service", state="inactive"}[48h])'';
        threshold = { type = "lt"; params = [ 1 ]; };
        subject = "{{ $labels.hostname }}";
        summary = "nixos-upgrade.service has not succeeded in 48 hours.";
        description = "Check `journalctl -u nixos-upgrade.service` on {{ $labels.hostname }}.";
      })

      # TODO: warn on failing salt-calls
    ])
  ];
}
