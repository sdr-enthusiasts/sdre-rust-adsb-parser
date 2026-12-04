# in flake.nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
    precommit.url = "github:FredSystems/pre-commit-checks";
  };

  outputs =
    {
      nixpkgs,
      flake-utils,
      precommit,
      ...
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;
          overlays = [ precommit.overlays.rust ];
        };

        # The one Rust toolchain: the dev shell and the lint hooks.
        rustToolchain = pkgs.rust-bin.fromRustupToolchainFile ./rust-toolchain.toml;

        chk = precommit.lib.mkCheck {
          inherit system;
          src = ./.;

          extraExcludes = [
            "test_data/json_\\d+\\.json"
          ];

          # ── Feature toggles ─────────────────────────────
          check_rust = true;
          inherit rustToolchain;

          # Rust-specific knobs (safe to leave here)
          enableXtask = false;
        };
        corePkgs = chk.enabledPackages or [ ];
      in
      with pkgs;
      {
        checks.pre-commit = chk;

        devShells.default = mkShell {
          buildInputs = [ rustToolchain ] ++ corePkgs;

          shellHook = ''
            ${chk.shellHook}

            alias pre-commit="pre-commit run --all-files"
          '';
        };
      }
    );
}

# https://www.reddit.com/r/rust/comments/mmbfnj/nixifying_a_rust_project/
