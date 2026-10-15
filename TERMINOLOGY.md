# z7z Terminology

Project definitions used by [INTENT.md](INTENT.md) and the
[cleanroom format specification](SPEC_7Z_CLEANROOM.md).

- **Signature Header**: Fixed 32-byte header at offset 0 of every .7z file
- **Next Header**: The metadata region containing file listings, codec info, etc.
- **Folder**: A group of one or more files compressed together through a coder pipeline
- **Coder**: A compression or encryption algorithm (LZMA2, Copy, 7zAES, etc.)
- **Pack Stream**: Compressed data in the archive body
- **NID**: Node/Property ID - single-byte tags that identify header sections
- **Varint (UINT64)**: 7z's variable-length 1-9 byte integer encoding

## Validation Consumers

z7z reports typed archive errors and decoder locations. Downstream verdicts,
deviations, observations, and verification depth belong to the consumer's
published contract, defined by validate's `TERMINOLOGY.md`; they are not new
z7z status codes. Reader tolerance does not justify downgrading a proven
violation. Allocation failures, unsupported codecs, and resource ceilings must
remain distinguishable from damaged input. Report only established offsets;
when a diagnostic cursor is merely the point of consumption, do not describe
it as the exact origin of corruption.
