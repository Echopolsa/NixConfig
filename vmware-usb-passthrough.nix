# Switch the Netgear A8000 USB Wi-Fi adapter (0846:9060) between host and VMware VMs.
#
# Problem (2026-12-16): when the adapter re-enumerates (replug, or a VM/Windows
# resets it) the host's mt7921u driver binds it and NetworkManager starts using
# it. VMware then can't take it -> "The connection for the USB device 'NetGear
# Wireless_Device' was unsuccessful. Driver error." (vmware.log: failedStatus 4).
#
# We don't blacklist mt7921u because the adapter is sometimes wanted on the host.
# Instead, two commands:
#   sudo netgear-vm    -> release it from the host + restart vmware-usbarbitrator,
#                         then VM > Removable Devices > Connect
#   sudo netgear-host  -> (after disconnecting it in VMware) give it back to Linux
# The built-in Wi-Fi (wlo1) uses mt7921e, a different driver, so it is never touched.
{ pkgs, ... }:
let
  vid = "0846";
  pid = "9060";
  # Find the adapter's sysfs dir (e.g. /sys/bus/usb/devices/3-1) by vendor/product id,
  # because the port and interface name change depending on which USB socket is used.
  findDev = ''
    dev=""
    for d in /sys/bus/usb/devices/*; do
      [ -f "$d/idVendor" ] || continue
      if [ "$(cat "$d/idVendor")" = "${vid}" ] && [ "$(cat "$d/idProduct")" = "${pid}" ]; then
        dev="$d"; break
      fi
    done
    if [ -z "$dev" ]; then echo "Netgear adapter (${vid}:${pid}) not found. Is it plugged in?"; exit 1; fi
    intf="$(basename "$dev"):1.0"
  '';
  netgear-vm = pkgs.writeShellScriptBin "netgear-vm" ''
    set -u
    ${findDev}
    # Tell NetworkManager to let go of any Wi-Fi interface on this adapter first.
    for n in /sys/bus/usb/devices/$intf/net/*; do
      [ -e "$n" ] && ${pkgs.networkmanager}/bin/nmcli dev set "$(basename "$n")" managed no || true
    done
    if [ -e "/sys/bus/usb/devices/$intf/driver" ]; then
      echo -n "$intf" > /sys/bus/usb/drivers/mt7921u/unbind
      echo "Released from host driver."
    else
      echo "Already free of the host driver."
    fi
    # After the adapter drops out and reconnects, VMware's USB arbitrator can keep a stale
    # device entry (tries /dev/bus/usb/NNN/000) and still fail with "Driver error".
    # Restarting it forces a rescan. Running VMs keep running; other passed-through
    # USB devices may need reconnecting.
    systemctl restart vmware-usbarbitrator
    sleep 2
    echo "VMware USB arbitrator restarted. Now in VMware: VM > Removable Devices > NetGear Wireless_Device > Connect."
  '';
  netgear-host = pkgs.writeShellScriptBin "netgear-host" ''
    set -u
    ${findDev}
    if [ -e "/sys/bus/usb/devices/$intf/driver" ]; then
      echo "Already bound to $(basename "$(readlink "/sys/bus/usb/devices/$intf/driver")") (if that's usbfs, disconnect it in VMware first)."
      exit 0
    fi
    echo -n "$intf" > /sys/bus/usb/drivers/mt7921u/bind
    sleep 2
    for n in /sys/bus/usb/devices/$intf/net/*; do
      [ -e "$n" ] && ${pkgs.networkmanager}/bin/nmcli dev set "$(basename "$n")" managed yes || true
    done
    echo "Adapter is back on the host (NetworkManager manages it again)."
  '';
in
{
  environment.systemPackages = [ netgear-vm netgear-host ];
}
