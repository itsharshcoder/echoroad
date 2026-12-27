# Echo Roads

Read SPEC.md, PLAN.md and DECISIONS.md before editing. Work one approved phase at a time. Stop after each report for phone feedback. Keep the original game and unrelated files intact.

- Use Godot 4.8 stable, Compatibility, typed GDScript, text scenes, English translation files and offline data. Runtime paths start in game/.
- Build, import, render and test only on hosted runners. From the repository root on CI run bash ci/android.sh. The Android workflow supplies the SDK, JDK and runner environment.
- Keep project files and authoring scratch space on D: on the owner's PC. Never commit keys, exports, .godot/ or credentials.
- Release 1 budgets on Low are 30 FPS, 24 FPS 1% low, fewer than 150 draw calls and 150k visible triangles, under 600 MB RAM, under 150 MB APK and cold start under 10 s.
- Log decisions and asset licences. Report actual tests, untested items, build link, known issues and up to eight phone checks. No performance estimates from CI.
