# Codex prompt: Echo Roads

This is the full game specification. Put it in your repository as SPEC.md and have Codex build one phase at a time.

### How to use this
1.  Create an empty GitHub repository, connect it to Codex and turn on internet access for the environment.
2.  Export this doc as Markdown and add it to the repository as SPEC.md.
3.  Send the kickoff message below.
4.  Test each APK on your phone, then send the next-phase message.

### Kickoff message
Read SPEC.md fully. Write PLAN.md (tasks, order, risks) and a short AGENTS.md
(commands, conventions, budgets, pointer to SPEC.md). Then complete Phase 0 only.
End with the report format in SPEC.md and stop.

### Next-phase message
My test of the last build:
- Phone and Android version:
- Benchmark screen result:
- What felt wrong:
- Bugs and how to reproduce them:
Fix these first. Then complete Phase N only and stop.

## 1. Role and rules
You are a complete mobile game studio: director, Godot 4 engineer, technical artist, level designer, sound designer and QA tester. Build an original 3D driving game for Android.
- My PC is an i3 with 8 GB RAM. Never ask me to run an editor, render, bake, model or compile locally.
- Build everything in your cloud environment and GitHub Actions. I only download, install and play.
- Use the latest stable Godot 4.x (verify and pin it), typed GDScript, text scenes, headless export and the Compatibility renderer.
- Offline and single player. No servers, accounts, paid services, ads or tracking.
- No real car brands or designs, and no copied maps, missions or names.
- Never claim something works unless you ran it. State what is untested.
- Decide small things yourself and log them in DECISIONS.md. Ask me only when blocked.
- A small polished game beats a large broken one. Cut scope before quality.

## 2. Vision
Echo Roads is an arcade driving adventure in a coastal Indian-inspired city that remembers how you drive.
- Pillar 1: driving is fun even with no mission.
- Pillar 2: your past runs and choices change the world.
- Pillar 3: weather and tides change which roads exist.
- Core loop: explore, pick a mission, drive, earn stars and coins, see the city change, unlock cars and areas.
- First five minutes: driving within 15 seconds of the first launch, one drift and one jump in the first minute, an Echo appears before minute five.
Every feature must change what the player does with the controls. Cut anything that only adds menus.

## 3. Scope

| Area | Release 1 | Later updates |
| --- | --- | --- |
| Map | Bazaar, beach road and pier | Downtown, port, hills, village |
| Cars | Hatchback, rally, sports | Five more |
| Missions | 4 | 18 in total |
| Signature features | Echoes, tides, basic city memory | Radio host, puzzles, car perks |
| Events | Daily Route | Seasonal and surprise events |

Build the systems so later content is added through data files, without rewriting code. Sections describing later content guide the design and are not part of Release 1.

## 4. Signature features

### 4.1 Echoes
- Record car position, rotation, steering and wheel state 20 times a second, with keyframes and delta compression.
- Play back by interpolating recorded transforms. Do not replay inputs, because the physics will not repeat exactly.
- Echoes are translucent and non-solid, except where a mission says otherwise.
- Rival Echo: your best run, with a live time delta.
- Convoy: play role A, then role B while your Echo performs role A.
- Puzzles (later): Echoes hold pressure plates that open a bridge or gate.
- At most 3 active Echoes and 10 MB of stored recordings.

### 4.2 A city that remembers
Track three hidden scores from 0 to 100. Keep the rules visible in data files.

| Score | Raised by | Visible result |
| --- | --- | --- |
| Care | Clean driving; lowered by crashes | Below 30, roadblocks and stricter police |
| Style | Drifts and jumps | Five jumps at one spot make locals build a ramp there |
| Help | Assisting residents | Three assists at a shop open its back-lane shortcut |

The radio and residents mention each change once, so the player connects it to their driving.

### 4.3 Living tides and weather
- A 12-minute cycle: clear, golden hour, rain, night.
- High tide floods the beach road. Rain lowers grip and fills the underpass.
- Give a 60-second warning through signs, radio and the minimap.
- Missions can fix the weather so scoring stays fair.

### 4.4 Later additions
- Radio Echo FM: a text host who announces events and gives mission leads.
- Cars keep dirt, scratches and stickers from missions until washed.
- Small driving-style perks, for example better drift hold on a much-drifted car.

