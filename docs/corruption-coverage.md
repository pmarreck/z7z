# Corruption Coverage

`./corruption-coverage` measures definite damage detection by the C CLI's full
`test` command against caller-supplied known-good 7z files. Build z7z with
`./build`, then run inside the pinned development shell:

```bash
nix develop -c ./corruption-coverage --output /tmp/z7z-coverage-run archive.7z other.7z
```

The output directory must not exist. Inputs are never modified. The runner
snapshots inputs in `$TMPDIR`, verifies every pristine snapshot, and refuses
duplicate content. It retains hashes, tool versions and executable hashes,
generator reports with complete replay records, per-round outcomes, diagnostics
for non-detections, and `summary.json`. Scratch storage is bounded by the corpus
size plus sixteen generated cases of the largest input; each batch is removed
after verification. Do not use archives larger than the available scratch space.
Per-command timeouts default to 30 seconds, including generation of a batch.
Core dumps are disabled for the runner and its children; crash diagnostics and
replay records are retained instead. This does not change the calling shell.

## Profiles

The runner invokes corruption-reader's consumer CLI v1 without overrides:

| Profile | Published built-in definition |
| --- | --- |
| sniper | Flip one random bit |
| bolter | Flip all bits of one random byte |
| shotgun | Flip 16 distinct bits within a random 32-byte window; skip undersized inputs |
| nuke | Replace a random 4096-byte window with different random bytes; fit smaller files |

Definitions and case records belong to corruption-reader. Generation runs in a
private directory with `CORRUPTION_READER_PROFILES` unset to prevent profile
shadowing. Retained records embed the actual resolved profile. These results do not use historical
corruption-probe definitions.

## Statistical Contract

Defaults are a fixed 2000 attempted rounds per file/profile, master seed 42,
family confidence 95%, and detection target 95%. Set these before the run with
`--trials`, `--master`, `--alpha` (family error probability), and `--target`.
The round range is disjoint across input files; input ordering is recorded.
Do not rerun with different seeds until a desired result appears.

Each file/profile is a separate cell. No-ops and byte-identical outputs are
reported and excluded from the changed-input denominator. Every other outcome
stays in it, including unsupported features, allocation/resource limits,
password requirements, timeouts, and crashes. Only the CLI's explicit
not-archive, checksum, truncation, and structural errors count as detections.
All pristine controls must succeed; a reject-everything verifier aborts the run.
An unchanged applied case invalidates certification: unlike generic identity
profiles, the selected built-ins promise actual changes when applied.

For `m` cells, `n` changed trials and `d` detections, the estimate is `d/n` and
the interval radius is `sqrt(log(2*m/alpha)/(2*n))`, clipped to `[0,1]`.
This uses the bounded independent-observation
[Hoeffding inequality](https://www.stat.cmu.edu/~arinaldo/Teaching/36755/F16/Scribed_Lectures/160831AdvStatTheory.pdf)
and a union bound over cells. It is conservative, including at zero misses.
With one input and 2000/2000 detections in each profile, each lower bound is
about 96.44%. More inputs widen simultaneous bounds unless trials increase.

Inference assumes corruption-reader's seeded draws behave as independent
samples within each cell. Replaying the same rounds does not add evidence.
Intervals describe this corpus and these profile distributions, conditional
on changed bytes. They do not establish coverage of arbitrary archives or all
possible corruption. Pristine acceptance describes only the supplied controls,
not population specificity. Accepted mutations may touch padding or other
semantically irrelevant bits; they are not automatically decoder defects.

Exit 0 means every cell's lower bound exceeds the chosen target. Exit 1 means
the target was not established, including zero eligible trials (null interval).
Exit 2 means an invalid/incomplete experiment, failed pristine control,
generator/protocol/I/O failure, crash or timeout. Crashes and timeouts retain
their outcomes and cause exit 2 even if enough other trials detect damage.
Unsupported and resource results are inconclusive, never counted as detection.
Ambiguous or unknown diagnostics are infrastructure failures. Shell status 137
is conservatively grouped with timeouts; it can also mean an external SIGKILL
and is never attributed to memory exhaustion from that status alone.

## Replay

Use the original input whose SHA-256 matches `inputs.jsonl`, then extract a
record by its round, not its batch-local item number:

```bash
jq -c 'select(.round == 17) | .record' /tmp/z7z-coverage-run/0-sniper/records.jsonl > /tmp/case.json
corruption-reader apply --case /tmp/case.json -o /tmp/mutated.7z archive.7z
./zig-out/bin/z7z test --no-progress /tmp/mutated.7z
```

`Z7Z_COVERAGE_READER` and `Z7Z_COVERAGE_Z7Z` select executable paths; these are
also the injected adapter boundaries for deterministic tests. `./test` runs
the runner's bounded contract tests; full statistical campaigns are explicit.

## Measured Campaign

On 2026-10-15, an optimized build ran 2000 trials per cell with master seed 42,
alpha 0.05 and target 0.95. All three pristine controls passed. The reader pin
was `ac62a738a17ca61a8c74f57952138972ce66b7b6` (version 0.7.0).

| Input fixture | Sniper | Bolter | Shotgun | Nuke |
| --- | ---: | ---: | ---: | ---: |
| `src/fixtures/deflate/plain.7z` | 1971/2000 | 2000/2000 | 2000/2000 | 2000/2000 |
| `src/fixtures/bzip2/small.7z` | 1988/2000 | 1988/2000 | 2000/2000 | 2000/2000 |
| `src/fixtures/lzma2-strict/plain.7z` | 1999/2000 | 2000/2000 | 2000/2000 | 2000/2000 |

Counts are definite detections. Of 24000 changed cases, 23946 were detected
and 54 were accepted. There were no no-ops, unchanged outputs, inconclusive
outcomes, crashes, timeouts or infrastructure failures. The experiment was
complete and exited 1: the all-cells target was not established.

The simultaneous 95% interval for Deflate/sniper was [94.6213%, 100%], despite
its observed detection rate of 98.55%. Both 1988/2000 cells had lower bounds
95.4713%; the 1999/2000 cell had 96.0213%; perfect cells had 96.0713%.
These bounds are per-cell, not a pooled inference. Accepted mutations remain
unadjudicated; their count is not a count of proven decoder defects.

Reproduce with the pinned reader and an optimized z7z build:

```bash
nix develop -c ./corruption-coverage --trials 2000 --master 42 --alpha 0.05 --target 0.95 \
  --output /tmp/z7z-coverage-24000 src/fixtures/deflate/plain.7z \
  src/fixtures/bzip2/small.7z src/fixtures/lzma2-strict/plain.7z
```
