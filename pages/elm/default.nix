# Offline production bundle for the archive lab.
{ pkgs, lineEditor }:
let
  fs = pkgs.lib.fileset;
in
pkgs.stdenvNoCC.mkDerivation {
  name = "z7z-pages-elm";
  strictDeps = true;
  src = fs.toSource {
    root = ./.;
    fileset = fs.unions [ ./elm.json ./src ];
  };
  nativeBuildInputs = [ pkgs.elmPackages.elm pkgs.uglify-js ];
  buildPhase = import ./nix/setup.nix { inherit pkgs lineEditor; } + ''
    set -o pipefail
    GHCRTS="-N2 -A16m" elm make src/Main.elm --optimize --output=elm.js
    uglifyjs elm.js --compress "pure_funcs=[F2,F3,F4,F5,F6,F7,F8,F9,A2,A3,A4,A5,A6,A7,A8,A9],pure_getters,keep_fargs=false,unsafe_comps,unsafe" \
      | uglifyjs --mangle --output elm.min.js
    test -s elm.min.js
  '';
  installPhase = ''
    mkdir -p "$out"
    cp elm.min.js "$out/"
    for package in "$ELM_HOME"/${pkgs.elmPackages.elm.version}/packages/elm/*/*; do
      printf '\n%s\n' "elm/$(basename "$(dirname "$package")")"
      cat "$package"/LICENSE*
    done > "$out/notices"
    printf '\nxattr_stream LineEditor v1\n' >> "$out/notices"
    cat ${lineEditor.license} >> "$out/notices"
  '';
}