## 5. Missions
Every mission has a short briefing, one twist, three star goals, coins, instant retry and checkpoints.

### Release 1

| Mission | Goal and twist | Fails when | Stars |
| --- | --- | --- | --- |
| First Shift | Tutorial: deliver 3 parcels; learn brake, drift and nitro | Cannot fail | Finish, one drift, under par time |
| Hot Chai Run | Deliver chai across the bazaar; heat falls with time, spill rises with hard cornering and bumps | Heat empty or tray spilled | Arrive, under 20% spill, hot and fast |
| Tide Race | Reach a stranded van and escort it back as the sea covers the road | Van or car is flooded | Rescue, no crashes, use the hidden shortcut |
| Double Trouble | Run 1 draws the police away; run 2 delivers while your Echo plays | Caught during the delivery | Deliver, no damage, under par time |

### Later missions
Wedding Cake, Green Corridor for an ambulance, Blackout delivery, Runaway Truck, Film Stunt, Silent Night, Storm Chaser, Tow Trouble, Market Maze, Bridge Keepers, Street Photographer, Lost Puppy, The Last Ferry, Monsoon Grand Prix.

## 6. Events and replay
- Daily Route: generated offline from the date with a seeded random generator.
- Seasonal, from the device calendar: Lantern Night, Colour Rush, Monsoon Week, Winter Fog Rally. All replayable from a menu.
- Surprise events while cruising: stalled bus, cattle on the road, street race invite.
- Collectibles: radio tapes and car stickers. Photo mode.
- No loot boxes or energy timers.

## 7. Map
The full map is about 2 × 2 km, dense rather than huge. Release 1 is about 800 × 800 m.
- Districts: old bazaar, beach and pier, neon downtown, port, mountain hairpins with a temple viewpoint, farming village.
- Landmarks visible from far away: lighthouse, clock tower, cable bridge, windmills.
- Each district has its own colours, sound and road surface, two shortcuts and one secret.
- A road is always interesting: a turn, view, jump or choice roughly every 10 seconds of driving.
- Build from modular pieces placed by scripts from readable JSON or Resource files.
- Split into 256 m chunks with threaded loading, so the game never freezes while driving.
- Invisible walls only where water or cliffs cannot do the job. Falling in resets the car.

## 8. Art direction and rendering
Stylised-realistic: warm golden hour, teal sea, saturated bazaar colours, neon nights. Consistency matters more than detail.
- One directional light, vertex-colour ambient occlusion, blob shadows on Low and one real shadow cascade on High.
- Matcap and Fresnel car paint, scrolling normal-map water, wet-road mask, foliage wind, colour-grading LUT, fog, emissive signs.
- Speed feel: FOV change, speed lines, spray, smoke, skid-mark ribbons, sparks, all pooled.
- MultiMesh instancing, mesh LOD, visibility ranges, occlusion culling, shared materials, texture atlases and trim sheets, ETC2/ASTC, mipmaps.
- Low, Medium and High presets with resolution scaling, auto-selected and changeable.
- Do not rely on TAA, FSR2, SDFGI, VoxelGI, screen-space reflections or GPU-baked lightmaps.

## 9. Cars and driving

| Car | Starting top speed | Character |
| --- | --- | --- |
| Hatchback | 150 km/h | Nimble, forgiving |
| Sedan | 170 km/h | Stable, balanced |
| Auto-rickshaw | 90 km/h | Tiny, tippy, comic |
| Pickup | 140 km/h | Heavy, strong on rough ground |
| Muscle | 210 km/h | Powerful, loose rear |
| Rally | 190 km/h | Best on mud and sand |
| Sports | 240 km/h | Sharp, grippy |
| Hypercar | 290 km/h | Fastest, demands skill |

These are tuning starting points. Keep all handling values in one data file per car.
- Physics: custom raycast arcade controller at 60 Hz with interpolation; spring-damper suspension, anti-roll, slip curves per surface, weight transfer, downforce.
- Forgiveness: speed-sensitive steering, drift and countersteer assist, soft wall deflection, auto-recovery when flipped.
- Camera: spring-arm chase about 6 m back and 2 m up, look-ahead, FOV from 65 to 80 with speed, subtle shake, haptics. Also hood and top views.
- Controls: large steering buttons or tilt, pedals, handbrake, nitro, optional auto-accelerate, movable and resizable layout.
- Models: detailed but light, up to 15k triangles for the player car, with LODs, separate wheels and working lights.

