{
  description = "btrvpn: a switch for a WireGuard tunnel";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    btrc = { url = "github:btr-apps/btrc"; inputs.nixpkgs.follows = "nixpkgs"; };
  };

  outputs = { self, nixpkgs, btrc }@inputs:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      each = body: nixpkgs.lib.genAttrs systems body;
      pkgsFor = system: import nixpkgs { inherit system; };
    in {
      packages = each (system:
        let programs = import ./nix/package.nix { pkgs = pkgsFor system; inherit inputs; };
        in { inherit (programs) btrvpn killswitch icon entry; default = programs.btrvpn; });

      nixosModules.default = import ./nix/module.nix { inherit inputs; };

      # `unit-btrvpn` runs the unit suite. `vm-tunnel` boots a WireGuard server and a machine with this module,
      # where an ordinary user brings the tunnel up and down with the program (KVM).
      checks = each (system: {
        unit-btrvpn = import ./tests { pkgs = pkgsFor system; inherit inputs; };
        vm-tunnel = import ./tests/tunnel.nix { pkgs = pkgsFor system; inherit inputs; };
      });

      devShells = each (system: {
        default = (pkgsFor system).mkShell { packages = [ btrc.packages.${system}.btrcpy (pkgsFor system).pkg-config ]; };
      });
    };
}
