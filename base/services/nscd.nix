{ lib, ... }:
{
  systemd.services.nscd = {
    stopIfChanged = lib.mkDefault false;
    serviceConfig = {
      ManagedOOMPreference = lib.mkDefault "avoid";
      # Some sandboxed units bind-mount /run/nscd.
      # If this inode is deleted and recreated, the bindmount
      # will not be updated within the sandbox, so the services
      # are talking to dead sockets. Reusing the same inode
      # fixes that issue.
      RuntimeDirectoryPreserve = lib.mkDefault "restart";
    };
  };
}
