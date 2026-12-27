{
  description = "falcond, the PikaOS gaming performance daemon";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";

    # Follow upstream main; flake.lock pins the commits.
    falcond-src = {
      url = "github:PikaOS-Linux/falcond";
      flake = false;
    };
    falcond-profiles = {
      url = "github:PikaOS-Linux/falcond-profiles";
      flake = false;
    };

    falcond-gui = {
      url = "git+https://git.pika-os.com/custom-gui-packages/falcond-gui";
      flake = false;
    };

    # Zig dependencies. update.sh keeps these in step with build.zig.zon.
    otter-conf = {
      url = "git+https://git.pika-os.com/otter-shell/otter-conf?ref=refs/tags/v0.11.25&rev=8cf5df2117daba9b3af87cdedf3f92aa24a5f40e";
      flake = false;
    };
    otter-desktop = {
      url = "git+https://git.pika-os.com/otter-shell/otter-desktop?ref=refs/tags/v0.11.25&rev=c018c37f32873eb93603a93450e101064de1ded6";
      flake = false;
    };
    otter-utils = {
      url = "git+https://git.pika-os.com/otter-shell/otter-utils?ref=refs/tags/v0.11.25&rev=de2219f05c41a180bce304cf377a2983c303e870";
      flake = false;
    };
  };

  outputs =
    inputs@{ self, nixpkgs, ... }:
    let
      systems = [ "x86_64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (pkgs: rec {
        falcond = pkgs.callPackage ./package.nix { inherit inputs; };
        falcond-gui = pkgs.callPackage ./gui.nix { inherit inputs falcond; };
        default = falcond;
      });

      overlays.default = final: _prev: {
        falcond = final.callPackage ./package.nix { inherit inputs; };
        falcond-gui = final.callPackage ./gui.nix { inherit inputs; };
      };

      nixosModules.default = import ./module.nix self;
    };
}
