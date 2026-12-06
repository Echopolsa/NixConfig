# Music / MIDI: play the Roland FP-10 (USB MIDI) through a software synth.
# The FP-10 is USB class-compliant, so no driver is needed (kernel snd-usb-audio).
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    qsynth          # GUI for FluidSynth: turns MIDI from the piano into sound
    soundfont-fluid # FluidR3 General MIDI soundfont (the instrument samples)
    alsa-utils      # aconnect / amidi: list and wire up MIDI ports
  ];

  # Give the soundfont a stable path to point Qsynth at:
  #   /run/current-system/sw/share/soundfonts/FluidR3_GM2-2.sf2
  environment.pathsToLink = [ "/share/soundfonts" ];
}
