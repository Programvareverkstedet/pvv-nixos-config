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
        enableLogging = lib.mkOption {
          type = with lib.types; nullOr bool;
          default = null;
          description = ''
            Whether to log rejected connections to this range.

            When null, it defaults to `byUser` or host-wide `enableLogging` depending on context.
          '';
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
        enableLogging = lib.mkOption {
          type = lib.types.bool;
          default = cfg.enableLogging;
          defaultText = lib.literalExpression "config.networking.firewall.egress.enableLogging";
          description = "Whether to log rejected connections from this user.";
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

    enableLogging = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Whether to log rejected connections.

        This has no effect on connections that are not enforced, those are always logged.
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
    networking.nftables.tables."pvv-nixos-fw-egress" = {
      family = "inet";
      content = let
        # renderList :: [a] -> String
        renderList = xs: "{ ${lib.concatMapStringsSep ", " toString xs} }";

        # renderBlock :: String -> [String] -> String
        renderBlock = header: lines: ''
          ${header} {
          ${lib.concatMapStringsSep "\n" (line: "  ${line}") lines}
          }
        '';

        # renderSection :: String -> [String] -> String
        renderSection = title: blocks: let
          border = lib.concatStrings (lib.genList (_: "#") (lib.stringLength title + 4));
        in lib.concatStringsSep "\n" ([
          ''
            ${border}
            # ${title} #
            ${border}
          ''
        ] ++ blocks);

        # denySet :: String -> String -> [DenyEntry] -> String
        denySet = name: family: entries: let
          addresses = lib.concatMap (entry: entry.${family}) entries;
        in renderBlock "set ${name}" ([
          "type ${family}_addr"
          "flags interval"
          "auto-merge"
        ] ++ lib.optional (addresses != [ ]) "elements = ${renderList addresses}");

        # denyChain :: { enforce :: Bool, enableLogging :: Bool } -> String
        denyChain = { enforce, enableLogging, ... }:
          if !enforce then "deny-log"
          else if enableLogging then "deny-reject"
          else "deny-reject-silent";

        # renderDeniedRanges :: String -> [DenyEntry] -> { sets :: [String], jumps :: [String] }
        renderDeniedRanges = prefix: entries: let
          entriesByChain = lib.groupBy denyChain (lib.filter (entry: entry.enable) entries);

          groups = lib.optionals (entriesByChain ? deny-reject-silent) [
            { set = "${prefix}deny-enforced-silent"; chain = "deny-reject-silent"; }
          ] ++ [
            { set = "${prefix}deny-enforced"; chain = "deny-reject"; }
            { set = "${prefix}deny-logged"; chain = "deny-log"; }
          ];
        in {
          sets = lib.concatMap ({ set, chain }: let
            entries = entriesByChain.${chain} or [ ];
          in [
            (denySet "${set}-v4" "ipv4" entries)
            (denySet "${set}-v6" "ipv6" entries)
          ]) groups;

          jumps = lib.concatMap ({ set, chain }: [
            "ip daddr @${set}-v4 jump ${chain}"
            "ip6 daddr @${set}-v6 jump ${chain}"
          ]) groups;
        };

        # withLoggingDefault :: Bool -> DenyEntry -> DenyEntry
        withLoggingDefault = default: entry: entry // {
          enableLogging = if entry.enableLogging != null then entry.enableLogging else default;
        };

        hostDeniedRanges = renderDeniedRanges "" (
          map (withLoggingDefault cfg.enableLogging) (lib.attrValues cfg.deniedRanges)
        );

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

        # renderRules :: AttrsOf Rule -> [String]
        renderRules = rules: lib.concatLists (lib.mapAttrsToList renderRule rules);

        # renderUser :: String -> User -> String
        renderUser = name: user: let
          deniedRanges = renderDeniedRanges "user-${name}-" (
            map
              (entry: withLoggingDefault user.enableLogging entry // { enforce = entry.enforce || user.enforce; })
              (lib.attrValues cfg.deniedRanges ++ lib.attrValues user.deniedRanges)
          );
        in renderSection "User: ${name}" (deniedRanges.sets ++ [
          (renderBlock "chain user-${name}" (
            lib.optional user.allowLoopback "oif lo accept"
            ++ renderRules user.allowedDestinations
            ++ deniedRanges.jumps
            ++ lib.optional (user.allowedTCPPorts != [ ]) "tcp dport ${renderList user.allowedTCPPorts} accept"
            ++ lib.optional (user.allowedUDPPorts != [ ]) "udp dport ${renderList user.allowedUDPPorts} accept"
            ++ [ "jump ${denyChain user}" ]
          ))
        ]);

        outputChain = renderBlock "chain output" (
          [
            "type filter hook output priority filter; policy accept;"
            "ct state established,related accept"
            "icmpv6 type { nd-router-solicit, nd-neighbor-solicit, nd-neighbor-advert } accept"
          ]
          ++ lib.mapAttrsToList (name: user: "meta skuid ${toString user.uid} jump user-${name}") cfg.byUser
          ++ [ "oif lo accept" ]
          ++ renderRules cfg.allowedDestinations
          ++ hostDeniedRanges.jumps
        );
      in ''
        ${lib.concatStringsSep "\n" (
          [ (renderSection "Hostwide + Jump Table" (hostDeniedRanges.sets ++ [ outputChain ])) ]
          ++ lib.mapAttrsToList renderUser cfg.byUser
        )}
        ${renderSection "Deny Actions" [ ]}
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

        chain deny-reject-silent {
          ct state invalid drop
          counter
          meta l4proto tcp reject with tcp reset
          reject with icmpx admin-prohibited
        }
      '';
    };
  };
}
