{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.myOS.programs.jetbrains;

  scheme = lib.importTOML ./fruppi-dark.toml;

  color =
    value:
    if scheme.palette ? ${value} then
      scheme.palette.${value}
    else if builtins.match "[0-9a-fA-F]{6}([0-9a-fA-F]{2})?" value != null then
      value
    else
      throw "${scheme.name}: `${value}` is neither a palette name nor a hex color";

  enum =
    field: values: value:
    if values ? ${value} then
      toString values.${value}
    else
      throw "${scheme.name}: `${value}` is not a ${field}, expected one of ${lib.concatStringsSep ", " (lib.attrNames values)}";

  # TOML attribute fields and the .icls options they render to.
  fields = {
    fg = {
      option = "FOREGROUND";
      render = color;
    };
    bg = {
      option = "BACKGROUND";
      render = color;
    };
    font = {
      option = "FONT_TYPE";
      render = enum "font" {
        plain = 0;
        bold = 1;
        italic = 2;
        bold-italic = 3;
      };
    };
    effect = {
      option = "EFFECT_TYPE";
      render = enum "effect" {
        boxed = 0;
        underline = 1;
        wave = 2;
        strikeout = 3;
        bold-underline = 4;
        dotted = 5;
      };
    };
    effect-color = {
      option = "EFFECT_COLOR";
      render = color;
    };
    stripe = {
      option = "ERROR_STRIPE_COLOR";
      render = color;
    };
  };

  option = name: value: ''<option name="${name}" value="${value}" />'';

  attributeOptions =
    name:
    lib.mapAttrsToList (
      field: value:
      if fields ? ${field} then
        option fields.${field}.option (fields.${field}.render value)
      else
        throw "${scheme.name}: ${name} has unknown field `${field}`"
    );

  indent = map (line: "  " + line);

  attribute =
    name: attrs:
    [ ''<option name="${name}">'' ]
    ++ indent ([ "<value>" ] ++ indent (attributeOptions name attrs) ++ [ "</value>" ])
    ++ [ "</option>" ];

  icls = pkgs.writeText "fruppi-dark.icls" (
    lib.concatLines (
      [ ''<scheme name="${scheme.name}" version="142" parent_scheme="${scheme.parent}">'' ]
      ++ indent (
        [ "<colors>" ]
        ++ indent (lib.mapAttrsToList (n: v: option n (color v)) scheme.colors)
        ++ [
          "</colors>"
          "<attributes>"
        ]
        ++ indent (lib.concatLists (lib.mapAttrsToList attribute scheme.attributes))
        ++ [ "</attributes>" ]
      )
      ++ [ "</scheme>" ]
    )
  );

  configDir =
    if pkgs.stdenv.hostPlatform.isDarwin then
      "${config.home.homeDirectory}/Library/Application Support/JetBrains"
    else
      "${config.xdg.configHome}/JetBrains";
in
{

  options.myOS.programs.jetbrains = with lib; {

    colorScheme.enable = mkEnableOption "the fruppi Dark color scheme in every JetBrains IDE";

  };

  config = lib.mkIf cfg.colorScheme.enable {

    # IDE config dirs carry the version (RustRover2026.3), so link into whichever exist now.
    home.activation.jetbrainsColorScheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      for options in "${configDir}"/*/options; do
        [ -d "$options" ] || continue
        colors="$(dirname "$options")/colors"
        run mkdir -p "$colors"
        run ln -sfn ${icls} "$colors/${scheme.name}.icls"
      done
    '';

  };

}
