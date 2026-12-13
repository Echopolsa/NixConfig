{ pkgs, ... }:

# Display tweaks (added 2026-12-13)
# Enables GNOME/mutter's experimental Variable Refresh Rate support so the
# Samsung Odyssey G7 (DP-2, 1440p 240 Hz, VRR range 50-240) can run with
# FreeSync / G-Sync Compatible. After rebuilding + logging out/in, pick
# "Variable" refresh rate for the Samsung in Settings -> Displays.
#
# This sets the system *default*; a per-user value set with gsettings/dconf
# would override it (none was set when this was added).
{
  services.desktopManager.gnome = {
    extraGSettingsOverridePackages = [ pkgs.mutter ];
    extraGSettingsOverrides = ''
      [org.gnome.mutter]
      experimental-features=['variable-refresh-rate']
    '';
  };
}
