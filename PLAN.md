# PLAN

Completed work: [log](docs/PLAN_LOG.md). Detailed requirements and original wording: [context](docs/plan_context/2026-09-24-migration-context.md).

## Current Milestone

- [x] Move the archive lab to Elm. Preserve both public URLs, static HTML and the no-upload Wasm engine. Verify optimized builds, command handling, responsive views and elm-review. (impact: 6, exposure: 9, upfront: 7, carrying: 4, context: docs/plan_context/archive-lab.md, done: 2026-12-20T16:04:35.284655610-05:00, commit: 31de4e8, id: 01a294df89c4744abd7e7f54d1c2dfd7)
- [ ] Integrate the shared Ghostty renderer when its tested revision is published. The Elm editor is pinned at xattr_stream e847b17. Recheck insertion, pulse and selection with the shared renderer before deployment. (impact: 5, exposure: 9, upfront: 5, carrying: 3, context: docs/plan_context/archive-lab.md, id: 01a294df89c47f838ceceb834f3a40b4)

- [x] Build and publish the interactive README with bounded local 7z creation, inspection, verification and independent replay checks, then verify Pages and link it from GitHub. (impact: 5, exposure: 8, upfront: 6, carrying: 3, done: 2026-12-20T09:44:19.156834963-05:00, commit: a0ab648, id: 01a293cae3067ca186c7791327417e4b)

