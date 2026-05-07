{
  description = "XIVLauncher-RB packaged for Nix";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    xivlauncher-rb-src = {
      url = "git+https://github.com/RFLXN/XIVLauncher.Core.git?ref=RB-patched&submodules=1";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      xivlauncher-rb-src,
      ...
    }:
    let
      lib = nixpkgs.lib;
      supportedSystems = [ "x86_64-linux" ];
      forAllSystems = lib.genAttrs supportedSystems;

      pkgsFor =
        system:
        import nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
        in
        rec {
          xivlauncher-rb = pkgs.callPackage ./package.nix {
            src = xivlauncher-rb-src;
          };

          default = xivlauncher-rb;
        }
      );

      nixosModules.default =
        { pkgs, ... }:
        {
          environment.systemPackages = [
            self.packages.${pkgs.system}.xivlauncher-rb
          ];
        };

      formatter = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
        in
        pkgs.writeShellApplication {
          name = "nixfmt-wrapper";
          runtimeInputs = [ pkgs.nixfmt ];
          text = ''
            if [ "$#" -eq 0 ]; then
              set -- flake.nix package.nix
            fi
            exec nixfmt "$@"
          '';
        }
      );

      overlays.default = final: prev: {
        xivlauncher-rb = self.packages.${final.system}.xivlauncher-rb;
      };
    };
}
