{
  lib,
  stdenv,
  runCommand,
  zig_0_16,
  inputs,
}:

let
  # Version and dependency hashes are read from upstream, so updates need no edits here.
  lines = file: lib.splitString "\n" (builtins.readFile "${inputs.falcond-src}/falcond/${file}");

  capture =
    file: regex:
    let
      found = lib.findFirst (m: m != null) null (map (builtins.match regex) (lines file));
    in
    if found == null then throw "falcond: no match for ${regex} in ${file}" else builtins.head found;

  version = capture "debian/changelog" "falcond \\(([0-9.]+)-.*";
  zigHash = name: capture "build.zig.zon" ".*\"(${name}-[^\"]+)\".*";

  zigDeps = runCommand "falcond-zig-deps" { } ''
    mkdir $out
    cp -r ${inputs.otter-conf} $out/${zigHash "otter_conf"}
    cp -r ${inputs.otter-desktop} $out/${zigHash "otter_desktop"}
    cp -r ${inputs.otter-utils} $out/${zigHash "otter_utils"}
    chmod -R u+w $out

    # Zig 0.16 resolves the unused PipeWire dependency even when disabled.
    zon=$(echo $out/otter_desktop-*/build.zig.zon)
    grep -qF '.pipewire = .{' "$zon"
    sed -i '/^[[:space:]]*\.pipewire = \.{/,/^[[:space:]]*},/d' "$zon"
  '';
in
stdenv.mkDerivation {
  pname = "falcond";
  inherit version;

  src = inputs.falcond-src;
  sourceRoot = "source/falcond";

  nativeBuildInputs = [ zig_0_16 ];

  dontSetZigDefaultFlags = true;
  zigBuildFlags = [
    "--system"
    "${zigDeps}"
    "-Dcpu=baseline"
    "-Doptimize=ReleaseFast"
    "-Dprofiles-dir=${placeholder "out"}/share/falcond/profiles"
    "-Dsystem-conf-path=${placeholder "out"}/share/falcond/system.conf"
    "-Duser-profiles-dir=/etc/falcond/profiles/user"
  ];

  postInstall = ''
    mkdir -p $out/share
    cp -r ${inputs.falcond-profiles}/usr/share/falcond $out/share/
  '';

  meta = {
    description = "Daemon that applies performance profiles while games run";
    homepage = "https://github.com/PikaOS-Linux/falcond";
    license = with lib.licenses; [
      mit
      lgpl21Plus
    ]; # LGPL: vendored basu
    mainProgram = "falcond";
    platforms = [ "x86_64-linux" ];
  };
}
