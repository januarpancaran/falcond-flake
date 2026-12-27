self:
{ config, lib, options, pkgs, ... }:

let
  cfg = config.services.falcond;
in
{
  options.services.falcond = {
    enable = lib.mkEnableOption "the falcond gaming performance daemon";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.falcond;
      defaultText = lib.literalExpression "falcond from this flake";
      description = "falcond package to use.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !config.programs.gamemode.enable;
        message = "falcond replaces GameMode: disable programs.gamemode.";
      }
      {
        assertion = config.security.sudo.enable || config.security.sudo-rs.enable;
        message = "falcond needs sudo to run things as the game's user.";
      }
    ];

    # Schedulers are switched through scx_loader over D-Bus.
    services.scx-loader.enable = lib.mkDefault true;
    services.power-profiles-daemon.enable =
      lib.mkDefault (!config.services.tuned.enable && !config.services.tlp.enable);

    # TLP users get the same D-Bus interface from tlp-pd (not in older nixpkgs).
    services.tlp = lib.optionalAttrs (options.services.tlp ? pd) {
      pd.enable = lib.mkDefault config.services.tlp.enable;
    };

    environment.systemPackages = [ cfg.package ];

    systemd.tmpfiles.rules = [ "d /etc/falcond/profiles/user 0755 root root -" ];

    systemd.services.falcond = {
      description = "Falcon Daemon Service";
      wantedBy = [ "graphical.target" ];
      after = [
        "multi-user.target"
        "dbus.service"
        "scx_loader.service"
        "power-profiles-daemon.service"
        "tlp-pd.service"
      ];
      wants = [ "scx_loader.service" ];
      # sudo wrapper, plus env and whatever profile scripts call
      path = [ "/run/wrappers" "/run/current-system/sw" ];
      serviceConfig = {
        ExecStart = lib.getExe cfg.package;
        Restart = "on-failure";
        StateDirectory = "falcond";
      };
    };
  };
}
