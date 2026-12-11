{ config, ... }:
let
  inherit (config.lib.grafana.alerts) mkPromAlert mkGroup;
in
{
  services.grafana.provision.alerting.rules.settings.groups = [
    (mkGroup "door" [
      (mkPromAlert {
        uid = "door-sensor-not-seen";
        severity = "warning";
        title = "Door sensor has not checked in for > 24 hours";
        # NOTE: the sensor should ping on state changes + a timed wakeup every 6h.
        #       If a whole day goes by with no pings, something's up.
        expr = ''
          (
            time()
            - last_over_time(hass_sensor_timestamp_seconds{
                hostname="homeassistant",
                entity="sensor.main_door_sensor_last_seen"
              }[7d])
          ) / 3600
        '';
        threshold = { type = "gt"; params = [ 24 ]; };
        for = "15m";
        labels.notify = "once";
        summary = "The Z-Wave door sensor has not pinged Home Assistant in {{ humanize $values.A.Value }} hours";
      })

      (mkPromAlert {
        uid = "door-sensor-state-stuck";
        severity = "warning";
        title = "Door has not opened or closed in 7 days";
        expr = ''
          changes(hass_binary_sensor_state{
            hostname="homeassistant",
            entity="binary_sensor.main_door_sensor"
          }[7d])
        '';
        threshold = { type = "lt"; params = [ 1 ]; };
        for = "0s";
        labels.notify = "once";
        summary = "The door sensor has reported the same state for 7 days";
      })
    ])
  ];
}
