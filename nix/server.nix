{
  lib,
  beamPackages,
  runCommand,
  # the frontend bundle comes from the pnpm package (nix/default.nix)
  bbrf-radio,
}:

let
  pname = "bbrf";
  version = (lib.importJSON ../package.json).version;
  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../package.json
      ../server-next/mix.exs
      ../server-next/mix.lock
      ../server-next/config
      ../server-next/lib
      ../server-next/priv
    ];
  };
  # mix.exs reads the version from ../package.json
  sourceRoot = "source/server-next";

  # copied, not linked, so the closure does not hold the node server and its node_modules
  static = runCommand "bbrf-static-${version}" { } ''
    mkdir -p $out
    cp ${bbrf-radio}/index.js ${bbrf-radio}/index.html ${bbrf-radio}/styles.css ${../favicon-16x16.png} $out/
    mv $out/*-favicon-16x16.png $out/favicon-16x16.png
  '';
in
beamPackages.mixRelease {
  inherit pname version src sourceRoot;

  mixFodDeps = beamPackages.fetchMixDeps {
    pname = "${pname}-deps";
    inherit version src sourceRoot;
    hash = "sha256-MVAhWaDpnIuQHs4EMF2TvlrH30g8G3KISJD2xxn9fUA=";
  };

  # exqlite would download a precompiled NIF, which the sandbox forbids
  postPatch = ''
    echo 'config :exqlite, force_build: true' >> config/config.exs
  '';

  postInstall = ''
    ln -s ${static} $out/static
  '';

  passthru = { inherit static; };

  meta = {
    description = "browse, favorite and play online radios in your browser";
    homepage = "https://github.com/vhsconnect/bbrf-radio";
    license = lib.licenses.gpl2Only;
    platforms = lib.platforms.unix;
    mainProgram = "bbrf";
  };
}
