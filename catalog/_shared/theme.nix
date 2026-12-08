# Shared guest theme and color roles for catalog modules.
# `system` keeps terminal colors, with a palette fallback for explicit-color tools.
{ config, lib, ... }:
let
  themes = builtins.fromTOML (builtins.readFile ./themes.toml);
  terminalPalettes = builtins.fromTOML (builtins.readFile ./terminal-palettes.toml);
  terminal = lib.mapAttrs (_: color: if color == "default" then null else color) (
    builtins.fromTOML (builtins.readFile ./ansi.toml)
  );
  inherit (config.lmx.capabilities.theme) name;
  system = name == "system";
  chosen = themes.${if system then "catppuccin-mocha" else name};
  palette = removeAttrs chosen [
    "dark"
    "title"
    "homepage"
  ];
in
{
  options.lmx.capabilities.theme = {
    name = lib.mkOption {
      type = lib.types.enum ([ "system" ] ++ builtins.attrNames themes);
      default = "system";
      description = ''
        Colors of the guest: system, the terminal's own colors and background, or a theme of
        themes.toml, such as tokyo-night.
      '';
    };
    palette = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      readOnly = true;
      default = palette;
      defaultText = lib.literalMD "the colors of `name` in `themes.toml`, catppuccin-mocha's for `system`";
      description = ''
        Colors of the theme by role, such as `accent` or `red`, as `#rrggbb`. With system they are
        catppuccin-mocha's, for a tool that knows only explicit colors.
      '';
    };
    dark = lib.mkOption {
      type = lib.types.bool;
      readOnly = true;
      default = chosen.dark;
      defaultText = lib.literalMD "`dark` of `name` in `themes.toml`, catppuccin-mocha's for `system`";
      description = "Whether the palette's colors sit on a dark background.";
    };
    ansi = lib.mkOption {
      type = lib.types.attrsOf (lib.types.nullOr (lib.types.ints.between 0 15));
      readOnly = true;
      default = terminal;
      defaultText = lib.literalMD "the table in `ansi.toml`";
      description = ''
        The terminal color that stands for each role of `palette` with system: one of the
        terminal's 16 colors, or null for its default foreground or background.
      '';
    };
    terminalPalette = lib.mkOption {
      type = lib.types.addCheck (lib.types.listOf (lib.types.strMatching "#[0-9a-fA-F]{6}")) (
        colors: builtins.length colors == (if system then 0 else 16)
      );
      readOnly = true;
      default = if system then [ ] else terminalPalettes.${name};
      defaultText = lib.literalMD "the 16 ANSI slots of `name` in `terminal-palettes.toml`, empty for `system`";
      description = "The theme's RGB colors for ANSI slots 0 through 15, in order.";
    };
    colors = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.nullOr (lib.types.either lib.types.str (lib.types.ints.between 0 15))
      );
      readOnly = true;
      default = if system then terminal else palette;
      defaultText = lib.literalMD "`ansi` for `system`, `palette` otherwise";
      description = ''
        The color a module draws each role with: the palette's `#rrggbb`, or with system the
        terminal color of `ansi`.
      '';
    };
  };
}
