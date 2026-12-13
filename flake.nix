{
  description = "btrvpn: a switch for a WireGuard tunnel";

  inputs = {
    btrc.url = "github:btr-apps/btrc";
    nixpkgs.follows = "btrc/nixpkgs";
  };

  outputs = { self, nixpkgs, btrc }@inputs:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ];
      each = body: nixpkgs.lib.genAttrs systems body;
      pkgsFor = system: import nixpkgs { inherit system; };
    in {
      packages = each (system:
        let
          pkgs = pkgsFor system;
          programs = import ./nix/package.nix { inherit pkgs inputs; };
        in { inherit (programs) btrvpn killswitch icon; default = programs.btrvpn; }
          // pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux { inherit (programs) entry; });

      nixosModules.default = import ./nix/module.nix { inherit inputs; };

      # `unit-btrvpn` runs the unit suite. `vm-tunnel` boots a WireGuard server and a machine with this module,
      # where an ordinary user brings the tunnel up and down with the program (KVM, Linux only).
      checks = each (system:
        let pkgs = pkgsFor system;
        in {
          unit-btrvpn = import ./tests { inherit pkgs inputs; };
        } // pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
          vm-tunnel = import ./tests/tunnel.nix { inherit pkgs inputs; };
        });

      devShells = each (system:
        let pkgs = pkgsFor system;
        in {
          default = pkgs.mkShell {
            packages = [
              btrc.packages.${system}.btrc-build
              btrc.packages.${system}.btrcpy
              btrc.packages.${system}.btrc-native-plan
              btrc.packages.${system}.btrc-format
              pkgs.pkg-config
            ];
          };
        });
    };
}
