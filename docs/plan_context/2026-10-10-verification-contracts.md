# Verification Contract Audit

Baseline: `f4b15a8`. This is a source/test audit, not a new runtime campaign.
Existing assertions are evidence of intended behavior; downstream acceptance
remains separate from producer validation.

## Implemented Scope

- `archive.verify` delegates to `verifyRange`. Decoded output streams through a
  CRC/count/limit sink, but each packed folder is borrowed in full or allocated
  in full by `RangeSource.readRange`. Short callback reads do not establish
  bounded packed-input storage. AES intermediates and decoded encoded-headers
  can also be retained. Metadata decoding precedes payload resource admission;
  a caller-controlled allocator remains necessary to bound that work.
- The separate raw `codec.verifySingleCoder` reader/writer API supports LZMA and
  Deflate64 without whole-input retention. Archive range verification does not
  yet call it. Its diagnostic cursor describes consumption, not the damaged
  byte, and output remains provisional until successful completion.
- Source errors preserve OOM and map read failure to `InputReadFailed`.
  Decoder/sink resource errors remain distinct from malformed input. Existing
  tests cover short reads, immediate read failure, resource admission before
  payload reads, codec allocation failures, and slice-verification allocation
  sweeps. These do not establish exhaustive owning-range or retained-extraction
  allocation/read-failure parity.
- C opens perform retained extraction, with successful handles owning decoded
  contents and copied names until close. Creation buffers are freed with
  `z7z_free` and their original length. The C API has no range verifier,
  caller-allocator option, or metadata-only inspection function. The C CLI
  continues to exercise that ABI.
- `inspect` returns metadata size/count estimates, not a payload-integrity
  verdict. Plaintext metadata can be inspected without decrypting encrypted
  payloads. Missing decoding passwords currently become `UnsupportedFeature`;
  `PasswordRequired` is distinguished on creation paths only. Existing tests
  explicitly encode that decoding limitation.

## Separate Residuals

1. Reproduce the C open ownership gap with failing-allocation tests. At baseline
   `src/ffi.zig:114`, `:343`, and `:374`, failure in `ArchiveHandle.init` returns
   OOM without releasing already decoded `ArchiveContents`. The initializer
   unwinds its own name allocations only. This static finding needs its own
   red-first fix; it is not covered by the published metadata cleanup fix.
2. Add owning-range allocation sweeps and late read-failure/EOF controls across
   signature, next-header, encoded-header pack, and payload phases. Add retained
   extraction sweeps with multiple file allocations. Baseline source pointers:
   `src/range_source.zig:45`, `src/archive.zig:1295`, `:1660`, and `:1754`.
3. Specify and test missing-password decoding separately from unsupported codecs
   and metadata-only inspection. Do not label either unverified inspection or
   checksum-bypassed verification as fully integrity-verified.
4. Replace whole-packed-folder custody in a separate measured change; preserve
   decoder graph/decryption behavior and the existing slice API. Do not infer
   that streaming decoded output already solves packed-input memory growth.

## Selected Change

Add `VerifyOptions.verify_checksums: bool = true`. Setting it false skips only
7z start-header, next-header, pack-stream, folder, and substream CRC comparisons,
including encoded-header pack/folder CRCs. Retained reads, inspection, and C
opens keep strict defaults. Codec-internal checks remain enabled.

Controls must pair checksum-only failures with pristine success, exercise slice
and owning-range paths, preserve pack bounds/digest-vector shape checks, and
reject malformed structure and decoding even when CRC comparisons are off.
Resource admission, OOM, read errors, and cursor/byte accounting remain active.
This option is intended for checksum-contribution measurement; success with it
disabled does not establish integrity against the stored 7z CRCs.

The first bounded test-admission attempt expired before execution. No behavioral
failure or checksum implementation is claimed. The unrun test draft is retained
outside the build tree; production source remains at the audited baseline.
