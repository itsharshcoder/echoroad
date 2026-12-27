# Credits

The vehicle meshes, coastline, city geometry, vegetation, interface, launcher icon and procedural motor sounds were created for Echo Roads. Text uses the Godot fallback font.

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

## Audio

- `game/audio/voice/*.ogg` — 24 English radio host and dispatcher lines for the preview. Generated on the owner's PC with Windows SAPI desktop voices (Microsoft David, Microsoft Zira) from the script text in `game/audio/voice.gd`. Replace with recorded or licensed voice actors before store release.
- `game/audio/sfx/*.ogg` — horn, crash, splash, chime, click, nitro whoosh, screech, wave, rain, wind and bird loops synthesized for Echo Roads (original, CC0).
- Engine and tyre audio are generated at runtime in `game/audio/motor.gd` (original).

## Engine

Godot is distributed under the [MIT licence](https://godotengine.org/license/). See [engine notices](https://github.com/godotengine/godot/blob/4.8-stable/COPYRIGHT.txt). Include applicable notices in the in-game credits before distribution.
