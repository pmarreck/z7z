# z7z

[![Mechatron Prime CI](https://img.shields.io/endpoint?url=https%3A%2F%2Fthelio-nixos.tail66c90.ts.net%2Fbadges%2Fz7z.json&style=for-the-badge)](https://thelio-nixos.tail66c90.ts.net/mechatron-prime/)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Check a 7z archive before extracting it. z7z is a cleanroom Zig implementation with a command line and C API for creating, listing, testing and extracting archives. The Zig API can verify contents without keeping the decoded files in memory.

[Try the 7z archive lab](https://pmarreck.github.io/z7z/README.html) to compress sample files in your browser, flip a bit and see the CRC check catch it.

Run `nix build` in the repository root, then list the two files in the included Deflate sample.

```console
$ ./result/bin/z7z list src/fixtures/deflate/plain.7z
Files: 2
Size          Name
----          ----
278528        a.bin
90112         b.bin
```

During the [LZMA2 verification benchmark](tests/benchmark/2026-09-12-lzma2-flush.md), ten in-memory checks of a 1 MiB payload used 744 ms of CPU time on a Threadripper 3990X running Linux.

## Features

- **LZMA2 compression** — BT4+HC2/HC3 match finder, forward optimal parser, parallel compression
- **AES-256-CBC encryption** — password-protected archives with `-p`/`--password`
- **BCJ x86 filter** — executable pre-processing for better compression
- **MIME-grouped solid blocks** — content-based file type detection via libmagic (`--solid`/`--no-solid` overrides)
- File metadata includes mtime, birth time, optional access time and POSIX permissions.
- **Extended attributes** — xattrs preserved on macOS and Linux, including `com.apple.ResourceFork` (resource forks); stored as custom property 0x7A, invisible to 7zz (`7zz t` validates clean). Ephemeral xattrs (`com.apple.quarantine`, etc.) are excluded. Use `--no-xattr` to skip
- **Symlink support** — with path-traversal security
- **Deep verification API** — Zig-native metadata stats, expansion guardrails, streaming CRC verification, and seekable range input without retaining extracted payloads
- **Deflate decoding** via Zig 0.16's standard library, including BCJ, BCJ2, and encrypted pipelines.
- **Deflate64 decoding** with a 64 KiB history and extended lengths, including BCJ2 inputs.
- **BZip2 decoding** through pinned pure-Zig bzip2z, with checked allocation budgets and preserved sink errors. BCJ2 pull integration remains pending.
- **Additional decode filters**: Delta, Swap2/Swap4, ARM, Thumb, ARM64, PowerPC, SPARC, IA64, and RISC-V.
- **Progress reporting** — rate/ETA on interactive terminals
- **stdin/stdout** — pipe support via `-`/`@stdin`/`@stdout`
- **Cross-platform** — macOS aarch64, Linux x86_64/aarch64, Windows x86_64/aarch64

## Architecture

```
CLI (C) ──► C FFI boundary ──► Zig core (pure logic, no I/O)
```

All business logic lives in the Zig core with no direct I/O. The C FFI is exercised by the C CLI, so Zig consumers can import the Zig module directly when they need allocator-aware APIs such as `archive.inspect()`, `archive.verify()`, and `archive.verifyRange()`.

### Raw Streaming Verification

<details>
<summary>Raw Deflate64 and LZMA API, memory limits and diagnostics</summary>

`codec.verifySingleCoder(coder, reader, writer, packed_size, unpack_size,
options, diagnostic, allocator)` accepts a `metadata.Coder`, `*std.Io.Reader`,
and `*std.Io.Writer`. It currently supports raw Deflate64 (`04 01 09`) and
LZMA (`03 01 01`), with one input and one output stream. Other methods or
coder graphs return `UnsupportedMethod`; there is no whole-buffer fallback.

The caller supplies the compressed payload length and exact decoded length.
Memory depends on the dictionary and fixed buffers, not entry size. Set
`ReaderCoderOptions.max_dictionary_size` to bound the LZMA dictionary allocation,
and use a budgeted allocator for a total memory limit. Decoded bytes go to the
caller's writer, which can compute CRC-32 without retaining output. The caller
must check that checksum and flush its writer; the codec does neither. Partial
output on any error is unverified.

For ZIP LZMA, parse the nine-byte ZIP method header first, pass its five-byte
properties separately in `coder`, and subtract nine from the packed size.
Set `require_lzma_end_marker` when ZIP general-purpose flag bit 1 is set.
Otherwise both marker-bearing and correctly terminated size-delimited streams
are accepted. Trailing compressed bytes and decoded-size mismatches are rejected.

`CoderDiagnostic` is populated on return, including failure. Its byte/bit cursor
is relative to the raw compressed payload and excludes decoder read-ahead;
Deflate64 reports consumed bits (excluding final padding), LZMA reports consumed
bytes. This is a parser stopping position, not a claim about which byte was
originally damaged. Add the container payload offset when reporting a file
location. Allocation, property, and unsupported-method errors before decoding
leave a zero cursor. Reader/writer failures remain `ReadFailed`/`WriteFailed`,
separate from `DecompressFailed` and resource errors. A failed operation must
not be resumed from the underlying reader's current position.

</details>

The [feature matrix](docs/coverage/feature-matrix.json) records tested paths and
remaining gaps. PPMd and general coder-graph support are still incomplete;
development oracles are retained until the verification inventory is complete.

## Performance

Run `./bm` for the current benchmark suite. It records compression timings plus a `z7z verify (25x)` microbenchmark over deterministic text, uniform random, gaussian/semi-compressible, and fake-tree datasets in `tests/benchmark/benchmark.log`.

## Building

Nix supplies Zig 0.16.0. The test suite and development shell also need GitHub
SSH access to the private corruption-reader test dependency.

```sh
./build                            # ReleaseFast build
./build_all                        # ReleaseFast builds for all 5 supported targets
./test                             # full test suite
./bm                               # benchmark suite
```

Or with Nix:

```sh
nix develop                        # enter dev shell
nix build                          # build package
nix build .#pages -o result-pages  # open result-pages/README.html locally
nix flake check                    # run checks
```

## Usage

```sh
nix build
./result/bin/z7z create example.7z README.md LICENSE
./result/bin/z7z list example.7z
./result/bin/z7z test --no-progress example.7z
./result/bin/z7z extract -ooutdir/ example.7z
./result/bin/z7z --help
```

## Status

Run `nix develop -c ./corruption-coverage --output /tmp/z7z-coverage archive.7z`
to assess seeded mutation detection across four profiles with simultaneous
confidence bounds. See [the coverage protocol](docs/corruption-coverage.md) for
sampling assumptions, classification, limits, and replay.

This is an active work in progress. See [PLAN.md](PLAN.md) for the roadmap.

## License

[MIT](LICENSE)
