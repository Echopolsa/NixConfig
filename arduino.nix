# Arduino development on the host (added 2026-12-24).
#
# Why on the host and not in a VM: passing the Giga R1 (2341:0266) through to
# the AutoCad/FreeCad VMs made it stop answering ~20 s after VMware's reset,
# which stalled vmware-usbarbitrator and froze every VM's UI. The board
# enumerates fine natively (cdc_acm -> /dev/ttyACM0).
#
# arduino-cli is the same tool that runs headless on the BTT Pad 7 (arm64
# Linux), so sketches/build commands carry over when programming moves there.
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    arduino-ide # 2.x GUI (uses its own bundled arduino-cli underneath)
    arduino-cli # scriptable compile/upload; same workflow as on the Pad 7
    dfu-util    # Giga uploads go over USB DFU; the core also ships its own copy
  ];

  # Serial port (/dev/ttyACM*) belongs to group dialout.
  users.users.echo.extraGroups = [ "dialout" ];

  # Upload = the IDE "1200-baud touches" the port, the Giga re-enumerates as its
  # DFU bootloader (2341:0366) and dfu-util writes flash. That DFU device is a
  # raw USB node, root-only by default -> "Cannot open DFU device". Give the
  # logged-in user access to every Arduino-VID device (what Arduino's own
  # post_install.sh does, but scoped to the seat user instead of 0666).
  # 70- so it runs before 73-seat-late.rules applies uaccess (see sim-input.nix).
  services.udev.packages = [
    (pkgs.writeTextFile {
      name = "arduino-udev";
      destination = "/etc/udev/rules.d/70-arduino.rules";
      text = ''
        SUBSYSTEMS=="usb", ATTRS{idVendor}=="2341", TAG+="uaccess"
      '';
    })
  ];
}
