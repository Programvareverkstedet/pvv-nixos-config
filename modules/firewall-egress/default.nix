{
  config,
  lib,
  ...
}:
let
  cfg = config.networking.firewall.egress;
in {
  options.networking.firewall.egress = let
    addressesType = with lib.types; coercedTo str lib.singleton (listOf str);

    denyEntryType = lib.types.submodule {
      options = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
        };
        enforce = lib.mkOption {
          type = lib.types.bool;
          default = cfg.enforce;
          defaultText = lib.literalExpression "config.networking.firewall.egress.enforce";
        };
        ipv4 = lib.mkOption {
          type = addressesType;
          default = [ ];
        };
        ipv6 = lib.mkOption {
          type = addressesType;
          default = [ ];
        };
      };
    };

    ruleType = lib.types.submodule {
      options = {
        ipv4 = lib.mkOption {
          type = addressesType;
          default = [ ];
        };
        ipv6 = lib.mkOption {
          type = addressesType;
          default = [ ];
        };
        tcpPorts = lib.mkOption {
          type = lib.types.listOf lib.types.port;
          default = [ ];
        };
        udpPorts = lib.mkOption {
          type = lib.types.listOf lib.types.port;
          default = [ ];
        };
      };
    };

    userType = lib.types.submodule {
      options = {
        uid = lib.mkOption { type = lib.types.ints.u32; };
        enforce = lib.mkOption {
          type = lib.types.bool;
          default = cfg.enforce;
          defaultText = lib.literalExpression "config.networking.firewall.egress.enforce";
        };
        allowLoopback = lib.mkOption {
          type = lib.types.bool;
          default = true;
        };
        allowedTCPPorts = lib.mkOption {
          type = lib.types.listOf lib.types.port;
          default = [ ];
          description = "Ports this user may connect to on any destination outside the denied ranges.";
        };
        allowedUDPPorts = lib.mkOption {
          type = lib.types.listOf lib.types.port;
          default = [ ];
          description = "Ports this user may connect to on any destination outside the denied ranges.";
        };
        allowedDestinations = lib.mkOption {
          type = lib.types.attrsOf ruleType;
          default = { };
          description = "Destinations this user may connect to, even within the denied ranges. The host-wide `allowedDestinations` do not apply to this user.";
        };
        deniedRanges = lib.mkOption {
          type = lib.types.attrsOf denyEntryType;
          default = { };
          description = "Denied destination ranges for this user, in addition to the host-wide ones.";
        };
      };
    };
  in {
    enable = lib.mkEnableOption "filtering of outbound connections";

    enforce = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Whether to reject connections to denied destinations.

        When false, they are only logged with the prefix "egress-would-deny: ".

        This is the default for every `deniedRanges` entry and every `byUser` user, which can override it.
      '';
    };

    deniedRanges = lib.mkOption {
      type = lib.types.attrsOf denyEntryType;
      default = { };
      description = ''
        Denied destination ranges.

        Note that these may be overridden by `allowedDestinations`, both host-wide and in `byUser`.
      '';
    };

    allowedDestinations = lib.mkOption {
      type = lib.types.attrsOf ruleType;
      default = { };
      description = "Exceptions within the denied ranges.";
    };

    byUser = lib.mkOption {
      type = lib.types.attrsOf userType;
      default = { };
      description = ''
        Users with their own default-deny chain. The host-wide `allowedDestinations` don't apply to them, but the host-wide `deniedRanges` do.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    networking.nftables.tables."egress" = {
      family = "inet";
      content = let
        # renderList :: [a] -> String
        renderList = xs: "{ ${lib.concatMapStringsSep ", " toString xs} }";

        # entriesWith :: Bool -> [DenyEntry] -> [DenyEntry]
        entriesWith = enforce: lib.filter (entry: entry.enable && entry.enforce == enforce);

        # denySet :: String -> String -> [DenyEntry] -> String
        denySet = name: family: entries: let
          addresses = lib.concatMap (entry: entry.${family}) entries;
        in ''
          set ${name} {
            type ${family}_addr
            flags interval
            auto-merge
            ${lib.optionalString (addresses != [ ]) "elements = ${renderList addresses}"}
          }
        '';
        # denyChain :: Bool -> String
        denyChain = enforce: if enforce then "deny-reject" else "deny-log";

        # destinationMatches :: Rule -> [String]
        destinationMatches = rule:
          lib.optional (rule.ipv4 != [ ]) "ip daddr ${renderList rule.ipv4}"
          ++ lib.optional (rule.ipv6 != [ ]) "ip6 daddr ${renderList rule.ipv6}";

        # portMatches :: Rule -> [String]
        portMatches = rule:
          if rule.tcpPorts == [ ] && rule.udpPorts == [ ]
            then [ "" ]
            else
              lib.optional (rule.tcpPorts != [ ]) "tcp dport ${renderList rule.tcpPorts}"
              ++ lib.optional (rule.udpPorts != [ ]) "udp dport ${renderList rule.udpPorts}";

        # renderRule :: String -> Rule -> [String]
        renderRule = name: rule:
          lib.mapCartesianProduct ({ destination, port }:
            lib.concatStringsSep " " (lib.filter (word: word != "") [
              destination
              port
              "accept"
              ''comment "${name}"''
            ])
          ) {
            destination = destinationMatches rule;
            port = portMatches rule;
          };

        # renderUserChain :: String -> User -> String
        renderUserChain = name: user: let
          entries = lib.attrValues cfg.deniedRanges ++ lib.attrValues user.deniedRanges;
        in ''
          ${denySet "user-${name}-deny-enforced-v4" "ipv4" (entriesWith true entries)}
          ${denySet "user-${name}-deny-enforced-v6" "ipv6" (entriesWith true entries)}
          ${denySet "user-${name}-deny-logged-v4" "ipv4" (entriesWith false entries)}
          ${denySet "user-${name}-deny-logged-v6" "ipv6" (entriesWith false entries)}

          chain user-${name} {
            ${lib.optionalString user.allowLoopback "oif lo accept"}
            ${lib.concatStringsSep "\n" (lib.concatLists (lib.mapAttrsToList renderRule user.allowedDestinations))}
            ip daddr @user-${name}-deny-enforced-v4 jump deny-reject
            ip6 daddr @user-${name}-deny-enforced-v6 jump deny-reject
            ip daddr @user-${name}-deny-logged-v4 jump ${denyChain user.enforce}
            ip6 daddr @user-${name}-deny-logged-v6 jump ${denyChain user.enforce}
            ${lib.optionalString (user.allowedTCPPorts != [ ]) "tcp dport ${renderList user.allowedTCPPorts} accept"}
            ${lib.optionalString (user.allowedUDPPorts != [ ]) "udp dport ${renderList user.allowedUDPPorts} accept"}
            jump ${denyChain user.enforce}
          }
        '';
      in ''
        ${denySet "deny-enforced-v4" "ipv4" (entriesWith true (lib.attrValues cfg.deniedRanges))}
        ${denySet "deny-enforced-v6" "ipv6" (entriesWith true (lib.attrValues cfg.deniedRanges))}
        ${denySet "deny-logged-v4" "ipv4" (entriesWith false (lib.attrValues cfg.deniedRanges))}
        ${denySet "deny-logged-v6" "ipv6" (entriesWith false (lib.attrValues cfg.deniedRanges))}

        chain output {
          type filter hook output priority filter; policy accept;
          ct state established,related accept
          icmpv6 type { nd-router-solicit, nd-neighbor-solicit, nd-neighbor-advert } accept

          ${lib.concatStringsSep "\n" (
            lib.mapAttrsToList (name: user: "meta skuid ${toString user.uid} jump user-${name}") cfg.byUser
          )}

          oif lo accept
          ${lib.concatStringsSep "\n" (lib.concatLists (lib.mapAttrsToList renderRule cfg.allowedDestinations))}

          ip daddr @deny-enforced-v4 jump deny-reject
          ip6 daddr @deny-enforced-v6 jump deny-reject
          ip daddr @deny-logged-v4 jump deny-log
          ip6 daddr @deny-logged-v6 jump deny-log
        }

        ${lib.concatStringsSep "\n" (lib.mapAttrsToList renderUserChain cfg.byUser)}

        chain deny-log {
          ct state invalid accept
          counter
          limit rate 10/minute burst 50 packets log prefix "egress-would-deny: " flags skuid level info
          accept
        }

        chain deny-reject {
          ct state invalid drop
          counter
          limit rate 10/minute burst 50 packets log prefix "egress-deny: " flags skuid level info
          meta l4proto tcp reject with tcp reset
          reject with icmpx admin-prohibited
        }
      '';
    };
  };
}
