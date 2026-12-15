# Sim-racing input devices. Added 2026-12-15.
{ config, pkgs, ... }:
{
  # Thrustmaster T300RS (044f:b66e) force feedback. Mainline only has
  # hid-thrustmaster (mode-switch init); the wheel then binds to hid-generic:
  # inputs work but there's no FFB (BeamNG: "does not support constant haptic
  # effects"). hid-tmff2 is the out-of-tree driver with T300RS FFB support.
  # Built against whatever boot.kernelPackages is set to in configuration.nix.
  boot.extraModulePackages = [ config.boot.kernelPackages.hid-tmff2 ];
  # Package is hid-tmff2, but the FFB module inside it is hid-tmff-new.
  boot.kernelModules = [ "hid-tmff-new" ];

  # ODDOR USB handbrake (VID:PID 8888:8888, "Vitaly [mega_mozg] Naidentsev").
  # It reports a single axis (ABS_THROTTLE) and no buttons, so udev's
  # input_id doesn't classify it as a joystick -> no `uaccess` tag -> the
  # logged-in user can't open /dev/input/eventN and games (BeamNG via SDL)
  # never see it. Force the joystick classification + uaccess.
  #
  # Shipped as a 70- rules file (not services.udev.extraRules, which lands in
  # 99-local.rules) so it runs BEFORE 73-seat-late.rules applies uaccess ACLs.
  services.udev.packages = [
    (pkgs.writeTextFile {
      name = "oddor-handbrake-udev";
      destination = "/etc/udev/rules.d/70-oddor-handbrake.rules";
      text = ''
        SUBSYSTEM=="input", ATTRS{idVendor}=="8888", ATTRS{idProduct}=="8888", ENV{ID_INPUT_JOYSTICK}="1", TAG+="uaccess"
      '';
    })
  ];
}
