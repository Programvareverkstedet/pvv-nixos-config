{ config, lib, pkgs, ... }:
let
  cfg = config.services.loki.recordingRules;
in {
  imports = [
    ./sshd.nix
    ./web.nix
  ];

  options.services.loki.recordingRules = lib.mkOption {
    default = { };
    type = lib.types.attrsOf (lib.types.submodule {
      options = {
        interval = lib.mkOption {
          type = lib.types.str;
          default = "1m";
          description = "How often the rule group is evaluated.";
        };
        rules = lib.mkOption {
          type = lib.types.attrsOf (lib.types.submodule {
            options = {
              expr = lib.mkOption {
                type = lib.types.str;
                description = "LogQL metric query.";
              };
              labels = lib.mkOption {
                type = with lib.types; attrsOf str;
                default = { };
                description = "Extra labels added to the recorded series.";
              };
            };
          });
        };
      };
    });
  };

  config.services.loki.configuration.ruler.storage = lib.mkIf (cfg != { }) {
    type = "local";
    local.directory = let
      groupFiles = lib.mapAttrs (name: group: (pkgs.formats.json { }).generate "loki-rules-${name}.json" {
        groups = [{
          inherit name;
          inherit (group) interval;
          rules = lib.mapAttrsToList (record: rule: {
            inherit record;
            inherit (rule) expr;
          } // lib.optionalAttrs (rule.labels != { }) { inherit (rule) labels; }) group.rules;
        }];
      }) cfg;
    in pkgs.runCommand "loki-recording-rules" {
      nativeBuildInputs = [ config.services.loki.package ];
    } ''
      mkdir -p $out/fake
      ${lib.concatStringsSep "\n" (lib.mapAttrsToList (name: file: "cp ${file} $out/fake/${name}.json") groupFiles)}
      lokitool rules check $out/fake/*.json
    '';
  };
}
