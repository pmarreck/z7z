{ pkgs, lineEditor, checks ? false }:
let
  inherit (pkgs) lib;
  elmHome = import ./elm-home.nix {
    inherit pkgs;
    elm = pkgs.elmPackages.elm;
    projects = [
      { elmJson = ../elm.json; sources = import ../elm-srcs.nix; }
    ] ++ lib.optional checks {
      elmJson = ../review/elm.json;
      sources = import ../review/elm-srcs.nix;
    };
    extraSources = lib.optional checks (import ./test-runner-srcs.nix);
  };
in
''
  export HOME="$TMPDIR"
'' + elmHome + lib.optionalString (lineEditor != null) ''
  # The caller supplies the fixed-output file, not its containing directory.
  if [ -e src/LineEditor.elm ]; then
    echo "Both local and shared LineEditor.elm supplied" >&2
    exit 1
  fi
  cp "${lineEditor}" src/LineEditor.elm
''