- [x] Repin BZip2 after Progrez 531452a, align both manifests, pass local gates and exact-commit CI, and deliver the independently confirmed package hash to validate (done 2026-10-15 14:27 EDT; commit 34ea2b0).
- [ ] Remove personal home paths from the 12 tracked documents and provenance files reported by validate; retain provenance meaning, validate JSON and run complete gates before publication without rewriting history (context: docs/plan_context/2026-12-02-consumer-inbox.md).
- [x] Add ./corruption-coverage with four published profiles, pristine controls, replay, simultaneous confidence bounds and regression tests; complete 24000-case campaign and all local gates (done 2026-10-15 14:16 EDT; context: docs/corruption-coverage.md).
- [ ] Review and adopt corruption-reader 0.10.0 fe464b1, recheck transitive pins, and run runner contracts, real-adapter replay and complete Nix gates; preserve side files before supporting pattern/WAT profiles (context: docs/plan_context/2026-12-02-consumer-inbox.md).
- [ ] Adjudicate the 54 accepted mutations from the fixed-seed coverage campaign using replay and independent archive checks before classifying decoder defects (context: docs/corruption-coverage.md#measured-campaign).
- [x] Reconcile inbox requests and plan priorities, retire completed rows, preserve explicit holds, and queue the unresolved stdin timestamp choice (done 2026-10-14 14:44 EDT).
- [x] Fix C open ownership after handle-allocation failure; pass allocation controls, complete local gates and exact CI (done 2026-10-10 19:19 EDT; commit cc626ef).
- [x] Adopt BZip2 54c12fa in both manifests; pass complete local gates and exact CI (done 2026-10-10 18:47 EDT; commit fb1eae2).

## Next Unblocked Work

- [ ] Draft the per-finding severity audit for validate using specification, damage and producer evidence, never reader tolerance; change no routing before owner review (context: docs/plan_context/2026-12-02-consumer-inbox.md).
- [ ] Audit six local branches and five worktree registrations for ownership, dirty files and unique commits; preserve needed work before retiring verified obsolete allocations and report counts to the coordinator (context: docs/plan_context/2026-12-02-consumer-inbox.md).
- [ ] Compare oracle stdin metadata with the delivered epoch/0644 request, then implement the agreed defaults and timestamp/permissions options; filename selection already exists via --if/--input-filename (context: docs/plan_context/2026-12-02-consumer-inbox.md).
- [ ] Audit corruption-probe replay definitions for sparse shotgun (8..16 distinct bits/32-byte window), dense nuke (4096-byte default), and badonkachomp; preserve historical results and add known-valid specificity controls.
- [ ] Refine typed LZMA2 findings and byte-offset diagnostics for validate without fabricating corruption origins (context: docs/plan_context/2026-09-24-migration-context.md#task-02).
- [ ] Cover repeated LZMA2 property changes and audit legacy LZMA property acceptance against the reader API's 4 KiB dictionary minimum and full lc/lp range.
- [ ] Add owning-range late-read/EOF/allocation sweeps and retained multi-file allocation controls, preserving resource errors and cleanup (context: docs/plan_context/2026-10-10-verification-contracts.md).

## Verification Roadmap

- [ ] Complete the cleanroom feature/parameter inventory, explicit unknowns/exclusions, test provenance, and optimized baseline; audit production versus development dependencies (context: docs/plan_context/2026-09-24-migration-context.md#task-05).
- [ ] Build the seeded compatibility corpus with independent payloads, metadata, malformed cases, transformed-data witnesses, bidirectional checks where encoding exists, and retained/sink/range/C ABI coverage (context: docs/plan_context/2026-09-24-migration-context.md#task-11).
- [ ] Finish BZip2 sink/error/allocator, legacy/multiblock, RUNA/RUNB overflow, randomized-block, maximum-RLE and concatenated-member coverage (context: docs/plan_context/2026-09-24-migration-context.md#task-17).
- [ ] Close remaining codec/filter gaps and audit LZMA/LZMA2/BCJ/BCJ2/AES paths and Zstd extension status; test legal properties and tail conditions before each integration (context: docs/plan_context/2026-09-24-migration-context.md#task-19).
- [ ] Complete coder graphs and encrypted/filter combinations; reproduce folder totals, bind-index, simple-pipeline and BCJ2 unused-byte concerns (context: docs/plan_context/2026-09-24-migration-context.md#task-23).
- [ ] Complete header/external-metadata/substream/CRC/flag/name/time/attribute checks and unknown properties, including empty entries, large offsets, SFX prefixes, trailing bytes and split volumes (context: docs/plan_context/2026-09-24-migration-context.md#task-26).
- [ ] Stream packed input within solid folders through decryption and multi-stream pipelines with explicit memory accounting, preserving current slice APIs (context: docs/plan_context/2026-09-24-migration-context.md#task-28).
- [ ] Distinguish missing decoding passwords from unsupported codecs; preserve OOM/resource-versus-damage mappings and unverified metadata-inspection scope (context: docs/plan_context/2026-10-10-verification-contracts.md).
- [ ] Verify consumer inspection/deep/range/volume/password/cancellation/progress contracts, RESET regressions, hostile metadata and concurrent limits while preserving ZIP/RAR boundaries and dogfooded C ABI (context: docs/plan_context/2026-09-24-migration-context.md#task-31).
- [ ] Confirm downstream adoption and replay receipts separately from producer shipment; specify checksum-absent verification strength and ambiguous outcomes (context: docs/plan_context/2026-09-24-migration-context.md#task-34).
- [ ] Pass every applicable matrix cell, boundary/combination sweep, independent review, differential fuzzing, real-world corpus, performance check and supported-platform runtime gate (context: docs/plan_context/2026-09-24-migration-context.md#task-39).
- [ ] Reconcile the latest official 7z feature set and document measured gaps; obtain approval for any obsolete-feature exclusion before declaring parity (context: docs/plan_context/2026-09-24-migration-context.md#task-43).
- [ ] Remove development oracles only after full parity acceptance, replacing live checks with independent fixtures and proving the full workflow and production closures remain covered (context: docs/plan_context/2026-09-24-migration-context.md#task-45).

## Holds And Owner Decisions

- [ ] Resume the parked default-true archive checksum-control draft only after renewed scope authorization; preserve paired CRC/structure tests and do not count compile failures as behavioral RED (context: docs/plan_context/2026-10-10-verification-contracts.md).
- [ ] Resolve PPMd source-lane and component-notice evidence before requesting adaptation approval; after approval require exact 7z variant, reset, memory, truncation and integration evidence before marking decoding supported (context: CODE_REVIEW.md).

## Deferred Work

- [ ] Investigate HC4/hot-path optimization and encoder decomposition only with profiling and benchmark guards; retain metadata/encoder feature regressions (context: docs/plan_context/2026-09-24-migration-context.md#task-50).
- [ ] Add batched z7z_file_entry_read only when a real large-archive consumer needs it (context: docs/plan_context/2026-09-24-migration-context.md#task-66).
- [ ] Deliver approved CLI translation scope after text stabilizes, reconciling the historical 30-language request with the shared i18n policy (context: docs/plan_context/2026-09-24-migration-context.md#task-59).
- [ ] Add --simple/--ascii, --no-ansi/--no-color, and structured JSON output with deterministic renderer and CLI tests (context: docs/plan_context/2026-09-24-migration-context.md#task-60).
