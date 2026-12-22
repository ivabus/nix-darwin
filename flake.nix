{
  description = "maro's nix-darwin configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin.url = "github:nix-darwin/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    # Intentionally not following nixpkgs so binary cache hits from
    # attic.ivabus.dev/rustversebot stay valid.
    rustversebot.url = "github:ivabus/rustversebot";
  };

  outputs =
    inputs@{
      self,
      nix-darwin,
      nixpkgs,
      nix-homebrew,
      rustversebot,
      ...
    }:
    let
      mkDarwinSystem =
        machineModule:
        nix-darwin.lib.darwinSystem {
          specialArgs = inputs;
          modules = [
            machineModule
            nix-homebrew.darwinModules.nix-homebrew
            {
              system.primaryUser = "ivabus";
              system.configurationRevision = self.rev or self.dirtyRev or null;

              nix.registry.nixpkgs.flake = nixpkgs;
              nix.settings.nix-path = [ "nixpkgs=flake:nixpkgs" ];
            }
          ];
        };
    in
    {
      darwinConfigurations."celerrime-x" = mkDarwinSystem ./machines/celerrime-x;
      darwinConfigurations."effundam-x" = mkDarwinSystem ./machines/effundam-x;
    };
}
