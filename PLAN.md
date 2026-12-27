# Echo Roads · build plan

Use [SPEC.md](SPEC.md) for Release 1. The owner has combined phases 1–6 into one gameplay pass. Implement the world and cars, driving simulation, missions, persistence, interface and testing in that order. Review live gameplay captures before authorizing any Android export. Device acceptance remains separate.

## Phase 0 · Android launch

1. Pin Godot 4.8 stable, verify upstream checksums, use Compatibility and a text-only project. Keep the runtime under game/ so repository documents and build tools stay out of the APK.
2. Open an empty gameplay scene with a static coastal diagnostic overlay. Check display and one input without requesting an account or permissions.
3. On a GitHub-hosted Linux runner import, run a headless scene test, capture fixed landscape screenshots under Mesa, export the ARM APK, inspect ABIs, manifest and signature, then upload artifacts.
4. Install on a real phone, open offline, tap the screen, background and resume, reopen. Only a successful phone test and owner approval open Phase 1.

## Later gates

| Phase | Work in order | Acceptance |
|---|---|---|
| 1 | Hatchback handling, test road, touch controls, chase camera, 60 s benchmark | Five minutes of enjoyable driving without a mission |
| 2 | One beach street, surf, weather, tide warnings, three quality settings | Visual review and sustained 30 FPS on Low |
| 3 | 20 Hz transform capture and playback, First Shift, Double Trouble | Smooth ghosts and both missions finish |
| 4 | 800 m square, streamed chunks, traffic, Hot Chai, Tide Race, city changes | Four missions pass win, fail or recovery checks |
| 5 | Rally and sports cars, garage, audio, Daily Route, backup saves | Same seed across devices and saves survive update |
| 6 | Profile heat, trim assets, release signing and AAB, store and privacy drafts | Device budgets pass and release checks are current |

## Risks and controls

- Hosted builds need an authorised GitHub repository and enabled Actions. No local export on the owner's PC.
- Keep the development key stable for upgrades. When a key is unavailable, isolate a one-off install check under its own package ID. No save data in Phase 0.
- Headless tests cannot verify GLES drivers, lifecycle or touch on real hardware. Screenshot frames are for visual inspection only.
- Avoid unbounded data and memory. Cap ghosts at three, recordings at 10 MB, pooled traffic at six on Low. Profile before expanding the map.
- Benchmark first on 3–4 GB RAM hardware. Capture average FPS, 1% low, memory, cold start, draw calls and visible triangles. Repeat after 15 minutes.
