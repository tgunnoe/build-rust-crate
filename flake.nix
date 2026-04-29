{
  description = "Patched buildRustCrate with packageId-based rename lookups for renamed git deps";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs";
  };

  outputs = inputs:
    inputs.flake-parts.lib.mkFlake {inherit inputs;} {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];

      flake = {
        # An overlay consumers can plug into their nixpkgs to get
        # `pkgs.buildRustCratePatched` in the package set:
        #
        #   pkgs = import nixpkgs {
        #     inherit system;
        #     overlays = [ inputs.build-rust-crate.overlays.default ];
        #   };
        #   patchedBuildRustCrate = pkgs.buildRustCratePatched.override {
        #     rustc = rustToolchain;
        #     cargo = rustToolchain;
        #     defaultCodegenUnits = 16;
        #   };
        overlays.default = _final: prev: {
          buildRustCratePatched = prev.callPackage ./. {};
        };
      };

      perSystem = {
        pkgs,
        system,
        ...
      }: {
        # Flat callable for consumers who don't want to apply the overlay.
        # Usage:
        #
        #   patchedBuildRustCrate =
        #     (inputs.build-rust-crate.lib.buildRustCrateForPkgs pkgs).override {
        #       rustc = rustToolchain;
        #       cargo = rustToolchain;
        #       defaultCodegenUnits = 16;
        #     };
        #
        # We have to expose this via `_module.args` rather than a flake
        # output since flake outputs of type "function" aren't a thing,
        # but consumers can reach it via inputs.build-rust-crate at the
        # source level too — this flake's source root has default.nix at
        # the top, so `pkgs.callPackage inputs.build-rust-crate {}` works
        # directly.
        legacyPackages.buildRustCratePatched = pkgs.callPackage ./. {};
      };
    };
}
