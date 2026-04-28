{
  description = "Langfuse LLM observability platform – NixOS module";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.11";
  };

  outputs = { self, nixpkgs, ... }: {
    nixosModules.default = { config, lib, pkgs, ... }@moduleArgs:
      import ./nixos-module.nix moduleArgs;
    nixosModule = self.nixosModules.default;
  };
}