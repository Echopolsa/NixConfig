{ pkgs, ... }:

let
  # gamescope 3.16.17 (25.11) aborts on GNOME 49: "wp_color_manager_v1: Windows scRGB
  # is not supported". 3.17.0 from unstable starts fine (tested 2026-12-13).
  # Once 25.11/26.05 ships >= 3.17, this can go back to pkgs.gamescope.
  unstable = import <nixos-unstable> { config.allowUnfree = true; };
  gamescope = unstable.gamescope;
in

# Gaming tweaks (added 2026-12-13)
# Purpose: run Proton games (e.g. Rocket League) inside gamescope so they open
# on the monitor GNOME places them on, instead of snapping to the X origin
# (HDMI-2, 50 Hz) whenever they go fullscreen or regain focus.
#
# Usage in Steam launch options:
#   gamescope -W 2560 -H 1440 -r 144 -f -- %command%
{
  programs.gamescope = {
    enable = true;
    package = gamescope;
    # capSysNice gives gamescope a renice capability via a setcap wrapper, but
    # that wrapper fails inside Steam's bubblewrap sandbox ("failed to inherit
    # capabilities") and the game won't start. Off = slightly lower scheduling
    # priority, but it actually launches from Steam.
    capSysNice = false;
  };

  # Make gamescope visible inside Steam's FHS sandbox so the launch option finds it.
  programs.steam.extraPackages = [ gamescope ];
}
