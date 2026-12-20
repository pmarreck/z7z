# Archive lab migration

The only frontend is built from `pages/page.html`. The site root,
`index.html` and `README.html` serve the same document. Preserve `#lab` and
`#cli`, browser history, page metadata, Markdown-derived CLI example and
script-free fallback. Do not change the native CLI, Zig API or C ABI.

## Boundaries

- Use the project's pinned Elm 0.19.2 and offline Nix package sources.
  Elm owns file selection, method, command parsing, validation, error
  recovery, navigation, help, reset and the view. Replace the old JavaScript
  UI rather than running two controllers.
- Keep the three synthetic files, one volatile archive, 16 KiB archive
  bound and 24 MiB Wasm ceiling. No uploads, shell or persistent storage.
  Pass only validated file masks (1 through 7) and Copy or LZMA2 to the
  existing Zig engine. Buttons and commands should follow one path.
- Keep the existing five demo verbs. Support a bounded subset of native
  invocations such as `create -1 sample.7z notes.txt station.json`,
  `list sample.7z` and `test sample.7z`. Check a novel input against the
  native binary. Reject unknown files and options with actionable diagnostics
  and no archive mutation. Test recovery after a bad command.
- Give each worker request an ID. Reject malformed replies, drop stale
  results and terminate the worker on reset. Keep keyboard, renderer and
  worker adapters separate from the model.

## Editor integration gate

The Elm lab shipped in `31de4e8` with a lab-specific ASCII prompt and
cursor pass. The optimized build, 65 Elm tests, elm-review, browser checks
at 320, 390, 1360 and 3440 pixels, and all 14 independent archive round
trips passed. Recheck those contracts when replacing the local modules.

The lab pins xattr_stream LineEditor v1 and its MIT notice at `e847b17`
in Nix. The shared editor handles printable ASCII, split escape sequences,
history, draft recovery and cursor-aware paste. The lab supplies its prompt,
96-character limit, 30 history entries, Ctrl+A/E aliases and pasted
argument separators. No sibling checkout is required.

Keep the existing cursor pass until a tested renderer revision is published.
Pin the renderer and license separately, keeping commands and theme here.

- Enter `verfy`, press Left twice, insert `i`, then Enter. Compare the
  submitted command and outcome with direct `verify`. Check painted cells
  through Home, End, arrows, Delete, Backspace, paste, wrap, resize and refocus.
- Preserve the single block and scoped transparent native carets from
  `b6f0d2a`. Drive the cell pulse at 0, 250, 500, 750 and 1000 ms and expect
  full, half, bare, half and full. Disable the native timer. Blur, inactive
  documents and reduced motion must leave the block steady. Preserve glyphs.
- Preserve `41255a6`: scroll the prompt into view at 1360 by 860 and drag
  from canvas (3,7) to (58,7). Check unchanged scroll at press, move and
  release, clipboard text `7z > cr` and subsequent typing. Use an isolated
  test clipboard. Keep mobile and fragment loads from taking focus.
- Run optimized Elm, formatting, elm-test-rs, elm-review and the complete
  project suite. Exercise the published site at 320 px, phone, laptop and
  3440 by 1440, including keyboard and pointer disclosure feedback, touch,
  zoom, reload, Back/Forward, errors, cancellation and offline fallback.
