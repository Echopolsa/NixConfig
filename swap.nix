# Swap for the host (added 2026-12-23).
# Why: host had zero swap and hard-froze at 12:16 with ~20 GB pinned to two
# VMware VMs (TIA 12 GB + ACADE 8 GB) on a 30 GB machine. Swap gives the
# kernel somewhere to push idle pages instead of locking up.
{ ... }:
{
  # 16 GiB swap file on the ext4 root (/dev/sda3). NixOS creates and
  # formats it automatically on the next switch (size is in MiB).
  # hardware-configuration.nix has `swapDevices = [ ];`; lists merge, so this adds to it.
  swapDevices = [
    { device = "/var/lib/swapfile"; size = 16 * 1024; }
  ];

  # Prefer keeping RAM (incl. VM guest memory) resident; use swap mainly as
  # a safety net under real pressure rather than swapping eagerly (default 60).
  boot.kernel.sysctl."vm.swappiness" = 10;
}
