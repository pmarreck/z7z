{ pkgs, zig, zigDeps, self, elmApp }:
let
  fs = pkgs.lib.fileset;
  kernel = pkgs.runCommand "z7z-wasm" {
    nativeBuildInputs = [ zig ];
    src = fs.toSource {
      root = ../.;
      fileset = fs.unions [ ./demo.zig (fs.fileFilter (f: f.hasExt "zig") ../src) ];
    };
  } ''
    export HOME=$TMPDIR ZIG_GLOBAL_CACHE_DIR=$TMPDIR/cache
    mkdir -p "$out" bzip
    tar xzf ${zigDeps}/p/bzip2z-*.tar.gz -C bzip --strip-components=1
    zig build-exe -target wasm32-freestanding -O ReleaseSmall -fsingle-threaded \
      -fno-entry -rdynamic -fstrip --stack 2097152 --max-memory=25165824 \
      --dep archive -Mroot="$src/pages/demo.zig" \
      --dep bzip2z -Marchive="$src/src/archive.zig" \
      -Mbzip2z=bzip/src/lib.zig \
      -femit-bin="$out/z7z.wasm"
  '';
  ghostty = pkgs.fetchurl {
    url = "https://registry.npmjs.org/ghostty-web/-/ghostty-web-0.4.0.tgz";
    hash = "sha256-kL9HO2x/Q6teUu6Y2CleBPscawe5KOl5VInfHoy4gC4=";
  };
  icons = pkgs.fetchurl {
    url = "https://registry.npmjs.org/lucide-static/-/lucide-static-0.468.0.tgz";
    hash = "sha256-2HxHMl8LKsOtLW8FaInaMrjxIW6v5O1lNLwCeG7/6Mw=";
  };
  rev = self.rev or "";
  count = toString (self.revCount or "");
in pkgs.runCommand "z7z-pages" {
  nativeBuildInputs = [ pkgs.nodejs pkgs.pandoc pkgs.librsvg pkgs._7zz ];
  FONTCONFIG_FILE = pkgs.makeFontsConf { fontDirectories = [ pkgs.dejavu_fonts ]; };
  src = fs.toSource {
    root = ../.;
    fileset = fs.unions [ ./. ../tests/pages.mjs ../README.md ../LICENSE ];
  };
} ''
  export HOME=$TMPDIR
  mkdir -p "$out" ghostty icons scratch
  tar xzf ${ghostty} -C ghostty --strip-components=1
  tar xzf ${icons} -C icons --strip-components=1
  ln -s "$src"/{pages,tests,README.md,LICENSE} .
  node pages/generate.mjs ${kernel}/z7z.wasm "$out" "${rev}" "${count}" ${elmApp}
  rsvg-convert -w 180 -h 180 pages/mark.svg -o "$out/icon.png"
  rsvg-convert preview.svg -o "$out/preview.png"
  node tests/pages.mjs "$out" "$TMPDIR/scratch"
''
