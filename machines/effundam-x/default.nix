{
  pkgs,
  ...
}:
let
  my = import ../..;
in
{
  imports = [
    my.modules
    ./services.nix
  ];

  networking = {
    computerName = "Effundam on X";
    hostName = "effundam-x";
    localHostName = "effundam-x";
  };

  homebrew.casks = [ "ungoogled-chromium" ];
  my.roles.devel.enable = false;
  environment.systemPackages = with pkgs; [
    aria2
    fastfetch
    imagemagick

    rclone
    go
    bento4
    n-m3u8dl-re
    ffmpeg
    vgmstream

    uv
    (pkgs.callPackage ../../pkgs/yt-dlp-rolling.nix { })
  ];

  # Required for flaresolverr (marked linux-only in nixpkgs)
  nixpkgs.config.allowUnsupportedSystem = true;

  system.stateVersion = 6;

  nixpkgs.hostPlatform = "aarch64-darwin";
}
