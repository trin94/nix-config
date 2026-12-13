{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.myOS.programs.jetbrains;

  mapping = lib.importTOML ./fruppi.toml;

  variants = map lib.importTOML [
    ./fruppi-dark.toml
    ./fruppi-light.toml
  ];

  isHex = value: builtins.match "[0-9a-fA-F]{6}([0-9a-fA-F]{2})?" value != null;

  enum =
    name: field: values: value:
    if values ? ${value} then
      toString values.${value}
    else
      throw "${name}: `${value}` is not a ${field}, expected one of ${lib.concatStringsSep ", " (lib.attrNames values)}";

  option = name: value: ''<option name="${name}" value="${value}" />'';

  indent = map (line: "  " + line);

  render =
    variant:
    let
      scheme = mapping // variant;
      inherit (scheme) name palette;

      color =
        role:
        if !(palette ? ${role}) then
          throw "${name}: `${role}` is not in the palette"
        else if !(isHex palette.${role}) then
          throw "${name}: palette `${role}` = `${palette.${role}}` is not a hex color"
        else
          palette.${role};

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
          render = enum name "font" {
            plain = 0;
            bold = 1;
            italic = 2;
            bold-italic = 3;
          };
        };
        effect = {
          option = "EFFECT_TYPE";
          render = enum name "effect" {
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

      attributeOptions =
        key:
        lib.mapAttrsToList (
          field: value:
          if fields ? ${field} then
            option fields.${field}.option (fields.${field}.render value)
          else
            throw "${name}: ${key} has unknown field `${field}`"
        );

      attribute =
        key: attrs:
        [ ''<option name="${key}">'' ]
        ++ indent ([ "<value>" ] ++ indent (attributeOptions key attrs) ++ [ "</value>" ])
        ++ [ "</option>" ];
    in
    {
      inherit name;
      icls = pkgs.writeText "${lib.toLower (lib.replaceStrings [ " " ] [ "-" ] name)}.icls" (
        lib.concatLines (
          [ ''<scheme name="${name}" version="142" parent_scheme="${scheme.parent}">'' ]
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
    };

  schemes = map render variants;

  configDir =
    if pkgs.stdenv.hostPlatform.isDarwin then
      "${config.home.homeDirectory}/Library/Application Support/JetBrains"
    else
      "${config.xdg.configHome}/JetBrains";
in
{

  options.myOS.programs.jetbrains = with lib; {

    colorScheme.enable = mkEnableOption "the fruppi Dark and fruppi Light color schemes in every JetBrains IDE";

  };

  config = lib.mkIf cfg.colorScheme.enable {

    # IDE config dirs carry the version (RustRover2026.3), so link into whichever exist now.
    home.activation.jetbrainsColorScheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      for options in "${configDir}"/*/options; do
        [ -d "$options" ] || continue
        colors="$(dirname "$options")/colors"
        run mkdir -p "$colors"
        ${lib.concatMapStringsSep "\n" (
          scheme: ''run ln -sfn ${scheme.icls} "$colors/${scheme.name}.icls"''
        ) schemes}
      done
    '';

  };

}
