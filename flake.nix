{
  description = "Langfuse LLM observability platform – NixOS module";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.11";
  };

  outputs = { self, nixpkgs, ... }: let
    nixosModule = { config, lib, pkgs, ... }@moduleArgs:
      import ./nixos-module.nix moduleArgs;
  in rec {
    nixosModules.default = nixosModule;
    nixosModule = nixosModule;
  };
}
