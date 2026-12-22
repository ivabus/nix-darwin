{
  config,
  pkgs,
  lib,
  ...
}:

let
  cfg = config.services.caddy-darwin;
  caddyfile_from_parts =
    parts:
    pkgs.writeTextFile {
      name = "Caddyfile";
      text = parts |> builtins.filter (x: x != "") |> builtins.concatStringsSep "\n";
      checkPhase = ''
        HOME="$TMPDIR" XDG_CONFIG_HOME="$TMPDIR" XDG_DATA_HOME="$TMPDIR" \
          ${pkgs.caddy}/bin/caddy validate --config "$target" --adapter caddyfile
      '';
    };
in
{
  options.services.caddy-darwin = {
    enable = lib.mkEnableOption "Enable caddy webserver";
    raw_parts = lib.mkOption {
      default = [ ];
      type = lib.types.listOf lib.types.str;
      description = "Raw definitions of parts of caddy config. Will be concatenated with `\\n`";
    };
  };

  config = lib.mkIf (cfg.enable) {
    launchd.daemons = {
      "caddy-darwin" = {
        command = "${pkgs.caddy}/bin/caddy run --config ${caddyfile_from_parts cfg.raw_parts} --adapter caddyfile";
        serviceConfig = {
          KeepAlive = true;
          RunAtLoad = true;
          StandardOutPath = "/var/log/caddy-darwin.out.log";
          StandardErrorPath = "/var/log/caddy-darwin.err.log";
        };
      };
    };
  };
}
