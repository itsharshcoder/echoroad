# Echo Roads · Android preview

First Shift now offers Race your Echo. Beat the recorded drive through alternating lanes while a storm rolls in. The rematch leaves the dry personal best intact.

Android targets 60–120 FPS depending on the active display mode. Use Auto for adaptive rendering. Android 8.0 compatibility, frame pacing and sustained performance require device testing. Check both ARM ABIs and confirm the package minimum SDK in the approved Android workflow.

The main branch runs `bash ci/preview.sh` on GitHub Actions. It imports Godot, renders gameplay with software graphics and runs the headless driving checks. Screenshots and logs are attached to the `preview-latest` release and the Gameplay artifact. Android exports stay manual until the owner approves the visuals.

## How to drive

Hold the tall pedal and steer with the arrows. The short pedal brakes, then reverses. Enter a corner, press Drift and steer, then straighten the car as you release Drift. Use N₂O on a straight. The map opens free drive, four jobs and the offline daily drive. Pause to switch cars, adjust settings or rewind once. Switching cars during a mission restarts it.

On desktop, use WASD or the arrow keys, Space for drift, Shift for boost, C for camera, R for reset, M for map, H for horn and P for pause.

## Graphics pass (27 December 2026)

- 12 photoscanned CC0 PBR sets (Poly Haven) with triplanar mapping, steep parallax occlusion, weathering and rain wetness on road, cobbles, plaster, brick, roofs, wood, iron, sand, rock, grass and bark.
- New hero sports car (smooth Catmull-Rom body, clearcoat flake paint, planar dynamic reflections, detailed wheels with rim, spokes, disc, caliper and spoke blur, lights, interior, aero parts) and matching hatchback and rally silhouettes.
- Rebuilt bazaar: plaster and brick buildings with tiled roofs, balconies, shutters, shop fronts, lit windows, striped wind-swaying awnings, sign boards, market stalls, bunting, benches, lamps, Ferris wheel, clock tower, lighthouse, pier, wind turbines, sailboats, beach umbrellas, rocks.
- New vegetation: curved palms with translucent fronds, fractal-branching broadleaf trees, bushes, flowers and grass, all instanced with wind sway and backlight translucency.
- Water: vertex swell, animated ripples, rain rings, interactive ripple pulses, screen refraction, depth colour, caustics, shore foam, sky reflection and sun glint.
- Post-process: god rays, radial speed blur, heat-haze band, soft depth-of-field approximation, teal-orange grading, vignette, grain and crash flash. Glow, ACES tonemap and SSAO on High.
- Physics: Pacejka-style slip curves per axle with a friction circle, weight transfer, downforce, torque curve, six-speed automatic gearbox with shift cut, surface grip per material and wetness, softer drift and countersteer assist.
- Audio: 24 offline radio/dispatch voice lines with subtitles, synthesized horn, crash, splash, chime, nitro, screech, wave, rain, wind and bird sounds, RPM-layered engine with exhaust pops.
- HUD: arc speedometer with needle/gear/NOS arc, radio subtitle box, drift popup, off-screen objective arrow, weather chip, restyled menus and garage stats.

## Realism pass and countryside valley (27 December 2026)

- 13 Poly Haven CC0 scanned models: real lamp posts on the start promenade and pier, painted benches, brass diya lanterns, brass and earthen pots, planters, crates, baskets, buckets, potted plants, picnic tables, river boulders and sea buoys. Instanced with MultiMesh; small props hide on Low.
- Sky changes with the clock: blue day sky, Belfast sunset for golden hour, Qwantani night sky. Birds fly in flocks over the valley and coast.
- Radio host and dispatcher voices are new neural TTS lines (Piper) with subtitles.
- New countryside valley on the northbound coast leg (about 600 m, blending into the coast at both ends): weathered cracked asphalt with gravel shoulders, fallen stones and faded paint; a turquoise flowing river with boulders and foam on the left beside towering cliffs; a grassy slope with collision that the car can drive down on the right, opening onto a wide basin, the distant town and three layers of far mountains.
- River sound grows as the car nears the water.

## Store listing draft

**Echo Roads**

Drive the coast, dodge the tide and team up with your own replay.

Race through the old bazaar with a tray of chai, guide a van past a flooded road and turn your last drive into a getaway plan. On the first pass, lead the patrol away. On the second, stay close to your blue Echo while you make the delivery.

Choose a hatchback, rally car or sports car. Find shortcuts, chase your best time and try a different route each day. Play offline.

## Privacy notice draft

Echo Roads stores your cars, settings, game progress, best times and driving replays on the device. Replays contain virtual vehicle movement. Tilt steering reads the phone’s gravity sensor while you drive. The offline daily route uses the device date. The game has no account, ads or analytics. The benchmark displays the device model and performance locally. The Copy button puts that report on your clipboard. Clearing app data removes your local progress.

Before publication add the publisher’s name, contact details and effective date. Confirm backup and permission behaviour against the signed package.

## Phone acceptance after approval

1. Check installation, cold start and how the controls fit around cutouts.
2. Try each car, camera, brakes, drift, jump, boost and tilt; listen to engine, tyres and horn.
3. Finish all four missions and listen for voice lines and subtitles; look for skipped gates, stuck traffic or impossible turns.
4. Try a replay, reset and rewind. Check that your Echo follows its recorded path.
5. Verify a saved result and settings after backgrounding, restarting and updating with the same signing identity.
6. Drive a complete weather cycle, watch the tide cover the beach road and check water, rain and night lighting.
7. Run the 60-second benchmark on Low, then repeat after 15 minutes. Check device memory, heat, frame times and draw calls separately.
8. Review final permissions, notices, signing, build sizes, native library alignment and platform requirements before publishing.

## Remaining work

Visuals and audio are previews rendered with software graphics; phone performance, audio balance, native controls, release signing and store acceptance are unverified. Voice lines are offline TTS and need recorded or licensed actors before release. The playable road is a 3.04 km loop with a river pass and four branches. Geometry is built at startup. The sports car uses a licensed body with a separate lower-detail mesh. Police and rivals use simple rubber-banding. Depth of field, motion blur, reflections, god rays and volumetric smoke are Compatibility-compatible approximations (see DECISIONS.md).
