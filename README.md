# build-rust-crate

A patched copy of nixpkgs' `buildRustCrate` with packageId-based rename lookups
for renamed git deps. Useful when consuming `crate2nix`-generated `Cargo.nix`
files where multiple crates have the same name + version but come from
different git sources (e.g. two paths inside the same repo, or two tags of the
same crate).

The upstream `buildRustCrate` looks up renames by `(crateName, version)` only,
which collides for these cases. This fork prefers a `packageId`-based match
when one is available and falls back to version-only matching otherwise.

## Usage

As a flake input:

```nix
{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    build-rust-crate.url = "github:tgunnoe/build-rust-crate";
    build-rust-crate.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, nixpkgs, build-rust-crate, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        overlays = [ build-rust-crate.overlays.default ];
      };

      # Override args at use site:
      patchedBuildRustCrate = pkgs.buildRustCratePatched.override {
        rustc = pkgs.rust-bin.stable.latest.default;
        cargo = pkgs.rust-bin.stable.latest.default;
        defaultCodegenUnits = 16;
      };
    in {
      # ... use patchedBuildRustCrate with crate2nix output ...
    };
}
```

Or via `pkgs.callPackage` directly (no overlay needed — the source root has
a `default.nix`):

```nix
patchedBuildRustCrate = pkgs.callPackage build-rust-crate {
  rustc = rustToolchain;
  cargo = rustToolchain;
  defaultCodegenUnits = 16;
};
```

## Origin

Forked from nixpkgs' `pkgs/build-support/rust/build-rust-crate/` with the
following change in `default.nix`:

```diff
- # nixpkgs default: version-only match
- versionMatch = lib.findFirst (choice: ...) {} choices;

+ # this fork: try packageId match first, fall back to version match
+ packageIdMatch = if dep ? packageId && dep.packageId != null
+   then lib.findFirst (choice: choice ? packageId && choice.packageId == dep.packageId) null choices
+   else null;
+ versionMatch = lib.findFirst (choice: ...) {} choices;
+ in if packageIdMatch != null then packageIdMatch else versionMatch;
```

This was originally written for the midnight-performance build, ported here
so other crate2nix-using projects can consume it without vendoring the whole
directory.
