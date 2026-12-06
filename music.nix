# Music / MIDI: play the Roland FP-10 (USB MIDI) through a software synth.
# The FP-10 is USB class-compliant, so no driver is needed (kernel snd-usb-audio).
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    qsynth          # GUI for FluidSynth: turns MIDI from the piano into sound
    alsa-utils      # aconnect / amidi: list and wire up MIDI ports
    vmpk            # on-screen piano keyboard; lights up the keys you play on the FP-10

    # Soundfonts (the instrument samples). Each lands in the folder below.
    soundfont-fluid       # FluidR3 General MIDI set (the original default)
    soundfont-ydp-grand   # Yamaha Disklavier Pro concert grand, 5 velocity layers (~113 MB)
    soundfont-generaluser # GeneralUser GS: GM set with a well-regarded grand piano
    soundfont-arachno     # Arachno: GM set with strong basses, guitars and drum kits (~150 MB)

    polyphone       # soundfont editor; also converts .sfz pianos into .sf2 for Qsynth
  ];

  # Give soundfonts a stable path to point Qsynth at:
  #   /run/current-system/sw/share/soundfonts/
  environment.pathsToLink = [ "/share/soundfonts" ];
}
