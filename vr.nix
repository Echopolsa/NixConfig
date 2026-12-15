# Quest 2 VR streaming via WiVRn (OpenXR runtime), for BeamNG native Linux build.
# Added 2026-12-15.
{ config, pkgs, ... }:
let
  # The Quest app (Meta store) tracks the latest WiVRn release, and client +
  # server versions must match ("incompatible server version" otherwise).
  # nixpkgs only had 26.9, so override it to 26.11 (2026-11-28).
  # WiVRn builds against a pinned, patched Monado commit; it's listed in the
  # source's `monado-rev` file and must be bumped together with the version.
  #
  # Built from STABLE pkgs on purpose: the game loads libopenxr_wivrn.so into
  # its own process, which uses Steam's (stable, glibc 2.40) libc. An
  # unstable-built WiVRn needs glibc 2.43 -> BeamNG gets
  # XR_ERROR_RUNTIME_UNAVAILABLE. Keep WiVRn on the same channel as Steam.
  wivrnPkg = pkgs.wivrn.overrideAttrs (final: prev: {
    version = "26.11";
    # 26.11 needs hexdump at build time; the stable (26.2.3) recipe lacks it.
    nativeBuildInputs = prev.nativeBuildInputs ++ [ pkgs.hexdump ];
    # Dashboard GUI (pairing, USB connect): 26.11 also needs kirigami-addons.
    buildInputs = prev.buildInputs ++ [ pkgs.kdePackages.kirigami-addons ];
    # The dashboard's configure step checks for the kirigami QML modules only in
    # Qt's own dir and WiVRn's install dir; on Nix they live in their own store
    # paths, so the REQUIRED check fails even though they exist. They're runtime
    # deps (wrapQtApp adds their QML paths to the dashboard), so make the check
    # non-fatal.
    postPatch = (prev.postPatch or "") + ''
      sed -i 's/ecm_find_qmlmodule(\(org\.kde\.[a-z.]*\) REQUIRED)/ecm_find_qmlmodule(\1)/' dashboard/CMakeLists.txt
    '';
    cmakeFlags = (builtins.filter (f: !(pkgs.lib.hasInfix "GIT_DESC" f)) prev.cmakeFlags)
      ++ [
        # 26.x renamed GIT_DESC -> GIT_TAG (no .git in the source tarball).
        (pkgs.lib.cmakeFeature "GIT_TAG" "v${final.version}")
      ];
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

  # adb on the PATH for wired (USB) streaming troubleshooting. The dashboard
  # brings its own adb and handles USB connect itself; device permissions come
  # from systemd 258's built-in uaccess rule for adb interfaces (needs the
  # Quest in developer mode + "Allow USB debugging" accepted in the headset).
  programs.adb.enable = true;

  # WayVR (formerly WlxOverlay-S): shows desktop monitors as panels in VR.
  # Run `wayvr` while the headset is connected; GNOME asks which screens to share.
  # From stable for the same glibc reason as WiVRn above.
  environment.systemPackages = [ pkgs.wayvr ];

  # No Proton needed: BeamNG's native Linux build (Vulkan) does OpenXR VR itself.
  # Steam launch options for BeamNG:
  #   OXR_PARALLEL_VIEWS=1 PRESSURE_VESSEL_FILESYSTEMS_RW=$XDG_RUNTIME_DIR/wivrn/comp_ipc %command% -vulkan -vr
}
