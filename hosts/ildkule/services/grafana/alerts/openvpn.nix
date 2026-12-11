{ config, ... }:
let
  inherit (config.lib.grafana.alerts) mkPromAlert mkGroup;
in
{
  services.grafana.provision.alerting.rules.settings.groups = [
    (mkGroup "openvpn" [
      (mkPromAlert {
        uid = "openvpn-tunnel-down";
        severity = "critical";
        title = "OpenVPN tunnel is down";
        expr = ''
          sum(rate(node_network_receive_packets_total{hostname="lupine-5", device="tap0"}[5m]))
          or vector(0)
        '';
        threshold = { type = "lt"; params = [ 1 ]; };
        for = "10m";
        subject = "lupine-5 tap0";
      })
    ])
  ];
}
