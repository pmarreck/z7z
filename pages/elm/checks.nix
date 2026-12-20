{ pkgs, lineEditor ? null }:
let
  inherit (pkgs) elmPackages;
  fs = pkgs.lib.fileset;

  # elm-review sizes its parser pool from os.cpus().length - 1.
  reviewCpus = pkgs.writeText "elm-review-cpus.cjs" ''
    const os = require("node:os");
    const cpus = os.cpus().slice(0, 2);
    os.cpus = () => cpus;
  '';
in
pkgs.stdenvNoCC.mkDerivation {
  name = "z7z-pages-elm-checks";
  strictDeps = true;
  src = fs.toSource {
    root = ./.;
    fileset = fs.unions [ ./elm.json ./src ./tests ./review/elm.json ./review/src ];
  };
  nativeBuildInputs = [
    elmPackages.elm
    elmPackages.elm-format
    elmPackages.elm-test-rs
    elmPackages.elm-review
    pkgs.nodejs
  ];
  buildPhase = import ./nix/setup.nix {
    inherit pkgs lineEditor;
    checks = true;
  } + ''
    elm-format --validate src tests review/src
    export GHCRTS="-N2 -A16m"
    elm-test-rs --offline --workers 1 --compiler "$(command -v elm)"
    NODE_OPTIONS="--require=${reviewCpus}" elm-review --offline --compiler "$(command -v elm)"
  '';
  installPhase = "touch $out";
}
