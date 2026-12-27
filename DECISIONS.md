# Engineering decisions

- The second brief defines Release 1. The owner requested a single development pass with a screenshot review before Android builds. The preview workflow runs on main. Android requires a manual dispatch after approval.
- The playable world uses a closed road with four bypasses. Godot renders the generated meshes, streams engine audio and runs the vehicle simulation at 60 Hz. Test drives use scripted pedal and steering input and the same simulation as the player.
- See [RELEASE.md](RELEASE.md) for review scope, known gaps and phone checks.
- Godot 4.8 stable from [Godot releases](https://godotengine.org/download/archive/4.8-stable/), pinned Linux editor and official templates with SHA-256 digests. Compatibility renderer. [Godot Android setup](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html) recommends JDK 17. The prebuilt template requires no native compilation.
- Target API 36. Before Phase 6 recheck [target SDK](https://developer.android.com/google/play/requirements/target-sdk) and [16 KB pages](https://developer.android.com/guide/practices/page-sizes). APK zip alignment is one check. Verify native libraries, the actual AAB and a 16 KB device separately before release.
- The cloud job reads ECHO_KEYSTORE_B64, ECHO_KEY_ALIAS and ECHO_KEY_PASSWORD from repository secrets. Use a dedicated development key with matching store and key passwords. Keep release signing separate. Without these secrets a disposable test identity permits a fresh install only. Remove the old check before retesting. No signing file is included in repository or artifacts.
- Automated scene tests and screenshots cannot certify phone installation, frame rate, battery use or thermal performance.

## Realism pass and countryside valley (27 December 2026)

- Ready-made assets come from Poly Haven (CC0, no login, direct glTF/HDR download): 13 scanned models (lamps, bench, diya lantern, brass and clay pots, crate, bucket, basket, picnic table, rock, buoy, potted plant) and two extra 2k sky panoramas (sunset, night). Each model is normalised to a unit-height box, ground-centred and instanced as one MultiMesh per mesh part; Heavy assets are limited to a few instances and small props (basket, planter, potted, bucket, buoy) are hidden on Low.
- Sky follows the clock: day `kloofendal`, golden hour `belfast_sunset`, night `qwantani_night`; the panorama drifts slowly with `Sky.sky_rotation`.
- Voices are now Piper neural TTS (MIT engine, `en_US-lessac-high` radio host, `en_US-ryan-high` dispatcher) generated locally and normalised to -16 LUFS. River ambience loop is synthesized (bubbling band noise, original).
- Countryside valley: a ~600 m stretch on the northbound coast leg (frac .044 to the bazaar edge .327, the maximum continuous room on the 2.17 km closed circuit that already holds the jump ramp, beach promenade, bazaar, high-tide road and pier). `valley_land()` in `road.gd` replaces the coastal profile inside that range with a river channel (3.1 m below the road), pebble banks and a 90-150 m cliff wall on the left, and a grassy slope down to a basin on the right; it blends smoothly into the same coastal terrain at both ends. A separate river ribbon mesh follows the curve with the sea shader in flow mode (turquoise colours, drifting ripples, streaks and bank/rock foam). A wide basin apron and three far mountain layers close the eastern horizon behind the town. Sun, sky and weather at the valley use the normal day cycle, with warm late-afternoon light around phase 130-205.
- The valley slope is real terrain: a fine trimesh (`Valley slope`) gives it collision, the car may leave the tarmac on the right up to 34 m and rolls on the analytic `terrain_rel()` height with grass grip, and the left side keeps a low stone edge. The autopilot path and missions are unchanged.
- Valley road dressing: gravel shoulders, worn dark edge nibbles, repair patches, tar cracks, faded lane paint, 40 loose stones, 13 boulders, river rocks and no guardrails, lamps, gantries or beach props inside the valley. Grass, flowers and bushes fill the banks; trees fill the right slope. Four bird flocks (24 birds, 6 triangles each, CPU-animated) circle over the valley and coast.
- Supervisor review is a manual checklist (no separate supervisor agent type is available in this session).

## Graphics pass (27 December 2026)

- Compatibility (GLES3) has no SSR, no volumetric fog, no DOF blur, no TAA and no per-object motion blur. Each requested effect is therefore built from what Compatibility supports and documented as the closest match:
  - Photoscanned assets: 12 Poly Haven CC0 PBR sets (colour, normal, roughness, AO, displacement) in `game/assets/tex/`, mapped with triplanar projection.
  - Clearcoat flake shader: `vehicle/finish.gdshader` — procedural metallic flakes in the normal, Fresnel clearcoat reflection, sky radiance, dirt and rain gloss.
  - Dynamic reflections: low-resolution planar reflection camera (`SubViewport`) mirrored across the ground, sampled by the car paint; sky panorama fallback on Low.
  - Parallax occlusion mapping: steep parallax in `world/pbr.gdshader` using the displacement maps (asphalt, cobbles, brick, plaster, roof tiles).
  - Leaf translucency: `world/foliage.gdshader` uses BACKLIGHT, vertex-colour grading and procedural leaf/frond/blade masks.
  - Cascaded shadow maps: one DirectionalLight3D with 4-split PSSM on High, 2 splits on Medium, blob shadows on Low.
  - Ripple simulation: analytic expanding ring pulses pushed to the water shader (`ripples[8]`, `clock`) plus procedural rain rings.
  - Volumetric smoke: soft depth-faded billboard smoke (`world/smoke.gdshader`) on pooled CPU particles for tyre smoke, sand dust and wet spray.
  - Heat haze distortion: screen-space UV distortion band in the full-screen post shader (`world/rays.gdshader`).
  - God rays: radial bright-pass smear toward the projected sun position in `world/rays.gdshader` (Compatibility has no volumetric fog).
  - Per-object motion blur: radial speed blur in the post shader, wheel-spoke blur discs (`vehicle/wheel_blur.gdshader`) and spin-blurred wheels. Full per-object velocity blur needs Forward+.
  - Extra keywords: noise displacement (rock and ridge relief), procedural modelling (city, palm, broadleaf, stalls, Ferris wheel, clock tower), fractal branching (broadleaf trees), instancing (MultiMesh vegetation), PBR materials, weathering (grime, dirt base, streaks), ambient occlusion (texture AO + SSAO on High + vertex/root AO), water refraction (screen-texture distortion), caustics (shallow-water shimmer), subsurface scattering (foliage translucency and cloth BACKLIGHT), wind simulation (foliage/cloth sway and flutter), volumetric light (god rays), global illumination approximation (sky ambient + realtime probe-like reflection + glow; SDFGI/VoxelGI are Forward+ only), depth of field (radial crop blur in post for menus/photo, not depth-accurate), colour grading (teal-orange split tone, contrast, saturation, ACES tonemap).
- Water uses manual screen-refraction blending in the transparent pass. The near sea mesh (64×64 subdivisions) follows the camera; a flat far plane closes the horizon.
- Audio: voice lines are offline TTS files generated with Windows SAPI on the owner's PC and must be replaced with recorded or licensed voices before release; SFX and ambience loops are synthesized originals.
- Physics: tyre forces use a Pacejka-like slip curve per axle inside a friction circle, load transfer, downforce, torque curve with a six-speed auto gearbox and surface grip by material. Handling constants stay in `game/data/<car>.json`.
- CI preview publishes screenshots and logs to the moving `preview-latest` release so they can be reviewed without a local Godot install.
