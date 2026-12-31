# Echo Roads • next model delivery

## What to send first

A small pack of **one auto, one commuter scooter, two pedestrians, a dog, one mature deodar and a weathered shop interior** will help more than another complete neighbourhood. Keep each object separate. We can place it, light it, animate it and give it the right collision shape.

The triangle counts below are targets for the closest gameplay view. A higher resolution original is useful alongside the game mesh. Include a screenshot and a wireframe if possible.

| Priority | Asset and quantity | Appearance, dimensions and moving parts | Suggested triangle budget |
|---|---|---|---|
| 1 | Passenger auto-rickshaw, 1 base + 2 liveries | About 2.65 m long. Curved pressed-steel front, single central fork, round headlights, black rubber seals, canvas roof seams, worn vinyl bench, meter, mirrors and a dark footwell. Faded green/yellow or dark navy/cream. Separate front fork, wheels, lights, driver and passenger. | 12–20k near, 3k traffic |
| 1 | Commuter scooter and motorcycle | 1.8–2.1 m long. Rounded fairing, metallic silver or maroon paint, rubber floorboard, recognisable engine casing, disc brake and stand. Separate handlebar, wheels and kickstand. Include a helmeted rider with seated pose and hands on grips. | 8–15k each, 2k distant |
| 1 | 5-door compact hatch and small delivery van | 3.7–4.3 m long. Right-hand drive, ordinary Indian-market proportions, curved lights, dark cabin with seats, realistic wheel arches and tyres. No painted-in reflections. Include mirrors, wheel pivots, emissive brake, reverse and indicator masks. | 14–25k near, 4–7k traffic |
| 1 | 6–10 adult pedestrians | Different builds and silhouettes. Café worker in apron, commuter in kurta, shopkeeper, student with bag, raincoat, shawl and denim variants. Natural fabrics with seam detail and varied shoes. Use a shared rig for idle, walk, brisk walk, sit, converse, flinch and step aside. | 6–12k per person, 1–3k distant |
| 1 | Indian street dog and domestic tabby | Dog about 50 cm at shoulder, lean belly, tan coat, white socks, upright ears and curled tail. Cat about 25 cm at shoulder, striped grey fur, articulated spine and tail. Separate species rigs. Idle, sniff, turn, walk, trot, run and startle clips. Include stride distance and paw-contact frames. | 5–10k each, 1–2k distant |
| 2 | Deodar, jacaranda, broadleaf tree, 3 ages each | Deodar 12–22 m with irregular drooping boughs, jacaranda 7–12 m with sparse purple flowers, shade tree 6–10 m with asymmetric crown. Include root flare, bark normal, cutout foliage cards, wind weights and trunk collider. Supply a summer and dry-season texture. | 2–6k near, 300–800 mid. We bake the far views. |
| 2 | Four modular shop fronts and interiors | Chai counter with kettle and jars, produce stand with baskets, medical shop with shelves, garage with tools and lift. 3–5 m wide bays, 2.1 m doors, deep window returns, ceiling fans, shutters, dusty lower walls, separate Hindi and English sign panels. Leave the pavement and garage bay clear. | 6–15k per bay, 1–3k closed facade |
| 2 | Six residential modules | 2–4 storeys. Hill cottage with slate eaves, stucco row house, old brick corner, narrow rental with screened balconies, gated villa and hillside retaining wall. Give each a distinct roofline and one unique entry. Separate balconies, rain pipes, AC unit, rooftop tank and gate. | 8–20k per building, 2–4k mid, 2–5 materials |
| 2 | Damage texture set | Photograph fractured cement, chipped red brick, exposed aggregate, cracked shop glass and scraped car clearcoat from straight on, in soft light. Include fine hairlines and a larger strike with broken edges. Provide a ruler reference, 10–60 cm coverage, no hard shadows, alpha mask, normal, height and roughness. | 1–2k texture atlas per surface |
| 3 | Street furniture and breakable props | Steel bin with lid, wood crate, earthen pot, bollard, folding barrier, shop stool, bendable sign and lamp post. Send intact and broken versions with identical origin, 3–6 separate large pieces, simple hulls and real dimensions. | 300–1,500 each |
| 3 | Road edges and surface scans | Broken kerb, stone drain, patched tar, tyre wear, oil spots, puddle edges, dry leaves and tufts. Match the scale of the road. Send tileable pavement samples covering 2 m, plus transparent detail patches. | 1–2k maps, shared among districts |

## Integration notes

- Use metres, Y up and local −Z forward. Mark the ground centre and wheel axle positions. Put the pivot of every articulated part at its hinge.
- Keep vehicle glass, paint, lamps, tyres and cabin separate. Send four wheel meshes with local X axle and front steering parents. Supply a plain unbranded paint variant.
- Package unoccupied buildings, signage, furniture, parked vehicles and vegetation as independent assets. Meshes with an attached street or baked cars create placement and collision problems.
- Deliver clips in place, with looping locomotion, a neutral bind pose and root bone. Include a short preview of the foot contacts. Avoid sliding feet and rigid tails.
- Prefer 1K maps for small objects and 2K for hero surfaces. Use sRGB base colour, OpenGL tangent normals and linear ORM (R occlusion, G roughness, B metallic). Leave sunlight and hard shadows out of colour textures.
- Include LOD0, LOD1, LOD2 where available. Use simple solid hulls for walls and independent colliders for open doorways, porches, arches and roof supports. Keep foliage out of trunk collision.
- Suggested files include `model.glb`, `textures/`, `collision.glb`, `preview.jpg`, `license.txt`, `dimensions.txt`. Include original source if redistribution permits.

## Files reviewed

- Bharat pack supplied nine houses, seven shops and their collision sections. The red haveli is the heaviest selected house at 40,002 triangles. Rajasthan house has 39 material slots. A combined atlas and medium-distance LOD would help both.
- Neighborhood pack supplied a distinct hydrant. Existing houses, store, benches, trees, lamps and stunt layouts were skipped.
- Hero car is Eric Chadwick's CarConcept for Darmstadt Graphics Group, CC BY 4.0. The provided versions have 79,120 and 33,954 triangles, each with 23 materials. The same source already contributes to the current fleet. A different production-style vehicle with separate wheels, brake hardware and interior would add more variety.

## Delivery format

Prefer metre-scale GLB, Y up, ground-centred pivots, separate simplified convex colliders and a screenshot from the front and side. Include base color, normal and packed occlusion/roughness/metallic maps. Supply lower-detail meshes when available. Include creator, source URL, redistribution licence and any required credits. Please include proof of permission for the two Driftline packs before public distribution.
