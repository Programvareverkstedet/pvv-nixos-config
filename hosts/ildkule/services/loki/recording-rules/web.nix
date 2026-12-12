{ lib, values, ... }:
let
  externalOnly = lib.concatMapStringsSep " " (range: ''| remote != ip("${range}")'') [
    values.ipv4-space
    values.ipv6-space
    values.hosts.ildkule.ipv4
    values.hosts.ildkule.ipv6
    values.hosts.gluttony.ipv4
    values.hosts.gluttony.ipv6
  ];

  accessLogs = ''{job=~"nginx-access|apache-list.pvv.org-access"}'';
  serverLabel = ''
    | label_format server=`
      {{- if .server -}}
        {{ .server }}
      {{- else if eq .job "apache-list.pvv.org-access" -}}
        list.pvv.org
      {{- else -}}
        unknown
      {{- end -}}
    `'';
in {
  services.loki.recordingRules.web.rules = {
    "server:http_requests:count1m".expr = ''
      sum by (host, job, server, status) (
        count_over_time(
          ${accessLogs}
          | json server="server", status="status", remote="remote"
          ${externalOnly}
          ${serverLabel}
          [1m] offset 2m
        )
      )
    '';

    "server:http_response_bytes:sum1m".expr = ''
      sum by (host, job, server) (
        sum_over_time(
          ${accessLogs}
          | json server="server", bytes="bytes", remote="remote"
          ${externalOnly}
          ${serverLabel}
          | unwrap bytes | __error__=""
          [1m] offset 2m
        )
      )
    '';

    "user:userweb_requests:count1m".expr = ''
      sum by (user, status_class) (
        count_over_time(
          {host="temmie", job="httpd-access"}
          | json user="[\"userweb-user\"]", status="status", remote="remote"
          ${externalOnly}
          | label_format
              user=`{{ if not (or (eq .status "403") (eq .status "404")) }}{{ .user }}{{ end }}`,
              status_class=`{{ substr 0 1 .status }}xx`
          [1m] offset 2m
        )
      )
    '';
  };
}
