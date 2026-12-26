# Stream Deck soundboard (added 2026-12-24, routing fixed same night)
#
# Signal flow:
#
#   sb-play file ──► [Soundboard FX] sink ──┬──► default speakers/headphones (you hear it)
#                                           └──► [soundboard_mix] hidden sink
#   Revelator IO 24 mic ────────────────────────►      │ (monitor)
#                                                      ▼
#                                       [Mic + Soundboard] virtual source
#                                 pick this as the input device in Vesktop / games
#
# Why the hidden mix sink: WirePlumber won't link a playback stream INTO a
# source node (first attempt targeted an Audio/Source/Virtual directly and it
# fell back to the speakers, so the mic was played out loud). Streams can only
# be summed in a sink; a loopback then republishes that sink's monitor as a
# real Audio/Source, which is what apps list as a microphone.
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
    vol="''${2:-0.5}"   # default half volume (user 2026-12-26); 2nd arg overrides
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
      # Mixing bus for mic + clips. node.virtual keeps it out of most device
      # pickers; nothing should play to it except the two loopbacks below.
      {
        factory = "adapter";
        args = {
          "factory.name" = "support.null-audio-sink";
          "node.name" = "soundboard_mix";
          "node.description" = "Soundboard mix (internal)";
          "media.class" = "Audio/Sink";
          "audio.position" = [ "FL" "FR" ];
          "node.virtual" = true;
        };
      }
    ];

    "context.modules" = [
      # Real mic -> mix. MONO on both sides so whichever Revelator channel the
      # mic sits on lands in both L and R (the 2.1 profile has 3 channels).
      {
        name = "libpipewire-module-loopback";
        args = {
          "node.description" = "Soundboard: mic feed";
          "audio.channels" = 1;
          "audio.position" = [ "MONO" ];
          "capture.props" = {
            "node.name" = "soundboard_mic_in";
            "target.object" = micNode;
            "node.passive" = true;
          };
          "playback.props" = {
            "node.name" = "soundboard_mic_out";
            "target.object" = "soundboard_mix";
            "node.dont-reconnect" = true;
          };
        };
      }
      # Clips -> mix (what Discord hears).
      {
        name = "libpipewire-module-loopback";
        args = {
          "node.description" = "Soundboard: clips to mix";
          "audio.position" = [ "FL" "FR" ];
          "capture.props" = {
            "node.name" = "soundboard_tomic_in";
            "target.object" = "soundboard_fx";
            "stream.capture.sink" = true;  # read the sink's monitor
            "node.passive" = true;
          };
          "playback.props" = {
            "node.name" = "soundboard_tomic_out";
            "target.object" = "soundboard_mix";
            "node.dont-reconnect" = true;
          };
        };
      }
      # Mix monitor -> published as a microphone ("Mic + Soundboard").
      {
        name = "libpipewire-module-loopback";
        args = {
          "node.description" = "Mic + Soundboard";
          "audio.position" = [ "FL" "FR" ];
          "capture.props" = {
            "node.name" = "soundboard_mic_capture";
            "target.object" = "soundboard_mix";
            "stream.capture.sink" = true;
            "node.passive" = true;
            "node.dont-reconnect" = true;
          };
          "playback.props" = {
            "node.name" = "soundboard_mic";
            "node.description" = "Mic + Soundboard";
            "media.class" = "Audio/Source";
          };
        };
      }
      # Clips -> your default output (so you hear them). No target.object, so
      # it follows whatever the default sink is (Revelator, headphones, ...).
      {
        name = "libpipewire-module-loopback";
        args = {
          "node.description" = "Soundboard: monitor";
          "audio.position" = [ "FL" "FR" ];
          "capture.props" = {
            "node.name" = "soundboard_monitor_in";
            "target.object" = "soundboard_fx";
            "stream.capture.sink" = true;
            "node.passive" = true;
          };
          "playback.props" = {
            "node.name" = "soundboard_monitor_out";
          };
        };
      }
    ];
  };
}
