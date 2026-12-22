{
  lib ? null,
  ...
}:
let
  canaryHash = builtins.hashFile "sha256" ./secrets/canary;
  expectedHash = "ee66df1685f1a1fc980ca47aca2e7262de892c2e7aabdbaa62da952c4bbc48bf";
  readSecret =
    path:
    let
      raw = builtins.readFile path;
    in
    if lib != null then lib.strings.trim raw else raw;
in
if (canaryHash != expectedHash) then
  builtins.warn
    "Secrets are not readable and will be populated with sample values. Have you run `git-crypt unlock`?"
    # Exist to be used in CI to populate my binary cache
    {
      erai-raws-token = "";
      hosts = { };
      yggdrasil = {
        "effundam-x" = "";
        "celerrime-x" = "";
      };
      attic = {
        access-key = "";
        conf = "";
      };
      teloxide-token = "";
      rustversebot-web-admin-token = "";
      telegram-admin-id = "";
      caddy = {
        storage-private-basic-auth = "";
      };
    }
else
  {
    erai-raws-token = readSecret ./secrets/erai-raws-token;
    hosts = import ./secrets/hosts.nix;
    yggdrasil = import ./secrets/yggdrasil.nix;
    teloxide-token = readSecret ./secrets/teloxide-token;
    rustversebot-web-admin-token = readSecret ./secrets/rustversebot-web-admin-token;
    telegram-admin-id = readSecret ./secrets/telegram-admin-id;
    caddy = import ./secrets/caddy.nix;
    attic = import ./secrets/attic.nix;
  }
