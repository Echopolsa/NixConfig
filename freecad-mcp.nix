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

  systemd.tmpfiles.rules = [
    "d ${modDir} 0755 echo users -"
    "L+ ${modDir}/FreeCADMCP - - - - ${src}/addon/FreeCADMCP"
  ];
}
