{
  config,
  pkgs,
  lib,
  ...
}:

let
  cfg = config.my.roles.devel;
in
{
  options.my.roles.devel.enable = lib.mkEnableOption "Enable developer tools";

  config = lib.mkIf (cfg.enable) {
    environment.variables = {
      LIBRARY_PATH = "${pkgs.libiconv}/lib\${LIBRARY_PATH:+:\$LIBRARY_PATH}";
    };
    environment.systemPackages = with pkgs; [
      deno
      rustup
      clang
      llvm
      lld
      coreutils-prefixed
      devenv
      gnugrep
      gnumake
      automake
      autoconf
      meson
      ninja
      picocom
      screen
      hyperfine
      sshfs
      go
      wrk
      cloc
      fswatch
      nurl
    ];
  };
}
