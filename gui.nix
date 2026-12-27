{
  lib,
  rustPlatform,
  pkg-config,
  wrapGAppsHook4,
  glib,
  gtk4,
  libadwaita,
  falcond,
  inputs,
}:

let
  src = inputs.falcond-gui;
in
rustPlatform.buildRustPackage {
  pname = "falcond-gui";
  version = (lib.importTOML "${src}/falcond-gui/Cargo.toml").package.version;

  inherit src;
  sourceRoot = "source/falcond-gui";
  cargoLock.lockFile = "${src}/falcond-gui/Cargo.lock";

  nativeBuildInputs = [
    pkg-config
    wrapGAppsHook4
    glib
  ];
  buildInputs = [
    glib
    gtk4
    libadwaita
  ];

  # Point upstream's FHS paths at ours.
  postPatch = ''
    grep -rlZ /usr/share/falcond src | xargs -0r sed -i \
      -e 's|/usr/share/falcond/profiles/user|/etc/falcond/profiles/user|g' \
      -e 's|/usr/share/falcond|${falcond}/share/falcond|g'
  '';

  postInstall = ''
    install -Dm644 res/com.pikaos.falcondgui.desktop -t $out/share/applications
    install -Dm644 res/com.pikaos.falcondgui.png -t $out/share/icons/hicolor/512x512/apps
  '';

  meta = {
    description = "GTK4 interface for falcond";
    homepage = "https://git.pika-os.com/custom-gui-packages/falcond-gui";
    license = lib.licenses.mit;
    mainProgram = "falcond-gui";
    platforms = [ "x86_64-linux" ];
  };
}
