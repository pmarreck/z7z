# Consumer Follow-up

## Corruption Reader 0.10.0

Reviewed `docs/consumer_cli.md` and `docs/profile_dsl.md` at producer revision
`fe464b1c78c60702406b9329e582e300879f2d63` (`r150-fe464b`). This is a
release notice, not a request to reorder existing work. The current z7z pin
remains `ac62a738a17ca61a8c74f57952138972ce66b7b6`; no adoption or new
runtime verification is claimed by this review.

Consumer CLI v1 remains the contract. The existing runner calls streaming
`corrupt` with temporary-file emission for sniper, bolter, shotgun and nuke.
These profiles use neither pattern zones nor WAT modules. Keep their fixed
sampling definitions and preserve the October campaign as historical evidence.

For future profile expansion:

- Pattern zones locate triggers in content. More than 4096 events move into
  a side file named by `matches_path` in the report.
- WAT edits also move into that side file above 4096 edits or 64 KiB of edit
  bytes. Replay requires `apply --case RECORD --matches FILE INPUT`.
- Preserve and validate side-file paths, counts and content before removing
  generation scratch space. The current runner retains records but has no
  side-file retention contract. Add failing regression tests before extending
  supported profiles; never claim replay completeness for those profiles yet.
- Insertion can grow output. Revisit scratch-space bounds before allowing
  length-changing profiles; input size alone is no longer an output bound.
- Continue streaming apply for dense cases. Positional views expand their
  piece table up front. Streaming itself does not bound every profile's event
  memory.
- WAT drawing belongs to the producer CLI/C library. Zig can replay emitted
  records without embedding the engine; z7z needs no direct WAT dependency.

The producer reports baseline CPU and Linux amd64, native macOS arm64,
emulated Linux arm64, Windows amd64 under Wine, and header checks. Windows
arm64 runtime testing remains deferred. These are producer-reported results,
not locally repeated consumer qualification.

Adoption requires pin/closure review, focused runner tests, real-adapter replay,
the complete local suite, Nix build and exact-commit CI. Inspect the new
profiling dependency pins instead of assuming the October stale-pin report
still describes the released tree.

## Delivered Stdin Decision

The October 20 walking answer for `z7z-stdin-metadata-default`, revision 1,
was read from the original mail on December 2. Do not ask the old question
again or leave it waiting for delivery.

The requested direction permits oracle parity, explicit `--timestamp` and
`--perms`/`--permissions`, or both, and names Unix epoch time and 0644 (or
the current permission default). Oracle parity and the epoch default may
conflict; measure actual oracle behavior before selecting a contradictory
default. Current z7z synthesizes capture time for stdin.

Answer to whether the CLI can specify the filename: yes. `--if` and
`--input-filename` select the archive entry name for stdin (`cli/main.c`).
Implementation and oracle comparison remain open.

## Severity Audit

The November 6 correction supersedes the November 5 reader-tolerance criterion.
Detection remains strict. WARN denotes a specification violation most likely
made by a writer; FAIL denotes likely damage. Checksum/declared-length
mismatches and data with no specified decode FAIL by default. KNOWN_DEFECT
is a separate downstream class with exit 4, not a new z7z ABI status.

Draft one row per finding with current class, plausible damage and measured
frequency, producer evidence, proposed class, admitted defect signature and
corpus effects separated into real-world and deliberately damaged inputs.
Do not use reader acceptance to assign severity. Leave unknown frequencies
unknown; the aggregate October campaign did not establish per-rule rates.
Send the draft to validate. No routing change is authorized before review.

## Privacy Correction

Confirmed personal home paths in 12 tracked files on December 2:

- `CODE_REVIEW.md`
- `docs/PLAN_LOG.md`
- `docs/plan_context/2026-09-24-plan-before-migration.md`
- `docs/research/2026-09-06-bzip2-integration.md`
- `docs/research/2026-09-06-crc.md`
- `docs/research/2026-09-12-lzma2-flush-oracle.md`
- `src/fixtures/crc/provenance.json`
- `src/fixtures/deflate64/README.md`
- `src/fixtures/filters/README.md`
- `src/fixtures/filters/probe-provenance.json`
- `src/fixtures/filters/provenance.json`
- `tests/benchmark/2026-09-06-codecs.json`

Replace with repository-relative or placeholder paths while preserving the
meaning of provenance. Existing Git history is the rollback path; no history
rewrite is authorized. JSON changes require validation and the full test gate.

## Allocation Audit

December 2 read-only census still shows six branches and five worktree
registrations, including one missing temporary checkout marked prunable.
No deletion or pruning has occurred. Five per kind is the limit. Inspect each
checkout's ownership and dirty/untracked content, and prove commit reachability
and integration before retirement. A missing directory or prunable flag alone
does not authorize deletion. Preserve the held PPMd files in the main checkout.
Report before/after counts and any specific preservation blockers to the
coordinator.
