self:
{
  config,
  lib,
  options,
  pkgs,
  ...
}:

let
  cfg = config.services.falcond;

  # falcond's config syntax: bare words for enums, quotes for free text.
  render =
    attrs:
    lib.concatStrings (
      lib.mapAttrsToList (
        key: value:
        let
          text =
            if lib.isList value then
              builtins.toJSON value
            else if lib.isBool value then
              lib.boolToString value
            else if
              lib.elem key [
                "name"
                "start_script"
                "stop_script"
              ]
            then
              builtins.toJSON value
            else
              toString value;
        in
        "${key} = ${text}\n"
      ) attrs
    );

  valueType =
    with lib.types;
    oneOf [
      bool
      int
      str
      (listOf str)
    ];

  userDir = "/etc/falcond/profiles/user";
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

    settings = lib.mkOption {
      type = lib.types.nullOr (lib.types.attrsOf valueType);
      default = null;
      example = {
        enable_performance_mode = true;
        scx_sched = "none";
        vcache_mode = "none";
      };
      description = "Contents of config.conf. null leaves the file to falcond and the GUI.";
    };

    profiles = lib.mkOption {
      type = lib.types.attrsOf (lib.types.attrsOf valueType);
      default = { };
      example = {
        factorio = {
          name = "factorio";
          performance_mode = false;
        };
      };
      description = "User profiles. Each needs a name; other keys override the shipped profile.";
    };

    gui.enable = lib.mkEnableOption "falcond-gui";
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
    services.scx-loader = {
      enable = lib.mkDefault true;
      config.default_mode = lib.mkDefault "Auto";
    };

    services.power-profiles-daemon.enable = lib.mkDefault (
      !config.services.tuned.enable && !config.services.tlp.enable
    );

    # TLP users get the same D-Bus interface from tlp-pd (not in older nixpkgs).
    services.tlp = lib.optionalAttrs (options.services.tlp ? pd) {
      pd.enable = lib.mkDefault config.services.tlp.enable;
    };

    environment.systemPackages = [
      cfg.package
    ]
    ++ lib.optional cfg.gui.enable self.packages.${pkgs.stdenv.hostPlatform.system}.falcond-gui;

    environment.etc =
      lib.optionalAttrs (cfg.settings != null) {
        "falcond/config.conf".text = render cfg.settings;
      }
      // lib.mapAttrs' (
        id: profile: lib.nameValuePair "falcond/profiles/user/${id}.conf" { text = render profile; }
      ) cfg.profiles;

    # Members of this group can edit profiles in the GUI.
    users.groups.falcond = lib.mkIf cfg.gui.enable { };
    systemd.tmpfiles.rules = [
      (if cfg.gui.enable then "d ${userDir} 2775 root falcond -" else "d ${userDir} 0755 root root -")
    ];

    systemd.services.falcond = {
      description = "Falcon Daemon Service";
      wantedBy = [ "graphical.target" ];
      restartTriggers = [
        (builtins.toJSON [
          cfg.settings
          cfg.profiles
        ])
      ];
      after = [
        "multi-user.target"
        "dbus.service"
        "scx_loader.service"
        "power-profiles-daemon.service"
        "tlp-pd.service"
        "tuned-ppd.service"
      ];
      wants = [ "scx_loader.service" ];
      # sudo wrapper, plus env and whatever profile scripts call
      path = [
        "/run/wrappers"
        "/run/current-system/sw"
      ];
      serviceConfig = {
        ExecStart = lib.getExe cfg.package;
        Restart = "on-failure";
        StateDirectory = "falcond";
        RuntimeDirectory = "falcond";
      };
    };
  };
}
