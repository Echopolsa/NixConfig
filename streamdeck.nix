# Stream Deck XL on Linux via streamdeck-ui (added 2026-12-26).
#
# Layout is ported from the Windows Elgato "Default Profile" (ProfilesV2 on the
# Windows NVMe) into ~/.streamdeck_ui.json. streamdeck-ui has no plugins, so
# every key is a plain shell command; the helpers below do the work.
#
# Why each piece:
# - programs.streamdeck-ui: the package was already installed but nothing
#   started it, so the deck sat blank. The module adds its udev rules and an
#   autostart entry (streamdeck --no-ui) for the GNOME session.
# - programs.ydotool: game hotkeys (BeamNG, Arc). On Wayland, streamdeck-ui's
#   own "keys" action (pynput/X11) can't reach native Wayland apps; ydotool
#   types through a virtual uinput keyboard, which every app and game sees as
#   real keys. ydotoold runs as a system service; access = group "ydotool".
# - playerctl: media keys (ex-YT Music folder) for any MPRIS player/browser.
# - pulseaudio (only for pactl): sd-deafen mutes just Vesktop's audio streams.
{ config, pkgs, ... }:
let
  # sd-key ctrl+shift+2  -> press keys in order, release in reverse.
  # Names: ctrl shift alt space semicolon minus equal pgup pgdn f1-f12
  #        kp2 kp4 kp5 kp6 kp8, a-z, 0-9.
  sd-key = pkgs.writeShellScriptBin "sd-key" ''
    # Same path the ydotool module sets (referencing the option here recurses).
    export YDOTOOL_SOCKET=/run/ydotoold/socket
    declare -A K=(
      [ctrl]=29 [shift]=42 [alt]=56 [space]=57 [semicolon]=39 [minus]=12 [equal]=13
      [pgup]=104 [pgdn]=109 [kp2]=80 [kp4]=75 [kp5]=76 [kp6]=77 [kp8]=72
      [f1]=59 [f2]=60 [f3]=61 [f4]=62 [f5]=63 [f6]=64 [f7]=65 [f8]=66 [f9]=67 [f10]=68 [f11]=87 [f12]=88
      [1]=2 [2]=3 [3]=4 [4]=5 [5]=6 [6]=7 [7]=8 [8]=9 [9]=10 [0]=11
      [q]=16 [w]=17 [e]=18 [r]=19 [t]=20 [y]=21 [u]=22 [i]=23 [o]=24 [p]=25
      [a]=30 [s]=31 [d]=32 [f]=33 [g]=34 [h]=35 [j]=36 [k]=37 [l]=38
      [z]=44 [x]=45 [c]=46 [v]=47 [b]=48 [n]=49 [m]=50
    )
    IFS=+ read -ra names <<< "$1"
    down=() up=()
    for n in "''${names[@]}"; do
      c=''${K[''${n,,}]:-}
      [ -n "$c" ] || { echo "sd-key: unknown key '$n'" >&2; exit 1; }
      down+=("$c:1"); up=("$c:0" "''${up[@]}")
    done
    exec ${pkgs.ydotool}/bin/ydotool key "''${down[@]}" "''${up[@]}"
  '';

  # Toggle mute on Vesktop's playback streams only (Discord "deafen" for you;
  # the rest of the desktop keeps sound). Mic mute is a separate key.
  sd-deafen = pkgs.writeShellScriptBin "sd-deafen" ''
    pactl=${pkgs.pulseaudio}/bin/pactl
    ids=$($pactl list sink-inputs | ${pkgs.gawk}/bin/awk '
      /^Sink Input #/ {id=substr($3,2)}
      /application.(name|process.binary) = ".*([Vv]esktop|[Ee]lectron)/ {print id}' | sort -u)
    [ -n "$ids" ] || exit 0
    for i in $ids; do $pactl set-sink-input-mute "$i" toggle; done
  '';
in
{
  programs.streamdeck-ui = {
    enable = true;
    autoStart = true;
  };

  programs.ydotool.enable = true;
  users.users.echo.extraGroups = [ config.programs.ydotool.group ];

  environment.systemPackages = [
    sd-key
    sd-deafen
    pkgs.playerctl
  ];
}
