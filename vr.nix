# Quest 2 VR streaming via WiVRn (OpenXR runtime), for BeamNG native Linux build.
# Added 2026-12-15.
{ config, pkgs, ... }:
let
  unstable = import <nixos-unstable> { config.allowUnfree = true; };
  # From unstable: the Quest client app (Meta store / sideload) tracks the
  # latest WiVRn release, and client + server versions must match.
  wivrnPkg = unstable.wivrn;
in
{
  services.wivrn = {
    enable = true;
    package = wivrnPkg;
    openFirewall = true;     # TCP+UDP 9757 so the headset can reach the PC
    highPriority = true;     # lets the compositor run at high priority (smoother reprojection)
    autoStart = false;       # start it only when you want VR: `systemctl --user start wivrn`
    steam.importOXRRuntimes = true; # makes the WiVRn runtime visible inside Steam's Proton sandbox
  };

  # Make WiVRn the system-wide OpenXR runtime, so games (and Proton) find it
  # without a per-user active_runtime.json.
  environment.etc."xdg/openxr/1/active_runtime.json".source =
    "${wivrnPkg}/share/openxr/1/openxr_wivrn.json";

  # No Proton needed: BeamNG's native Linux build (Vulkan) does OpenXR VR itself.
  # Steam launch options for BeamNG:
  #   OXR_PARALLEL_VIEWS=1 PRESSURE_VESSEL_FILESYSTEMS_RW=$XDG_RUNTIME_DIR/wivrn/comp_ipc %command%
}
