# Engineering decisions

- The second brief defines Release 1. The owner requested a single development pass with a screenshot review before Android builds. The preview workflow runs on main. Android requires a manual dispatch after approval.
- The playable world uses a closed road with four bypasses. Godot renders the generated meshes, streams engine audio and runs the vehicle simulation at 60 Hz. Test drives use scripted pedal and steering input and the same simulation as the player.
- See [RELEASE.md](RELEASE.md) for review scope, known gaps and phone checks.
- Godot 4.8 stable from [Godot releases](https://godotengine.org/download/archive/4.8-stable/), pinned Linux editor and official templates with SHA-256 digests. Compatibility renderer. [Godot Android setup](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html) recommends JDK 17. The prebuilt template requires no native compilation.
- Target API 36. Before Phase 6 recheck [target SDK](https://developer.android.com/google/play/requirements/target-sdk) and [16 KB pages](https://developer.android.com/guide/practices/page-sizes). APK zip alignment is one check. Verify native libraries, the actual AAB and a 16 KB device separately before release.
- The cloud job reads ECHO_KEYSTORE_B64, ECHO_KEY_ALIAS and ECHO_KEY_PASSWORD from repository secrets. Use a dedicated development key with matching store and key passwords. Keep release signing separate. Without these secrets a disposable test identity permits a fresh install only. Remove the old check before retesting. No signing file is included in repository or artifacts.
- Automated scene tests and screenshots cannot certify phone installation, frame rate, battery use or thermal performance.
