{ config, values, ... }:
let
  uid = toString config.users.users.wwwrun.uid;
  inherit (values.hosts) bekkalokk microbel ildkule gluttony;
  inherit (values.services) mysql postgres;
in
{
  networking.nftables.tables."userweb-egress" = {
    family = "inet";
    content = ''
      set pvv-ipv4 {
        type ipv4_addr
        flags interval
        elements = { ${values.ipv4-space}, ${ildkule.ipv4}, ${gluttony.ipv4} }
      }

      set pvv-ipv6 {
        type ipv6_addr
        flags interval
        elements = { ${values.ipv6-space}, ${ildkule.ipv6}, ${gluttony.ipv6} }
      }

      chain output {
        type filter hook output priority filter; policy accept;
        meta skuid ${uid} jump wwwrun
      }

      chain wwwrun {
        ct state established,related accept
        icmpv6 type { nd-router-solicit, nd-neighbor-solicit, nd-neighbor-advert } accept

        ip daddr 127.0.0.53 meta l4proto { tcp, udp } th dport 53 accept
        ip daddr 127.0.0.0/8 jump deny
        ip6 daddr ::1 jump deny

        ip daddr ${mysql.ipv4} tcp dport 3306 accept
        ip6 daddr ${mysql.ipv6} tcp dport 3306 accept
        ip daddr ${postgres.ipv4} tcp dport 5432 accept
        ip6 daddr ${postgres.ipv6} tcp dport 5432 accept
        ip daddr ${bekkalokk.ipv4} tcp dport { 80, 443 } accept
        ip6 daddr ${bekkalokk.ipv6} tcp dport { 80, 443 } accept
        ip daddr ${microbel.ipv4} tcp dport { 465, 587 } jump allow-mail
        ip6 daddr ${microbel.ipv6} tcp dport { 465, 587 } jump allow-mail

        ip daddr @pvv-ipv4 jump deny
        ip6 daddr @pvv-ipv6 jump deny
      }

      chain allow-mail {
        limit rate 20/second burst 100 packets log prefix "userweb-egress-mail: " level info
        accept
      }

      chain deny {
        limit rate 10/minute burst 20 packets log prefix "userweb-egress-deny: " level info
        meta l4proto tcp reject with tcp reset
        reject with icmpx admin-prohibited
      }
    '';
  };
}
