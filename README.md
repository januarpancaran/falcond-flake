# falcond-flake

An unofficial Nix flake for [falcond](https://github.com/PikaOS-Linux/falcond),
the PikaOS gaming performance daemon.

Supports `x86_64-linux`.

## Usage

falcond is a root daemon, so use the NixOS module:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    falcond = {
      url = "github:januarpancaran/falcond-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, falcond, ... }: {
    nixosConfigurations.yourhost = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        falcond.nixosModules.default
        { services.falcond.enable = true; }
        # your other modules
      ];
    };
  };
}
```

The module enables `scx-loader` (kernel 6.12 or newer). For power profiles it
uses `tlp-pd` if you run TLP, leaves tuned alone if you run that, and otherwise
enables `power-profiles-daemon`. It cannot be combined with GameMode.

The package is also available as `overlays.default`.

Custom profiles go in `/etc/falcond/profiles/user`. The config file is
`/etc/falcond/config.conf`.

## Updating

A GitHub workflow checks for upstream changes daily.

To update manually:

1. Update the inputs: `./update.sh`
2. Test the build: `nix build -L`
3. Commit and push:
   `git commit -am "chore(deps): update falcond" && git push`

## License

The Nix files are [MIT](./LICENSE) licensed. falcond is MIT licensed; the
binary also includes LGPL-2.1+ code (basu).
