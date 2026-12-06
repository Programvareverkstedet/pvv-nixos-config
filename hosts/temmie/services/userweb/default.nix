{
  imports = [
    ./audit.nix
    ./denied-paths.nix
    ./egress-firewall.nix
    ./fluent-bit.nix
    ./httpd.nix
    ./log-processor.nix
    ./mail.nix
    ./module.nix
    ./nginx.nix
    ./packages.nix
    ./passwd-sync.nix
  ];
}
