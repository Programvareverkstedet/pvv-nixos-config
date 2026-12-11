{ ... }:
let
  sshdSessions = ''{job="systemd-journal", syslog_identifier="sshd-session"}'';
in {
  services.loki.recordingRules.sshd.rules = {
    "host:sshd_logins:count1m".expr = ''
      sum by (host, result, method, keytype) (
        count_over_time(
          ${sshdSessions}
          | result=~"Accepted|Failed" [1m] offset 2m
        )
      )
    '';

    "host_user:sshd_logins_accepted:count1m".expr = ''
      sum by (host, user, method, keytype) (
        count_over_time(
          ${sshdSessions}
          | result="Accepted" [1m] offset 2m
        )
      )
    '';
  };
}
