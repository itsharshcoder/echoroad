# Engineering decisions

## Promenade at daybreak

- Use the supplied drive as a reference for camera distance, layered streets and the relationship of dawn light to shade. Build the hotel massing, planting and aerofoil with original geometry and existing licensed materials.
- First Shift begins with pools left by an earlier shower. Keep these cosmetic and use the local road mirror. Active storms retain their own grip and standing-water rules.
- Keep the hillside and planted beds on Medium and High. Check the normal driving camera alongside the daybreak detail shot. Retain Low budgets including the separated Echo.

## First Shift and Android frame pacing

- On a fresh profile start on the road in First Shift. Offer a storm race against that exact drive. Keep its replay and checkpoint times separate from the saved best. The rematch changes the open lane at each gate and water reduces momentum.
- Merge each translucent replay silhouette into one surface. Leave out the shadow plane and hide the Echo within 3.35 m of the player. Verify a separated replay as another Low scenario.
- Aim for Android 8.0 and later on supported ARM hardware. The standard export template controls minimum SDK, so verify the packaged manifest in the manual workflow. No export until approval.
- Match the active refresh rate up to 120 FPS, with a 60 FPS default. Keep physics at 60 Hz with interpolation. Auto reduces detail after two slow three-second windows and recovers resolution gradually. Confirm frame times and thermal limits on phones.

## Android weather and exposure

- Share the reflection viewport. Mirror the local road plane in wet conditions and use the rear-facing paint capture when dry. Include elevated scenery and traffic in layer 4. Keep the receiving asphalt out of the mirror.
- Reuse normal, AO, height and roughness maps. Break up wetness with world-space noise. Use bounded, depth-clipped light volumes and GPU-instanced rain on Medium and High. Low retains the existing rain overlay.
- Ease edge blur, wheel streaks and traffic exposure from 60 to 165 km/h. Exclude menus and the overhead camera from camera blur. Verify thresholds in smoke tests and add speed and monsoon captures to preview.

## Market architecture

- Keep the original seeded layout and shop identities. Generate arches, oriels, tiled hoods, turned posts, counter trim and steps in separate 84 m detail batches. Low skips these batches and the room intersection shader. All tiers retain the primary silhouettes, curved awnings and sign lettering.
- Model room depth in the pane UV frame to work on both sides of the street and angled bay windows. Tint sign emission from painted finishes at dusk. Reuse the licensed road materials. Compare shops, arcade, night and Low captures to f928b2e.
- Subdivide detail independently of the main block so fewer hidden facades draw at intersections. Add separate ribbed barrel roofs and hipped lantern roofs on the waterfront, with lit pendants, timber slats and curved canvas on both types. Keep the promenade on Medium and High.

