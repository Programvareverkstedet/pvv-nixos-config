{
  config,
  pkgs,
  lib,
  inputs,
  fp,
  ...
}:

{
  imports = [
    (fp /users)
    (fp /modules/snakeoil-certs.nix)

    ./mitigations.nix

    ./hardening.nix
    ./networking.nix
    ./nix.nix
    ./programs.nix
    ./sops.nix
    ./vm.nix

    ./services/acme.nix
    ./services/auditd.nix
    ./services/auto-upgrade.nix
    ./services/cadvisor.nix
    ./services/dbus.nix
    ./services/fail2ban.nix
    ./services/fluent-bit.nix
    ./services/fwupd.nix
    ./services/journald-upload.nix
    ./services/logrotate.nix
    ./services/nginx
    ./services/nscd.nix
    ./services/nullmailer.nix
    ./services/openssh.nix
    ./services/polkit.nix
    ./services/prometheus-flake-input-exporter.nix
    ./services/prometheus-node-exporter.nix
    ./services/prometheus-smartctl-exporter.nix
    ./services/prometheus-systemd-exporter.nix
    ./services/roowho2.nix
    ./services/rsyslogd.nix
    ./services/smartd.nix
    ./services/systemd-resolved.nix
    ./services/thermald.nix
    ./services/timesyncd.nix
    ./services/uptimed.nix
    ./services/usbguard.nix
    ./services/userborn.nix
    ./services/userdbd.nix
  ];

  system.nixos.tags = lib.optionals (inputs.self.sourceInfo ? dirtyRev) [ "dirty" ];

  specialisation."auto-upgrade".configuration = {
    system.nixos.tags = [ "auto" ];
  };

  boot.tmp.cleanOnBoot = lib.mkDefault true;
  boot.kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;

  boot.loader.systemd-boot.enable = lib.mkDefault true;
  boot.loader.efi.canTouchEfiVariables = lib.mkDefault true;

  zramSwap.enable = lib.mkDefault (config.swapDevices == [ ]);
  boot.zswap.enable = lib.mkDefault (config.swapDevices != [ ]);

  services.btrfs.autoScrub.enable = lib.mkDefault (lib.any ({ fsType, ... }: fsType == "btrfs") (lib.attrValues config.fileSystems));

  time.timeZone = "Europe/Oslo";

  i18n.defaultLocale = "en_US.UTF-8";
  console = {
    font = "Lat2-Terminus16";
    keyMap = "no";
  };

  # Don't install the /lib/ld-linux.so.2 stub
  environment.ldso32 = null;

  # .bash_profile already works, but lets also use .bashrc like literally every other distro
  # https://man.archlinux.org/man/core/bash/bash.1.en#INVOCATION
  # home-manager usually handles this for you: https://github.com/nix-community/home-manager/blob/22a36aa709de7dd42b562a433b9cefecf104a6ee/modules/programs/bash.nix#L203-L209
  # btw, programs.bash.shellInit just goes into environment.shellInit which in turn goes into /etc/profile, spooky shit
  programs.bash.shellInit = ''
    if [ -n "''${BASH_VERSION:-}" ]; then
      if [[ ! -f ~/.bash_profile && ! -f ~/.bash_login ]]; then
       [[ -f ~/.bashrc ]] && . ~/.bashrc
      fi
    fi
  '';

  security.sudo.execWheelOnly = true;
  security.sudo.extraConfig = ''
    Defaults lecture = never
  '';

  # These are servers, sleep is for the weak
  systemd.sleep.settings.Sleep = {
    AllowSuspend = lib.mkDefault false;
    AllowHibernation = lib.mkDefault false;
  };

  systemd.slices."system-monitoring" = {
    description = "Monitoring related services";
    sliceConfig.ManagedOOMPreference = "avoid";
  };

  systemd.slices."system-maintenance" = {
    description = "Scheduled maintenance jobs";
    sliceConfig = {
      CPUWeight = lib.mkDefault 20;
    };
  };

  systemd.services.systemd-tmpfiles-clean.serviceConfig.Slice = "system-maintenance.slice";
  systemd.services.fstrim = lib.mkIf config.services.fstrim.enable {
    serviceConfig.Slice = "system-maintenance.slice";
  };

  systemd.oomd = {
    enableSystemSlice = lib.mkDefault true;
    enableUserSlices = lib.mkDefault true;
  };

  systemd.settings.Manager.RuntimeWatchdogSec = "1min";
  boot.kernel.sysctl."kernel.panic" = lib.mkDefault 60;

  # users.mutableUsers = lib.mkDefault false;

  users.users.root.initialHashedPassword = "$y$j9T$ahP6GAdttD17OMBo7Yqeh.$Ad7qBcFvTL7HrJ9uTtrQzksN3220Nj9t/CrP6DwgK34"; # generated using mkpasswd, see huttiheita root on vaultwarden

  users.groups."drift".name = "drift";

  # Trusted users on the nix builder machines
  users.groups."nix-builder-users".name = "nix-builder-users";
}
