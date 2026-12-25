# Stream Deck soundboard (added 2026-12-24)
#
# Signal flow:
#
#   sb-play file ──► [Soundboard FX] (virtual sink) ──┬──► default speakers/headphones (you hear it)
#                                                     └──► [Mic + Soundboard] (virtual mic)
#   Revelator IO 24 mic ──────────────────────────────────►        ▲
#                                                       pick this as the input device in Vesktop / games
#
# Why virtual devices instead of just playing into the real mic: Linux has no
# "inject into microphone" — apps read from a source node, so we build a new
# source that is the sum of the real mic and the soundboard sink.
{ pkgs, ... }:
let
  # Real microphone (from `pw-dump`). If the Revelator is replaced or its
  # profile changes, update this name — `wpctl status` + `pw-cli info <id>`.
  micNode = "alsa_input.usb-PreSonus_Revelator_IO_24_AB7C21500267-00.analog-surround-21";

  # Play a clip into the soundboard sink. Pressing the same key while that clip
  # is still playing stops it (toggle), so long clips can be cut off.
  # One PID file per clip in $XDG_RUNTIME_DIR/soundboard tracks what's playing.
  sb-play = pkgs.writeShellScriptBin "sb-play" ''
    file="$1"
    vol="''${2:-1.0}"
    [ -f "$file" ] || { echo "sb-play: no such file: $file" >&2; exit 1; }
    dir="''${XDG_RUNTIME_DIR:-/tmp}/soundboard"; mkdir -p "$dir"
    pidf="$dir/$(printf '%s' "$file" | ${pkgs.coreutils}/bin/md5sum | cut -c1-16).pid"
    if [ -f "$pidf" ] && kill "$(cat "$pidf")" 2>/dev/null; then
      rm -f "$pidf"; exit 0   # it was playing -> this press stops it
    fi
    ${pkgs.pipewire}/bin/pw-play --target soundboard_fx --volume "$vol" "$file" &
    echo $! > "$pidf"
    wait $!
    rm -f "$pidf"
  '';

  # Panic button: stop every soundboard clip.
  sb-stop = pkgs.writeShellScriptBin "sb-stop" ''
    dir="''${XDG_RUNTIME_DIR:-/tmp}/soundboard"
    for f in "$dir"/*.pid; do [ -f "$f" ] && kill "$(cat "$f")" 2>/dev/null; rm -f "$f"; done
    true
  '';
in
{
  environment.systemPackages = [ sb-play sb-stop ];

  services.pipewire.extraConfig.pipewire."90-soundboard" = {
    "context.objects" = [
      # Where clips are played. Shows up as an output device "Soundboard FX".
      {
        factory = "adapter";
        args = {
          "factory.name" = "support.null-audio-sink";
          "node.name" = "soundboard_fx";
          "node.description" = "Soundboard FX";
          "media.class" = "Audio/Sink";
          "audio.position" = [ "FL" "FR" ];
          "monitor.channel-volumes" = true;
        };
      }
      # The combined virtual mic. Shows up as an input device "Mic + Soundboard".
      {
        factory = "adapter";
        args = {
          "factory.name" = "support.null-audio-sink";
          "node.name" = "soundboard_mic";
          "node.description" = "Mic + Soundboard";
          "media.class" = "Audio/Source/Virtual";
          "audio.position" = [ "FL" "FR" ];
        };
      }
    ];

    "context.modules" = [
      # Real mic -> virtual mic. Captured as MONO so whatever Revelator channel
      # the mic sits on lands in both L and R (the 2.1 profile has 3 channels).
      {
        name = "libpipewire-module-loopback";
        args = {
          "node.description" = "Soundboard: mic feed";
          "capture.props" = {
            "node.name" = "soundboard_mic_in";
            "target.object" = micNode;
            "audio.position" = [ "MONO" ];
            "node.passive" = true;  # don't keep the mic awake when nothing listens
            "stream.dont-remix" = false;
          };
          "playback.props" = {
            "node.name" = "soundboard_mic_out";
            "target.object" = "soundboard_mic";
            "audio.position" = [ "MONO" ];
            "node.dont-reconnect" = true;
          };
        };
      }
      # Soundboard -> virtual mic (what Discord hears).
      {
        name = "libpipewire-module-loopback";
        args = {
          "node.description" = "Soundboard: to mic";
          "capture.props" = {
            "node.name" = "soundboard_tomic_in";
            "target.object" = "soundboard_fx";
            "stream.capture.sink" = true;  # read the sink's monitor
            "audio.position" = [ "FL" "FR" ];
            "node.passive" = true;
          };
          "playback.props" = {
            "node.name" = "soundboard_tomic_out";
            "target.object" = "soundboard_mic";
            "audio.position" = [ "FL" "FR" ];
            "node.dont-reconnect" = true;
          };
        };
      }
      # Soundboard -> your default output (so you hear it). No target.object, so
      # it follows whatever the default sink is (Revelator, headphones, ...).
      {
        name = "libpipewire-module-loopback";
        args = {
          "node.description" = "Soundboard: monitor";
          "capture.props" = {
            "node.name" = "soundboard_monitor_in";
            "target.object" = "soundboard_fx";
            "stream.capture.sink" = true;
            "audio.position" = [ "FL" "FR" ];
            "node.passive" = true;
          };
          "playback.props" = {
            "node.name" = "soundboard_monitor_out";
            "audio.position" = [ "FL" "FR" ];
          };
        };
      }
    ];
  };
}
