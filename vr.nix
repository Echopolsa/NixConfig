# Quest 2 VR streaming via WiVRn (OpenXR runtime), for BeamNG native Linux build.
# Added 2026-12-15.
{ config, pkgs, ... }:
let
  unstable = import <nixos-unstable> { config.allowUnfree = true; };
  # The Quest app (Meta store) tracks the latest WiVRn release, and client +
  # server versions must match ("incompatible server version" otherwise).
  # nixpkgs unstable only has 26.9, so override it to 26.11 (2026-11-28).
  # WiVRn builds against a pinned, patched Monado commit; it's listed in the
  # source's `monado-rev` file and must be bumped together with the version.
  # When nixpkgs catches up (check: nix-instantiate --eval -E
  # '(import <nixos-unstable> {}).wivrn.version'), go back to plain unstable.wivrn.
  wivrnPkg = unstable.wivrn.overrideAttrs (final: prev: {
    version = "26.11";
    src = pkgs.fetchFromGitHub {
      owner = "wivrn";
      repo = "wivrn";
      rev = "v${final.version}";
      hash = "sha256-eJZPjkQE+8+4pgpxsih61uTZ0IhVb+BGtPw8deR2C/I=";
    };
    monado = pkgs.applyPatches {
      src = pkgs.fetchFromGitLab {
        domain = "gitlab.freedesktop.org";
        owner = "monado";
        repo = "monado";
        rev = "8b259763fdd23c46592fd4cdd30b4eea997d4b70";
        hash = "sha256-yGkuD2jAG/ACSGkH1Cz8o23wHLtEqtNCUe2kS5OyC68=";
      };
      postPatch = ''
        ${final.src}/patches/apply.sh ${final.src}/patches/monado/*
      '';
    };
  });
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
