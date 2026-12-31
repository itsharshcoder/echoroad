# Credits

## Mustang GT

The player supplied the Blender and OBJ archives dated 13 April 2021. The three Mustang meshes use the exported OBJ with rebuilt finishes, revised wheel hubs, lights, rear trim and a separate mobile mesh. The interior uses the credited CarConcept cockpit below. The archives contain no licence file. Confirm redistribution and vehicle branding rights before publishing.

## Suri bodywork

[CarConcept](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/CarConcept) by Eric Chadwick, © 2024 Darmstadt Graphics Group GmbH, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Adapted exterior mesh in `game/assets/suri.glb` and the reduced geometry version in `game/assets/suri_mobile.glb`. Rescaled and reoriented, combined panels, removed logos and replaced all source materials and textures. The adapted seats, dash, steering assembly, brake discs, tyres and rims are separate reduced meshes in `game/assets/cockpit.glb` and `game/assets/forged.glb`. Both derive from the same CarConcept source under CC BY 4.0.

The wheel meshes, trim, other vehicle meshes, coastline, city geometry, vegetation, interface, launcher icon and procedural motor sounds were created for Echo Roads. Text uses the Godot fallback font.

## Licensed assets

All files below are in `game/assets/tex/` (photoscanned PBR sets, 1k JPG maps: diff = colour, nor_gl = OpenGL normal, rough = roughness, ao = ambient occlusion, disp = displacement/height used by parallax occlusion mapping). They use the [Poly Haven CC0 licence](https://polyhaven.com/license). The manifest with sources is in `game/assets/tex/manifest.json`.

| Set | Name | Artist | Maps | Source |
| --- | --- | --- | --- | --- |
| asphalt_02 | Asphalt 02 | Rob Tuytel | diff, nor_gl, rough, ao, disp | https://polyhaven.com/a/asphalt_02 |
| cobblestone_floor_08 | Cobblestone Floor 08 | Rob Tuytel | diff, nor_gl, rough, ao, disp | https://polyhaven.com/a/cobblestone_floor_08 |
| brick_wall_001 | Brick Wall 001 | Rob Tuytel, Dimitrios Savva | diff, nor_gl, rough, ao, disp | https://polyhaven.com/a/brick_wall_001 |
| clay_plaster | Clay Plaster | Amal Kumar | diff, nor_gl, rough, ao, disp | https://polyhaven.com/a/clay_plaster |
| clay_roof_tiles_02 | Clay Roof Tiles 02 | Amal Kumar | diff, nor_gl, rough, ao, disp | https://polyhaven.com/a/clay_roof_tiles_02 |
| coast_sand_01 | Coast Sand 01 | Rob Tuytel | diff, nor_gl, rough, ao | https://polyhaven.com/a/coast_sand_01 |
| coast_land_rocks_01 | Coast Land Rocks 01 | Rob Tuytel, Rico Cilliers | diff, nor_gl, rough, ao, disp | https://polyhaven.com/a/coast_land_rocks_01 |
| leafy_grass | Leafy Grass | Charlotte Baglioni | diff, nor_gl, rough, ao | https://polyhaven.com/a/leafy_grass |
| wood_planks | Wood Planks | Amal Kumar | diff, nor_gl, rough, ao | https://polyhaven.com/a/wood_planks |
| fabric_pattern_07 | Fabric Pattern 07 | Rob Tuytel | nor_gl, rough, ao (AO map reused as cloth colour) | https://polyhaven.com/a/fabric_pattern_07 |
| corrugated_iron_02 | Corrugated Iron 02 | Jenelle van Heerden, Sergej Majboroda | diff, nor_gl, rough, ao | https://polyhaven.com/a/corrugated_iron_02 |
| bark_brown_02 | Bark Brown 02 | Rob Tuytel | diff, nor_gl, rough, ao | https://polyhaven.com/a/bark_brown_02 |
| metal_plate | Metal Plate | Rob Tuytel | diff, nor_gl, rough, ao | https://polyhaven.com/a/metal_plate |

Earlier sets in `game/assets/` remain in use for the sky:

| Files | Source | Artist |
| --- | --- | --- |
| kloofendal_48d_partly_cloudy_puresky_2k.hdr | [Kloofendal 48d Partly Cloudy Puresky](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky) | Greg Zaal and Jarod Guest |

The files `asphalt_02_*`, `grass_path_2_*` and `rocky_terrain_02_*` in `game/assets/` are superseded by the sets above (CC0, Poly Haven, artists Rob Tuytel and Amal Kumar).

## 3D models, skies and riverside assets (27 December 2026)

All models are in `game/assets/models/<name>/` as glTF with 2k JPG texture sets (colour, normal, roughness/AO/metal). Source and authors are in `game/assets/models/manifest.json`. Licence: [Poly Haven CC0](https://polyhaven.com/license).

| Model | In game | Artist | Source |
| --- | --- | --- | --- |
| street_lamp_02 | promenade and pier lamps | Josh Dean | https://polyhaven.com/a/street_lamp_02 |
| painted_wooden_bench | promenade benches | Kirill Sannikov | https://polyhaven.com/a/painted_wooden_bench |
| brass_diya_lantern | bazaar stall lanterns | Bhargav Kubal | https://polyhaven.com/a/brass_diya_lantern |
| brass_pot_02 | stall brass pots | Rico Cilliers | https://polyhaven.com/a/brass_pot_02 |
| ceramic_pot | stall earthen pots | Aron Łyczek | https://polyhaven.com/a/ceramic_pot |
| planter_pot_clay | stall planters | Amal Kumar | https://polyhaven.com/a/planter_pot_clay |
| wooden_crate_02 | stall crates | James Ray Cock, Jurita Burger | https://polyhaven.com/a/wooden_crate_02 |
| wooden_bucket_01 | pier and beach buckets | James Ray Cock | https://polyhaven.com/a/wooden_bucket_01 |
| wicker_basket_02 | stall baskets | Kuutti Siitonen | https://polyhaven.com/a/wicker_basket_02 |
| wooden_picnic_table | beach and valley overlook tables | Ulan Cabanilla | https://polyhaven.com/a/wooden_picnic_table |
| rock_09 | river boulders | Jenelle van Heerden | https://polyhaven.com/a/rock_09 |
| ocean_buoy | sea buoys off the pier | Mateusz Sadek | https://polyhaven.com/a/ocean_buoy |
| potted_plant_04 | potted plants at lamp bases | James Ray Cock | https://polyhaven.com/a/potted_plant_04 |

Sky panoramas (2k HDR, same licence):

| File | Use | Artist | Source |
| --- | --- | --- | --- |
| game/assets/sky/belfast_sunset_puresky_2k.hdr | golden hour sky | Greg Zaal | https://polyhaven.com/a/belfast_sunset_puresky |
| game/assets/sky/qwantani_night_puresky_2k.hdr | night sky | Greg Zaal | https://polyhaven.com/a/qwantani_night_puresky |

## Audio

- `game/audio/voice/*.ogg` — 24 English radio host and dispatcher lines generated on the owner's PC with the [Piper](https://github.com/rhasspy/piper) neural TTS engine (MIT licence). Radio host: `en_US-lessac-high`; dispatcher: `en_US-ryan-high`, both from [rhasspy/piper-voices](https://huggingface.co/rhasspy/piper-voices). Check each voice's MODEL_CARD for its training-set licence; replace with recorded or licensed voice actors before store release.
- `game/audio/sfx/*.ogg` — horn, crash, splash, chime, click, nitro whoosh, screech, wave, rain, wind and bird loops synthesized for Echo Roads (original, CC0).
- Engine and tyre audio are generated at runtime in `game/audio/motor.gd` (original).

## Engine

Godot is distributed under the [MIT licence](https://godotengine.org/license/). See [engine notices](https://github.com/godotengine/godot/blob/4.8-stable/COPYRIGHT.txt). Include applicable notices in the in-game credits before distribution.

## Seafront furnishings

The following 2K glTF models use the [Poly Haven CC0 licence](https://polyhaven.com/license).

- [Fire Hydrant](https://polyhaven.com/a/fire_hydrant) by Gonçalo Felício
- [Lifebuoy](https://polyhaven.com/a/lifebuoy) by Hank Kaamura
- [Outdoor Table Chair Set 01](https://polyhaven.com/a/outdoor_table_chair_set_01) by James Ray Cock
- [Utility Box 01](https://polyhaven.com/a/utility_box_01) by James Ray Cock
- [Planter Box 02](https://polyhaven.com/a/planter_box_02) by James Ray Cock
- [Shrub 02](https://polyhaven.com/a/shrub_02) by Rico Cilliers

## Ironbridge

Quaternius, Downtown City MegaKit Standard, Building_Large_2 and its brick, metal/concrete and trim textures. Supplied archive License_Standard.txt dedicates the kit to CC0 1.0. https://quaternius.com/ · https://creativecommons.org/publicdomain/zero/1.0/
The adapted foundry.glb recentres the walls, packs the PBR maps at up to 1024 px, combines surfaces and substitutes Echo Roads' sky and room material for the original glass and interior previews.

The same Quaternius CC0 Downtown City MegaKit Standard archive also supplies Building_Medium_2_001 and Building_Small_1 for the adjoining exchange and lodge. All three meshes share the original adapted trim, brick and metal/concrete texture set in foundry.glb.

Optional PC preview bodies from owner-supplied R8, Challenger, Range Rover Sport, GLS 580, RS Q8, 911 GT3, Corvette Stingray and Bekasin Studio VAZ2101 files are local only. Creator and distribution terms are unconfirmed. Do not bundle these files for release without licence review.
