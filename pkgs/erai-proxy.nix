{
  pkgs ? import <nixpkgs> { system = builtins.currentSystem; },
}:
pkgs.writeShellScriptBin "erai-proxy" ''
  exec ${pkgs.deno}/bin/deno run --allow-net --allow-env=HOST,PORT,TARGET_URL,FS_URL ${./erai-proxy}/main.ts
''
