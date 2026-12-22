{
  ...
}:
{
  # Installing and enabling Homebrew integration
  homebrew.enable = true;

  nix-homebrew = {
    enable = true;

    autoMigrate = true;

    user = "ivabus";
    mutableTaps = true;
  };
}
