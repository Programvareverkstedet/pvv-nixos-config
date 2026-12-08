{ config, fp, lib, ... }:
{
  sops.defaultSopsFile = let
    secretsFilePath = fp /secrets/${config.networking.hostName}/${config.networking.hostName}.yaml;
  in lib.mkIf (builtins.pathExists secretsFilePath) secretsFilePath;

  sops.age = lib.mkIf (config.sops.secrets != { }) {
    sshKeyPaths = [ ];
    keyFile = "/var/lib/sops-nix/key.txt";
    generateKey = false;
  };

  security.audit = lib.mkIf (config.security.audit.enable && config.sops.secrets != { }) {
    rules = [
      # Read of files containing secrets.
      "-w /var/lib/sops-nix/key.txt -p r -k secrets"
      "-w /run/secrets -p r -k secrets"
    ];
  };
}
