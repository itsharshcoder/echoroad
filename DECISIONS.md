# Engineering decisions

- The second, narrower brief governs. Phase 0 contains one static launch check. No car, garage, progression or benchmark until approved.
- Godot 4.8 stable from [Godot releases](https://godotengine.org/download/archive/4.8-stable/), pinned Linux editor and official templates with SHA-256 digests. Compatibility renderer. [Godot Android setup](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html) recommends JDK 17. The prebuilt template requires no native compilation.
- Target API 36. Before Phase 6 recheck [target SDK](https://developer.android.com/google/play/requirements/target-sdk) and [16 KB pages](https://developer.android.com/guide/practices/page-sizes). APK zip alignment is one check. Verify native libraries, the actual AAB and a 16 KB device separately before release.
- The cloud job reads ECHO_KEYSTORE_B64, ECHO_KEY_ALIAS and ECHO_KEY_PASSWORD from repository secrets. Use a dedicated development key with matching store and key passwords. Keep release signing separate. Without these secrets a disposable test identity permits a fresh install only. Remove the old check before retesting. No signing file is included in repository or artifacts.
- Automated scene tests and screenshots cannot certify phone installation, frame rate, battery use or thermal performance.
