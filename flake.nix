{
  description = "TubeHaus Nix flake - YouTube frontend server";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-24.11";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-stable,
      flake-utils,
      ...
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;
          config = {
            allowUnfree = true;
          };
        };

        # TubeHaus server package - hybrid approach
        tubehaus-server = pkgs.callPackage ./packages/tubehaus-server.nix { src = self; };
        bgutil = pkgs.callPackage ./packages/bgutil.nix { };

        # NixOS modules
        nixosModules = {
          tubehaus-server = import ./modules/tubehaus-server.nix {
            inherit pkgs tubehaus-server bgutil;
          };
          # Caddy configuration for TubeHaus (uses nixpkgs caddy module)
          tubehaus-caddy = import ./modules/tubehaus-caddy.nix { inherit pkgs; };
        };

        # Development shell
        devShell = pkgs.mkShell {
          buildInputs = with pkgs; [
            python3
            ffmpeg
            yt-dlp
            deno
            whisper-cpp
            cloudflare-warp
            socat
            caddy
            podman
          ];
        };

      in
      {
        inherit devShell;
        packages = {
          inherit tubehaus-server bgutil;
          # Default package
          default = tubehaus-server;
        };
        inherit nixosModules;
        # Legacy nixosModule for backward compatibility
        nixosModule = nixosModules.tubehaus-server;
      }
    );
}
