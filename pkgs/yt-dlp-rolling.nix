{
  pkgs ? import <nixpkgs> { system = builtins.currentSystem; },
}:
pkgs.writeShellScriptBin "yt-dlp" ''
  exec ${pkgs.uv}/bin/uvx -p ${pkgs.python314}/bin/python3 --refresh --prerelease allow yt-dlp --remote-components ejs:github --js-runtimes deno:${pkgs.deno}/bin/deno "$@"
''
