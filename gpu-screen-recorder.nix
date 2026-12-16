# Instant replay (ShadowPlay-style) via GPU Screen Recorder + its overlay UI.
# Added 2026-12-15.
#
# Usage: Alt+Z opens the overlay. In it, turn on Replay, set the buffer length
# and enable "start on system startup" so the buffer always runs. Then press
# the "save replay" hotkey (shown in the overlay) after something good happens.
# Clips go to ~/Videos.
{ config, pkgs, ... }:
let
  # The overlay UI (gpu-screen-recorder-ui) is only packaged in nixos-unstable,
  # and 25.11's NixOS module has no `ui` option, so both come from unstable.
  # Built from unstable on purpose: these are standalone programs (unlike WiVRn,
  # nothing loads them into a stable-built process), so a newer glibc is fine.
  unstable = import <nixos-unstable> { config.allowUnfree = true; };
in
{
  # Swap 25.11's module for unstable's: same option names, plus `ui`.
  disabledModules = [ "programs/gpu-screen-recorder.nix" ];
  imports = [ <nixos-unstable/nixos/modules/programs/gpu-screen-recorder.nix> ];

  programs.gpu-screen-recorder = {
    # Recorder (6.x from unstable) plus the gsr-kms-server wrapper
    # (cap_sys_admin). That wrapper lets it capture the screen directly from
    # the GPU (KMS), with no GNOME share prompt each time.
    enable = true;
    package = unstable.gpu-screen-recorder;

    # Overlay (Alt+Z) plus the gsr-global-hotkeys wrapper (cap_setuid). The
    # hotkeys read keyboard input directly, so they work in fullscreen games
    # on Wayland, where normal apps can't grab global shortcuts.
    ui = {
      enable = true;
      package = unstable.gpu-screen-recorder-ui;
      notifPackage = unstable.gpu-screen-recorder-notification;
    };
  };

  # The overlay's "start on system startup" toggle runs
  # `systemctl --user enable gpu-screen-recorder-ui.service`, but the nixpkgs
  # package doesn't ship that unit, so define it here. Started with the desktop
  # session, so Alt+Z and the replay buffer are ready after login.
  systemd.user.services.gpu-screen-recorder-ui = {
    description = "GPU Screen Recorder UI (overlay + replay hotkeys)";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      # /run/current-system/sw/bin/gsr-ui is the module's wrapped build, which
      # knows where the setcap wrappers live.
      ExecStart = "/run/current-system/sw/bin/gsr-ui launch-daemon";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
}
