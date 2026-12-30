# Echo Roads

Use filtered RTK commands when supported. Keep raw output for parsing and tests. Keep temporary files, RTK_DB_PATH and RTK_TEE_DIR under D:/GameDevelop/echo_tmp. Search narrowly and report deduplicated errors, measured changes and open risks concisely. Load only relevant skills.

Read SPEC.md, PLAN.md and DECISIONS.md. Release 1 development through Phase 6 is approved together. Only preview screenshots and run tests until the owner explicitly approves an Android export. Keep the original game and unrelated files intact.

- Use Godot 4.8 stable, Compatibility, typed GDScript, text scenes, English translation files and offline data. Runtime paths start in game/.
- Build, import, render and test only on hosted runners. From the repository root on CI use bash ci/preview.sh. Reserve bash ci/android.sh for an approved manual export. The Android workflow supplies the SDK, JDK and runner environment.
- Keep project files and authoring scratch space on D: on the owner's PC. Never commit keys, exports, .godot/ or credentials.
- Release 1 budgets on Low are 30 FPS, 24 FPS 1% low, fewer than 150 draw calls and 150k visible triangles, under 600 MB RAM, under 150 MB APK and cold start under 10 s.
- Log decisions and asset licences. Report actual tests, untested items, build link, known issues and up to eight phone checks. No performance estimates from CI.
