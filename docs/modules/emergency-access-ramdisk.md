# Emergency access ramdisk

This is a NixOS module for running an alternative SSH daemon in a ramdisk, which might be useful in a situation
where the host's disks have died.

The ramdisk is built from the module options, so you may add extra packages and binaries to it. Be careful not
to add to many, as they are all statically linked and live permanently in RAM while the machine is operating.
The service is exempt from OOM, and logs directly to the kernel log instead of journald.

## Usage

```nix
services.emergency-access-ramdisk = {
  enable = true;

  # Defaults to 22222, gets automatically opened in the firewall.
  port = 22222;

  # Defaults to the keys of `root` and every user in the `wheel` group.
  authorizedKeys = [ "ssh-ed25519 AAAA... someone@pvv" ];

  # Extra packages to put in the ramdisk. Everything here comes from `pkgs.pkgsStatic`.
  # Some tools (tmux, lsblk, sgdisk, smartctl, busybox, fsck for the filesystems in use, ...) are
  # included by default.
  packages = {
    # i.e. `pkgs.pkgsStatic.strace`
    strace = { };

    # Only copy these binaries, leave the rest. Particularly useful if the binaries are large due to lots of dependencies.
    lvm2.binaries = [ "lvs" "pvs" ];

    # Omit one of the defaults
    tmux.enable = false;
  };

  # Extra files to put in the image, relative to `/`.
  files."etc/motd".text = "Ferdig innrammet";

  # Extra sshd_config settings.
  sshdSettings.LogLevel = "VERBOSE";
};
```

Then log in on the emergency port:

```console
$ ssh -p 22222 root@my-host
[emergency@my-host:~]# lsblk
```

Inside the ramdisk ,the host's filesystem is mounted at `/host`, but be careful to touch it if the disks are dead.
You may try to run something in the hosts normal environment by using `on-host <command>` (or just `on-host` for a shell).
Note that this will run the ramdisk version of the command unless you specify a full path to the command.

When the system is rebuilt, the new image is swapped in atomically, and open sessions are kept alive.
