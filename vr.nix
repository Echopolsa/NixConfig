# Quest 2 VR streaming via WiVRn (OpenXR runtime), for BeamNG under Proton.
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

  # GE-Proton as an extra Steam compatibility tool (shows up in the Proton list).
  programs.steam.extraCompatPackages = [ unstable.proton-ge-bin ];
}
