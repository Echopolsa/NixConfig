# FreeCAD MCP: lets Claude Code drive the running FreeCAD GUI.
# Upstream: https://github.com/neka-nat/freecad-mcp
#
# One pinned source provides both halves, so they stay on the same version
# (the RPC protocol must match between them):
#   * the MCP server (`freecad-mcp` on PATH), built from unstable's Python packages
#   * the FreeCAD addon, symlinked into echo's FreeCAD 1.1 Mod dir via tmpfiles
#
# To update: bump `version`, set `hash = lib.fakeHash;`, rebuild, copy the real hash from the error.
{ config, pkgs, lib, ... }:
let
  unstable = import <nixos-unstable> { config.allowUnfree = true; };
  py = unstable.python3Packages;

  version = "0.1.33";
  src = pkgs.fetchFromGitHub {
    owner = "neka-nat";
    repo = "freecad-mcp";
    rev = "v${version}";
    hash = "sha256-WdQmclRIo+WxQqwe8oonG09Q6fFpVkm7Xy8WBgGGXCc=";
  };

  freecad-mcp = py.buildPythonApplication {
    pname = "freecad-mcp";
    inherit version src;
    pyproject = true;
    build-system = [ py.hatchling ];
    dependencies = with py; [
      anyio
      certifi
      mcp
      pyjwt
      pydantic
      validators
    ] ++ (py.mcp.optional-dependencies.cli or [ ]);
    pythonImportsCheck = [ "freecad_mcp" ];
  };

  modDir = "/home/echo/.local/share/FreeCAD/v1-1/Mod";
in
{
  environment.systemPackages = [ freecad-mcp ];

  # Run FreeCAD under XWayland. On native Wayland, OpenGL readback returns an
  # empty framebuffer, so the MCP addon's screenshots (get_view etc.) come back
  # blank/garbled. Under xcb they render correctly (verified 2026-12-05).
  # Under xcb on GNOME, Qt picks its GTK3 theme, whose GTK file chooser aborts
  # (SIGTRAP in g_settings_set_property) on Open/Save: the session's
  # XDG_DATA_DIRS carries gtk4's GSettings schemas but not gtk3's
  # (org.gtk.Settings.FileChooser). Add gtk3's schemas for FreeCAD only.
  # (QT_QPA_PLATFORMTHEME=xdgdesktopportal does NOT avoid it: that theme still
  # builds the GTK3 dialog as a fallback.)
  # --set-default: a manual `QT_QPA_PLATFORM=wayland FreeCAD` still overrides it.
  # The .desktop entry runs `FreeCAD` via PATH, so app-menu launches get this too.
  nixpkgs.overlays = [
    (final: prev: {
      freecad = prev.symlinkJoin {
        name = "freecad-xcb-${prev.freecad.version}";
        paths = [ prev.freecad ];
        nativeBuildInputs = [ prev.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/FreeCAD \
            --set-default QT_QPA_PLATFORM xcb \
            --prefix XDG_DATA_DIRS : ${prev.gtk3}/share/gsettings-schemas/${prev.gtk3.name}
        '';
        inherit (prev.freecad) meta;
      };
    })
  ];

  systemd.tmpfiles.rules = [
    "d ${modDir} 0755 echo users -"
    "L+ ${modDir}/FreeCADMCP - - - - ${src}/addon/FreeCADMCP"
  ];
}
