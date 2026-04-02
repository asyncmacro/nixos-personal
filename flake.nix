{
  description = "Retro-Modern NixOS — 2026 stack on legacy hardware, modular & extensible";

  inputs = {
    # ── Core ────────────────────────────────────────────────────────────────
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ── Zen Browser (Generic / non-AVX build for pre-AVX CPUs like Core2) ───
    # The zen-browser flake exposes a `generic` package that avoids AVX
    # instructions — required for the Inspiron 1545's Pentium/Core2 CPU.
    zen-browser = {
      url = "github:youwen5/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, home-manager, zen-browser, ... } @ inputs:
  let
    # ── Shared helpers ───────────────────────────────────────────────────────
    system = "x86_64-linux";

    # mkHost: thin wrapper that wires a host config + home-manager together.
    # Add a new laptop by calling mkHost with its own directory.
    mkHost = { hostModule, extraModules ? [] }: nixpkgs.lib.nixosSystem {
      inherit system;
      specialArgs = { inherit inputs; };
      modules = [
        hostModule
        home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs   = true;
          home-manager.useUserPackages = true;
          home-manager.extraSpecialArgs = { inherit inputs; };
        }
      ] ++ extraModules;
    };
  in
  {
    # ── Hosts ────────────────────────────────────────────────────────────────
    nixosConfigurations = {

      # Dell Inspiron 1545 — legacy BIOS, Core2 / Pentium T-series, Intel GMA
      inspiron1545 = mkHost {
        hostModule = ./hosts/inspiron1545/default.nix;
      };

      # Uncomment and create the directory when you add a new machine:
      # thinkpad-2026 = mkHost {
      #   hostModule = ./hosts/thinkpad-2026/default.nix;
      # };
    };
  };
}