- The second brief defines Release 1. The owner requested a single development pass with a screenshot review before Android builds. The preview workflow runs on main. Android requires a manual dispatch after approval.
- The playable world uses a closed road with four bypasses. Godot renders the generated meshes, streams engine audio and runs the vehicle simulation at 60 Hz. Test drives use scripted pedal and steering input and the same simulation as the player.
- See [RELEASE.md](RELEASE.md) for review scope, known gaps and phone checks.
- Godot 4.8 stable from [Godot releases](https://godotengine.org/download/archive/4.8-stable/), pinned Linux editor and official templates with SHA-256 digests. Compatibility renderer. [Godot Android setup](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html) recommends JDK 17. The prebuilt template requires no native compilation.
- Target API 36. Before Phase 6 recheck [target SDK](https://developer.android.com/google/play/requirements/target-sdk) and [16 KB pages](https://developer.android.com/guide/practices/page-sizes). APK zip alignment is one check. Verify native libraries, the actual AAB and a 16 KB device separately before release.
- The cloud job reads ECHO_KEYSTORE_B64, ECHO_KEY_ALIAS and ECHO_KEY_PASSWORD from repository secrets. Use a dedicated development key with matching store and key passwords. Keep release signing separate. Without these secrets a disposable test identity permits a fresh install only. Remove the old check before retesting. No signing file is included in repository or artifacts.
- Automated scene tests and screenshots cannot certify phone installation, frame rate, battery use or thermal performance.

## Realism pass and countryside valley (27 December 2026)

- Ready-made assets come from Poly Haven (CC0, no login, direct glTF/HDR download): 13 scanned models (lamps, bench, diya lantern, brass and clay pots, crate, bucket, basket, picnic table, rock, buoy, potted plant) and two extra 2k sky panoramas (sunset, night). Each model is normalised to a unit-height box, ground-centred and instanced as one MultiMesh per mesh part; Heavy assets are limited to a few instances and small props (basket, planter, potted, bucket, buoy) are hidden on Low.
- Sky follows the clock: day `kloofendal`, golden hour `belfast_sunset`, night `qwantani_night`.
- Voices are now Piper neural TTS (MIT engine, `en_US-lessac-high` radio host, `en_US-ryan-high` dispatcher) generated locally and normalised to -16 LUFS. River ambience loop is synthesized (bubbling band noise, original).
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
- Physics: tyre forces use a Pacejka-like slip curve per axle inside a friction circle, load transfer, downforce, torque curve with a six-speed auto gearbox and surface grip by material. Handling constants stay in `game/data/<car>.json`.
- Preview screenshots and logs stay in the Gameplay workflow artifact. The older preview-latest prerelease is historical. Pushes do not create releases or Android binaries.
- The revised pass is about 1.1 km of the 3.04 km circuit. Ghost times use separate keys for this route, preserving existing progression. The slope height is shared by rendering and vehicle contact.
- The new sports body uses licensed geometry. Low loads a clustered version for the player. Scenery is grouped into local batches so that distant streets and scans can be culled. High adds tyre smoke integrated through small volumes and a separate motion pass on nearby traffic panels. Wheel blur uses rotating disc shaders.
- The reflection camera looks back from above the roof. Its projection blends into the active sky away from its field of view. The technique does not trace rays or cover all angles.


## Valley and bazaar lighting pass

- Match the sky disc to shadow and water direction, compress HDR hotspots and preserve asphalt material tuning. Use material occlusion and vertex shading in Compatibility.
- Cedar and sprig silhouettes are original vector assets. Crossed planes use mipmaps and seeded clusters. Slope noise, height and grade separate scree, grass and rock.
- Market displays follow the shop name. Per-room tint controls light and blinds. Use up to five nearby lights on High, three on Medium and emissive windows only on Low.
- Compare the same market camera in shops and night. The preview checks shader interfaces, the two Low geometry budgets and the light pool. Hosted rendering cannot measure phone frame rate or thermals.

## Marina and vehicle pass

- Concentrate the new architecture, planted verges and beach concessions in the opening 132 m. The wheel uses instanced cabins that move around a common pivot. Low uses a lighter rim and omits the close scenery batch.
- The Suri uses the licensed concept exterior with new running gear and trim. The Mira and Kite use original wheelbase-driven body profiles and wraparound fascias. Traffic uses the same paint and glazing shader, with cheaper geometry.
- Generate texture mipmaps on import to reduce distant aliasing. Remove artificial grain and reduce radial blur. Include close car shots, the promenade and the Low coast budget in the preview.

## Vehicle and waterfront review

- Used the game-visuals, godot-3d-essentials and godot-shaders guides plus the Glitch visual quality, asset pipeline, mobile and final optimization prompts. The comparison set starts at 0357646. Review window reflections, rim highlights and silhouette at the same camera positions, and inspect road readability in motion.
- Reused the licensed CarConcept source for the cabin and wheels. High adds the forged rims with isolated motion blur geometry. Medium retains the cabin and uses procedural rims. Low uses opaque glazing, simpler wheels and the reduced exterior. The paint and glazing share one shader include.
- Keep the detailed kiosk batch and five instanced cutters on Medium and High. Existing Low draw call and primitive limits remain unchanged. Run the scene and shader checks and compare the waterfront shot after changing bay lighting.


## Mustang and waterfront planting

Use the supplied OBJ exterior with separate movable wheels and the shared cockpit. Keep the studio rig, modelling cutters and oversized fastener mesh out of the game. Low detail and echoes use the lighter body. Suspension follows each car’s wheel radius. The Mustang appears as an additional garage choice so saved vehicles remain unchanged. Clear the source rights before release.

Keep the planting pass within the starting promenade. Group short fan palms beneath feather palms, with bins by kiosks and leaves moving along the gutters. Garden batches remain on Medium and High. Six terrace silhouettes use different pitches, parapets and roof structures.

## Mustang surface and kerb fit

Smooth shared normals within crease limits on both body meshes. Keep hard panel edges. Resize and recenter the wheels, limit upward travel and use projected body width for rail contact when sliding. The existing paint camera favours the visible flank in three-quarter views. The six Poly Haven assets use the same local model loader as the other harbour props. Keep independent hydrants and shrub specimens separate on Medium and High.

## Bay Fuel and coastal light

The two pumps are scenery only, using the existing PBR material library and a single culled batch on Medium and High. Keep the existing four-ray suspension, route and storm logic. Preserve the night cycle while warming dry daytime. Use one live HDR panorama for car paint and both sets of apartment windows. Surround the animated sea with a non-overlapping distant ring. No new third-party assets.

## Open world

Keep the coastal missions on their spline. Open World reuses the tyre model and integrates directly in XZ over flat streets with three body collision discs. Stream 120 m tiles around the player. Nine city centres are spaced 2.4 km apart across a 7.2 km square. All districts use shared game materials and existing fuel, plant and facade geometry. The world map provides manual navigation, optional travel and local jobs. No new external assets.

### Northern extension and garage
The atlas now spans 7.2 × 9.6 km with 12 fictional towns. Northern markets, the river and the uphill approach stream with the same 25-cell window. Coast mode remains separate for its existing races. The drag and circuit use a non-contact pace rival. Reverse ramp resets the current leg on contact and awards up to 90 extra coins. No entry costs. The first 90 coins buys one permanent car-specific performance level. Existing saves start with stock parts.

### Timed reserves and shop illumination
Cloud Pass and Raven Field arm optional standing-start runs on fast travel. The first line starts the clock. Missed lanes and impacts invalidate the attempt, with per-car records and one payout on completion. Reset inside the reserve for another attempt. A drive through the reserve in free roam remains untimed. Store glazing uses the existing window shader and an alpha tag for display bays. The reflection viewport uses the existing building and traffic layer for urban paint, with a shorter range than the coastal camera. Check the same twelve street poses in four lighting conditions and compare rendered primitive counts with 095395f. No added asset dependencies.

### Regional terrain and QA
Cloud Pass has a 6 m mesh sampled by both suspension and the road solver. The bend and road width equations in trips.gdshader share the dimensions from trips.gd. Raven Field has a 1 km marked runway. Both reserves connect to the through roads and have travel buttons on the map. The regional checks sample 301 positions along the pass and 141 on the runway. A separate drive starts at the car speed limit. A bounded hidden row prepares tiles as the player approaches a streaming seam. Generation still runs on the main thread.

The new garden arbour and screened bay use offline authored GLBs with shared surfaces. The shoreline uses a formed beach and normal-driven foam. Atmosphere and light shafts are mobile approximations. To compare the 12 market roads, use street_00_0 through street_11_3 in the review output. The four columns cover day, evening, night and rain at the same driver-height location. The 480 by 270 inspection images use reduced 3D scale.

### World edge and rendering budgets
Visible from the perimeter, one opaque 3,200-triangle grid represents the sea on every side. Grid spacing increases toward the horizon. The surface uses sky lookup, normal ripples and foam without another viewport, copied depth or per-wave physics. The inland grid is hidden and beyond-shore terrain chunks have no geometry. A failed crossing drops the car under gravity, cancels the active job, then recovers inland. The preview checks the edges, corner and inland culling. Android Auto starts Mali-G68 devices on Low with a 60 Hz cap. Manual overrides remain available. Frame rate and temperature need hardware testing.

### Store update preparation
Hosted previews validate the Android package ID, arm64, offline permissions and increasing version code. They never export Android builds. In a disposable release checkout only, run `python3 ci/play_preset.py --prepare --previous-code 2 --code 3 --version 1.0.1` with the actual published and next version numbers. Install the matching Android Gradle template, supply upload signing credentials through secure environment variables and use Godot's release export for the Play Bundle preset only after approval. Keep the application ID and Play signing identity stable. Verify current target SDK, asset delivery size, 16 KB page support, save migration, device performance and Play review requirements before publishing. A development APK signed with a temporary key is unsuitable for store updates.

### Expanded garage and proving ground
The new vehicles use original bodywork and separate mobile meshes. The supplied Mustang remains in the garage. The additional user-supplied Driftline stunt archive contains six modular structures plus the assembled park. Only the assembled geometry is drawn in the park to avoid duplicating the structures. Collision samples drive the local surface solver in world/stunts.gd. The two render tiers contain 69,164 and 27,340 triangles. Hosted desktop counters measure scene complexity. Sustained frame pace and heat require an Android device test.

### Driftline assets
From the supplied Driftline Neighborhood & Stunt Asset Pack 1.0. Its README grants unrestricted use of the generated assets. Geometry is transformed to Y up and combined per model. Embedded textures are capped at 256 or 512 pixels. The new house, shop and furniture meshes are loaded on demand for higher detail tiers. Eighty-metre coastal tree batches use mixed species. Low skips close-range asphalt normals and the extra street furniture. Vehicle navigation remains on the native road network. Stunt structures without driving physics were excluded.

### Market road network

Each town has a 240 m curved approach, a central junction, two T streets and two narrow parallel lanes. Doonpur keeps its historical diagonal and places the new market 600 m east. Road geometry, race path, traffic and minimap use metres from the same entrance. The drag race starts beyond the bends. Low skips the expanded vehicle pool, pedestrians and detailed street furniture.

### District architecture and street life

All twelve towns share a facade shader with city-specific window spacing, finishes and roof geometry. High and Medium reuse the baked house library on level residential sites, with graded pavements and a mobile pool of walkers. Low retains simplified city silhouettes and skips extra props. Poly Haven metal_trash_can from the supplied archive (CC0, https://polyhaven.com/a/metal_trash_can) uses the clean variant, merged and simplified with 512 px albedo and packed material maps. The archive did not include the referenced JPEG normal map. Preview includes city cameras using the gameplay renderer.

### Solana garden street
One 120 m residential segment centred at (-2400, 300) on Medium and High. German Shepherd by vinish.dev, https://vinish.dev/free-3d-models/dogs (CC BY 4.0, https://creativecommons.org/licenses/by/4.0/), simplified, rotated and animated in game. Man in Hoodie, Woman in Denim Jacket and Older Man in Cardigan from https://vinish.dev/free-3d-models/casual-people by vinish.dev, CC BY 4.0, simplified for mobile. Brown Mud Leaves 01 and Dry River Pebbles from the supplied Poly Haven collection use 1K color and packed occlusion, roughness and metalness maps. After checking silhouettes, the garden trees use the trunk scan with 242 wind-driven cards per tree instead of sparse decimated leaf and twig meshes. The hydrant, river rock, second shrub, lamp and wicker basket retain their original materials with reduced mesh density. Two or four pooled unshadowed lights cover nearby street fixtures. Auto and 30, 60 or 120 FPS limits retain 60 Hz physics. Auto quality adjusts render scale after sustained missed frames. Houses use 48-direction offline vertex occlusion, a shared plaster finish and supplied Japanese cedar trim. The simplified dog retains the original rig and eight main coat components, with disconnected tufts omitted and a revised coat shader. Houses from https://mint.gg/free-3d-models/ under CC0 using the slugs in game/assets/lane. Greenery from https://polyhaven.com/a/island_tree_02 and https://polyhaven.com/a/shrub_04 under CC0, simplified with meshoptimizer. Low uses original district fallback.

### Street interactions
Generated original door and wooden impact foley with Sound. Use impulse response for small scanned props on Medium and High and fixed collisions for buildings. Cat and dog crossings have a warning and a non-graphic consequence. No points for impacts. VIP fare is 600 clean, 400 after one incident, cancelled at two. Added shuttle and speed gate jobs across all cities. Low retains simplified lots and omits decorative prop physics.

### Environmental detail pass
Reuse the existing Poly Haven CC0 glTF sources and imported LODs in streamed cells. Low skips additional props, falling leaves and planar captures. The reflected bank pass shares a viewport with wet asphalt and paint. Only above-surface geometry belongs on layer 4. No external showcase or map assets included.

### Doonpur visual study
Expanded the atlas bounds to 8.4 × 10.8 km and the built area of Doonpur to 1.92 × 1.92 km. The inner 960 m square uses original procedural architecture, diagonal market road and clock junction. Reference only: Dehradun Clock Tower and Rajpur Road on Google Maps and MDDA master plan. No map imagery, geodata or third-party models imported. Reuses existing CC0 brick and clay plaster textures. Street detail fades by distance. Low batches the simpler building kit. Keep the rectangular race routes and their original driving lanes clear.

## Regional streets and HM
- Supplied Driftline Bharat pack. Selected nine house and seven shop GLBs, normalized materials and derived ground profiles from collision GLBs. Neighborhood pack adds fire_hydrant only. User must confirm redistribution rights before store publication. Hero archive uses the existing CarConcept source and was skipped.
- CC0 per https://polyhaven.com/license • https://polyhaven.com/a/modular_urban_apartments_facade and https://polyhaven.com/a/modular_factory_facade supply instanced architectural details. https://polyhaven.com/a/shrub_03 supplies planted borders. https://polyhaven.com/a/island_tree_01 and https://polyhaven.com/a/tree_small_02 have foliage baked into layered cards and simplified trunks. Keep expensive props off the Low path.
- Retain coins on disk for v1 compatibility. HM is the display unit. Preserve the current and previously tuned cars. A drowning costs up to 500 HM, never creates debt. Repairs are optional. Marks expire with their block, car condition persists.

## Driving and tree detail
- Four alpha-tested crossed cards (eight triangles) baked from our oak, pine and two reduced CC0 tree models. The high mesh returns within 53 m and swaps out beyond 62 m in mixed batches. Fixed tree colliders stay active. Isolated trees use renderer visibility ranges. Low retains simple forest geometry.
- Removed eight baked vehicles from seven regional assets. Adjusted ground proxies. Crash scars layer chipped aggregate over a branching fracture.
- Independent render camera samples the interpolated car. Keep 60 Hz physics and selectable display caps. 120 Hz requires 8.33 ms per frame, sustained device profiling is still needed.

## Street lighting, foliage and instruments
- Barlow Medium, Bold and Barlow Condensed Bold Italic from https://github.com/google/fonts/tree/main/ofl/barlow and https://github.com/google/fonts/tree/main/ofl/barlowcondensed. SIL Open Font License 1.1 copies are in game/ui/fonts.
- Baked single-channel ground masks per 120 m block. Shared streamed texture on main streets, market lanes and reserve roads. Existing PBR occlusion for coastal scenery. Cliff normal, roughness and AO reuse the existing coast_land_rocks_01 maps.
- Surface detail is camera-dependent. Physics stays at 60 Hz. Automatic graphics use sustained frame times and late frames. Explicit low settings keep the existing geometry limits. Phone verification is independent of CI.

- Original alpine_relief.png stores periodic horizon elevation, slope variation and valley depth in RGB. The sky shader samples this data for three parallax ranges. Waterfront planting and lighting use the same streaming cells as the banks. Low uses fixed eight-triangle distant pines on the pass, dominant-axis texture sampling in the distance and no parallax march.

## River approaches and rainy streets

- Low beds preserve the view across Shivghat. Bank steps, planting and handrails follow the same grade as the rendered shore strip.
- In rain on Medium and High, project the existing reflection viewport onto district asphalt and market lanes. Water keeps priority near the river. Pavement uses layer 1 to avoid sampling itself in the layer 4 capture. The local tangent plane is approximate on changing grades. Paint falls back to its sky lighting while the viewport serves roads or water.
- Keep the original bridge views, add both chase approaches and capture wet_avenue from the open_world viewpoint. No new art dependencies.

## Ironbridge and curved markets

Keep the brick works unique to Ironbridge's industrial street. One streamed 44,038-triangle shell uses shared time-of-day glazing on Medium and High. Low retains the district tower generator with matching height and footprint. Check the day and night captures for fit. No remote model or HTML viewer is required.

Use the curb at either end of a shop to determine its facing. Project furniture back onto that walk, sample the local elevation, and seat sloping plots on masonry. Collision stays in the existing rectangular broad phase with four slices per storefront.

## District facades, Ironbridge block and Auto heat response

- Use real projecting galleries, piers, fins and balcony rails on straight facade spans. One shadowless relief batch per cell falls away at 92 m. Keep the existing mobile collision rectangles. The industrial block steps down from 28 m to 25 m to 17 m. The brick kit uses six shared materials, the existing interior shader and three sets of trim or tiled PBR maps.
- Request the shared GLB on a background thread near the three relevant districts. A direct teleport can still wait for it. Scene assembly and collision registration remain on the main thread. The distant brick group replaces its detailed children at 94 m with 6 m hysteresis. Conservative occlusion boxes stay inside the walls. Compare CPU cost on hardware.
- Android Auto samples PowerManager thermal status on API 29+ per timing window. Moderate pressure reduces scale and reflection cadence, then six cooler samples release the constraint. Manual presets retain control. Existing frame time logic remains available without thermal data. No added reflection views or lights.

The first block preview increased foundry_day from 433,208 to 547,594 primitives. Replace full shell shadow rendering with a shared opaque shadow envelope per cell. Keep detailed visible walls and recessed doors. Align the lodge stairs to the off-centre opening and the service bays to the actual lane. Review the mill_lodge viewpoint as well as the two established street views.

## High refresh and streaming

Use Android Surface.setFrameRate when available. Recheck the active mode after resume and during driving. A vote is advisory. Auto can lower its cap after missed windows or thermal pressure, then retry after sustained recovery. Keep the 60 Hz physics clock and interpolate previous/current motion for the camera. Test its swept wall limit and spring release independently.

For high refresh use shorter two-split shadows, smaller time-scheduled captures, fewer shaft taps, compact wheels and nearer tree transitions. The visible body stays detailed. Coast hotels, district towers and market blocks use a merged shadow envelope per batch. Cloud Pass prepares a 101 by 201 grid of terrain heights off-thread with direct evaluation while pending. Scene and collider commits remain on the main thread.

The pause benchmark runs a continuous 60-second lap from the coast or an Aurelia route through rain and market seams from open world. No real user input or traffic impacts are replayed. Measure app frame intervals using the monotonic clock and sample render counters every fifteen frames. The report uses the current target with 5 percent scheduling tolerance. Presentation timing, thermal behavior and Android API calls need device testing.

## Browser review and street pass
Use the same Compatibility scene and assets for PC review via a private threaded Web export on CI. Require a driving input check before sharing its artifact. Android remains manual. Follow STYLE.md for street materials. Derive junction signals and braking from the same district clock. Retain full wheels for rapid driving and restrict paint capture to silhouettes under load.

## Free drive and local coachwork
Keep optional third-party bodies on the owner's PC. The loopback page supplies compressed arrays for six material groups in two detail levels. Use the normal catalog if absent. CI exercises the browser bridge with generated triangle data. Offline builds keep their bundled cars. The atlas and coastal routes use the same capsule impact response, with temporary traffic displacement and braking. Free coastal travel uses terrain heights while timed routes retain their lane limits.

Batch map footprints into one indexed draw. The first Doonpur review exceeded the Low draw budget when each building was submitted separately. Keep existing checks. The 78 m exit and 57 m entry bands retain high-detail trees longer. Only register visible Low tree slots for collision. Sample nearby coastal geometry in 16 m cells using the original placement transforms. The river is fordable, with towing reserved for sustained deep-water submersion.