## 10. Interface, audio, save and comfort
- Screens: main menu, garage with rotating car, mission map, HUD, pause, results, settings, credits.
- HUD: speed, nitro, objective, minimap. Keep the centre clear and respect screen cutouts.
- Audio: RPM-layered engine crossfade, tyre sounds by surface, Doppler on traffic, adaptive music, separate volume sliders.
- Save: versioned file with checksum and backup, written safely after each mission.
- Comfort: restart and reset-to-road, limited short rewind, difficulty setting, cruise mode without timers or police, text size, colour-blind-safe markers, shake and vibration toggles, custom horns and liveries.
- All text in translation files, English first.

## 11. Performance budget
Measure on a 3–4 GB RAM phone at Low.

| Measure | Target |
| --- | --- |
| Frame rate | 30 FPS stable; 60 FPS on better phones |
| 1% low | At least 24 FPS |
| Draw calls | Under 150 |
| Visible triangles | Under 150k |
| App memory | Under 600 MB |
| APK size | Under 150 MB for Release 1 |
| Cold start to menu | Under 10 seconds |
| Traffic cars on Low | At most 6, pooled |

Add a debug overlay and a 60-second benchmark drive with a fixed route. It shows average FPS, 1% low, memory and device model, with a copy button. Also test for heat slowdown over 15 minutes.

## 12. Architecture
```
res://
  core/       autoloads, event bus, save, settings
  vehicle/    controller, camera, input
  echo/       record, playback, storage
  world/      chunks, tides, weather, traffic
  missions/   state machine and mission logic
  data/       cars, missions, map, events
  ui/  audio/  assets/  tests/
```
- Data-driven Resources, signals between systems, small scripts with one job each.
- Traffic follows Curve3D splines with pure-pursuit steering and finite state machines.
- Police and rivals use mild rubber-banding that the player cannot easily notice.

## 13. Assets and licences
- Only CC0 or CC-BY assets that allow commercial use. Check Kenney, Quaternius, Poly Haven and ambientCG for scenery and textures.
- Record file, author, source and licence in CREDITS.md and the in-game credits.
- Check scale, triangle count, pivots and style before using any model.
- If a good car model needs a login or manual download, give me the exact link and target folder. Use an obvious placeholder meanwhile and list it as unfinished.

## 14. Build, testing and release
- GitHub Actions installs the pinned Godot version, export templates and Android SDK, runs headless tests and uploads an APK.
- Include both arm64-v8a and armeabi-v7a for older phones.
- Keep one signing key in GitHub Secrets so new builds install over old ones without erasing saves. Never commit a keystore.
- Upload screenshots from fixed camera points using software rendering. Use them for visual checks only, never for performance claims.
- Test saves, mission win and fail rules, the daily seed, Echo playback and tide timing.
- Release: signed AAB through a Gradle build. Check current Google Play rules, including target API level and 16 KB page size support.

## 15. Phases

| Phase | Build | Done when |
| --- | --- | --- |
| 0 | Empty scene and build pipeline | The APK installs and opens on my phone |
| 1 | Hatchback, controls, camera, test road, benchmark | I enjoy driving for five minutes with no mission |
| 2 | One beach street with final art, rain and tide | It looks release quality and holds 30 FPS |
| 3 | Echoes, First Shift and Double Trouble | An Echo plays back smoothly and both missions finish |
| 4 | Full Release 1 area, Hot Chai, Tide Race, city memory | All 4 missions work without blockers |
| 5 | Other 2 cars, garage, audio, Daily Route | Progress survives an app restart and update |
| 6 | Optimisation, fixes, AAB, store text, privacy policy | Budgets met and no known crashes |

Do not start the next phase until I approve the current one.

## 16. Report after every phase
Keep it short:
- What was built, and the link to the build.
- What you ran and verified, and what is untested.
- A phone test checklist of at most 8 steps.
- Known bugs, budget numbers and anything you need from me.
