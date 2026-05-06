{
  description = "Tatsumi GAMOU's Blog";

  inputs = {
    # keep-sorted start block=yes
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs = {
        nixpkgs-lib = {
          follows = "nixpkgs";
        };
      };
    };
    nixpkgs = {
      url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    };
    pre-commit-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    systems = {
      url = "github:nix-systems/default";
    };
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    # keep-sorted end
  };

  outputs =
    {
      flake-parts,
      systems,
      ...
    }@inputs:
    flake-parts.lib.mkFlake { inherit inputs; } (
      {
        inputs,
        ...
      }:
      {
        systems = import systems;
        imports = [
          inputs.pre-commit-hooks.flakeModule
          inputs.treefmt-nix.flakeModule
        ];

        perSystem =
          {
            pkgs,
            config,
            system,
            ...
          }:
          let
            treefmtBuild = config.treefmt.build;
            toolchain = pkgs.rust-bin.stable.latest.default.override {
              extensions = [
                "rust-src"
                "rust-analyzer"
              ];
            };
            rustPlatform = pkgs.makeRustPlatform {
              cargo = toolchain;
              rustc = toolchain;
            };
          in
          {
            _module = {
              args = {
                pkgs = import inputs.nixpkgs {
                  inherit system;
                  overlays = [ inputs.rust-overlay.overlays.default ];
                  config = {
                    allowUnfree = true;
                  };
                };
              };
            };
            devShells = {
              default = pkgs.mkShell {
                PFPATH = "${
                  pkgs.buildEnv {
                    name = "zsh-comp";
                    paths = config.devShells.default.nativeBuildInputs;
                    pathsToLink = [ "/share/zsh" ];
                  }
                }/share/zsh/site-functions";
                inputsFrom = [
                  treefmtBuild.devShell
                ];
                packages =
                  (with pkgs; [
                    # keep-sorted start
                    efm-langserver
                    nil
                    nixfmt
                    # keep-sorted end
                  ])
                  ++ [ toolchain ];
              };
            };
            packages = {
              default = rustPlatform.buildRustPackage {
                pname = "chorus";
                version = "0.1.0";
                src = ./.;
                cargoLock = {
                  lockFile = ./Cargo.lock;
                  outputHashes = {
                    "pocket-db-0.1.0" = "sha256-7NYYnQ198Emdmefs2hkHa/4WqGC/nY6wKC5Td5iIKpE=";
                  };
                };
              };
            };
            pre-commit = {
              check = {
                enable = true;
              };
              settings = {
                package = pkgs.prek;
                src = ./.;
                hooks = {
                  treefmt = {
                    enable = true;
                    packageOverrides = {
                      treefmt = treefmtBuild.wrapper;
                    };
                  };
                };
              };
            };
            formatter = treefmtBuild.wrapper;
            treefmt = {
              projectRootFile = "flake.nix";
              flakeCheck = false;
              programs = {
                # keep-sorted start block=yes
                keep-sorted = {
                  enable = true;
                };
                nixfmt = {
                  enable = true;
                };
                # keep-sorted end
              };
            };
          };
      }
    );
}
