# Field Offices: bill of materials

This is the art list for finishing the Cashbot, Lawbot, Bossbot and Protobot Field Offices, freshening up the Sellbot one, and opening the Sprocket shops at the Cog HQs. It is a handoff for whoever makes the final models, with Meshy or by hand.

**Status on 30 December 2026:** every row is approved and ready to start. The game code is not written yet, and there are no placeholders. The only files here that already exist are the ones being repainted, rows U1 to U11.

## Hand-off message for the artist's Claude Code

> You are making the final 3D models and screen pictures for the Field Offices in Project Toontown, a Godot 4.8 game. You have Meshy. Someone else is building the games themselves, so your job is art only.
>
> **Start here**
> 1. Get the latest `experimental` branch, then read `Godot Project/project-toontown/AGENTS.md` and this whole file.
> 2. All five games are approved and each office gets its own penthouse, so every row is safe to start.
> 3. Do one office at a time: Cashbot, then Lawbot, Bossbot and Protobot. That is the order the games are planned to be built in.
>
> Every path in this file that starts with `assets/`, `scenes/` or `tools/` is inside `Godot Project/project-toontown/`.
>
> **Most important: keep Toontown's art style**
>
> Every new asset has to stay true to the original Toontown's art style, and to everything else already in this game. A player should not be able to tell which pieces are new. If a row's description and the style ever pull apart, the style wins. Better quality means cleaner shapes and sharper painting, never a more realistic look.
>
> - **Look before you make anything.** Open these in Godot first, and keep them beside your model while you work:
>   - **Original shapes and painting:** `assets/estate/furniture/Piano.glb`, `assets/estate/furniture/BugRoomDesk.glb`, `assets/interiors/bank/props/money_bag.glb` and `assets/interiors/bank/props/vault_safe.glb`
>   - **Cog places:** the five `field_office_<letter>.glb` buildings and `field_lift_<letter>.glb` elevators in `assets/buildings/field_office/`
>   - **Toon Resistance places:** `gs_sell.glb`, `gs_cash.glb` and the other outpost models in `assets/resistance/`
> - **Shapes:** simple, chunky and a little crooked. Tops wider than bottoms, bent legs, leaning sides, big knobs and handles. Easy to recognize from its outline alone. No thin, fussy or realistic detail.
> - **Painting:** flat, cheerful colors with soft shadows, highlights, seams and wood grain painted into the picture by hand. No photo textures, grit, rust, scratches or noise.
> - **Surfaces:** matte. No metallic, roughness or normal maps, no reflections, and no glow unless the row asks for it. Even gold and glass are painted to look that way.
> - **Colors:** Cog things use their department's own dark, buttoned-up colors, with a joke in the shape. Toon things are bright, warm and homemade.
> - **Mood:** silly, never scary, gross or violent.
> - **With Meshy:** ask for a low poly, hand-painted, early 2000s cartoon game prop. Its results usually come out too smooth, too detailed, too shiny or too realistic, so simplify the shape, repaint the picture and remove the shine before you save.
> - **Check it in the game.** Stand it beside a Toon and two of the pieces above, in the game's own light. If it stands out as newer, shinier or more detailed, redo it before you mark it Final.
>
> **Work in this order**
> 1. **Cashbot:** C2, C6, C7, C3, C4, C5, C8, then the room C1.
> 2. **Lawbot:** L6, L7, L4, L5, L8, L9, L10, L11, L12, the pictures L13 and L14, then the rooms L2, L3, L1.
> 3. **Bossbot:** B4, B6, B7, B3, B5, B9, then the rooms B1, B2, B8.
> 4. **Protobot:** P3, P4, P2, P5, P6, P7, P8, P9, P11, P10, then the room P1.
> 5. **Elevators:** E1 to E5, at any point. Make all five together so they look like one set. Make the Sprocket, S1, at any point too.
> 6. **Upgrades to older art:** U1 to U7, U10 and U11, at any point. U1, U2 and U4 make the biggest difference.
> 7. **Penthouses:** R1 to R5, each after its own office's other rows. Then the penthouse props: R6, C9, L15, B10 and P12.
> 8. **Sprocket shops:** stalls K1 to K5, uniforms K6 to K10, then the clothes for sale, G1 to G5, at any point after S1.
>
> Build the rooms by hand or from flat pieces, not as one Meshy model.
>
> **For each row**
> 1. Look at that office's street building, `assets/buildings/field_office/field_office_<letter>.glb`, and match its colors and style. The letters are in the style notes below.
> 2. Make the model from the row's description and the style notes below.
> 3. Fix its size, direction, origin, triangle count and part names to match the row. Meshy usually gets these wrong, and it joins moving parts together, so split those into separate named nodes. `tools/build_meshy_props.py` shows how earlier Meshy models were cleaned up.
> 4. Save it at the exact folder and file name listed. If a placeholder is there, replace it. If nothing is there yet, add it anyway, and the game will be built around it.
> 5. Open it in Godot beside a Toon and check its size, front and moving parts.
> 6. Change its row from **Needed** to **Final**, and commit the model, its `.import` file and this file together.
>
> **Please don't**
> - change any game code or scenes, or open the shut Field Offices (`OPEN_FIELD_OFFICES`)
> - rename files or parts, or remake anything listed under "Reuse"
> - use logos or characters from outside the game
> - mark anything Final that looks out of place beside the game's own art
>
> **When you finish a batch,** report which rows are Final, any size or part name you had to change and why, and anything in this list that was unclear. If a row can't be made as written, leave it as Needed and say so.

## What is safe to start

| Office | Is the game settled? | Is it safe to make final art now? |
|---|---|---|
| Sellbot | Finished and open | Yes: its elevator, E1, its penthouse, R1 and R6, and the upgrades |
| Lawbot | Approved | Yes |
| Cashbot | Approved | Yes |
| Bossbot | Approved | Yes |
| Protobot | Approved | Yes |

Sizes may still be tuned a little once the games are playable.

## How the handoff works

1. As each office is built, every model below first gets a plain placeholder at the exact path and size listed here.
2. A finished model replaces its placeholder by using **the same path and file name**. No code should need to change.
3. If a finished model needs a different size or different part names, say so in the commit, so the code can be changed to match.
4. When a final model is in, change its row in this file from **Needed** to **Final**.

## Rules for every model

- **Format:** `.glb` with the pictures inside it. Let the open Godot editor import it, and commit the `.import` file it makes.
- **Direction:** Y is up and the front faces +Z.
- **Origin:** on the floor, in the middle of the model, unless the row says otherwise.
- **Scale:** sizes are width x height x depth in game units, at a scale of 1. A Toon stands roughly 3 to 5 units tall. The elevator opening is part of a model 17.9 wide and 12.5 tall.
- **Moving parts:** where a row lists part names, each has to be a separate node with that exact name, and its pivot where it turns or slides.
- **Collision:** leave it out. The code adds simple solid shapes.
- **Budget:** stay near the triangle count listed. Use one picture up to 1024 x 1024 for a large model and 512 x 512 for a prop. For comparison, the street Field Offices are about 4,000 to 7,000 triangles.
- **Animation:** none needed unless listed. The code moves the named parts.
- **No writing on models.** The game adds text itself.

**Style:** follow "Keep Toontown's art style" in the hand-off message above. It applies to every model, picture and piece of clothing in this file. Match the colors of that department's street building, `assets/buildings/field_office/field_office_<letter>.glb`: `m` Cashbot, `l` Lawbot, `c` Bossbot, `p` Protobot.

**Rooms and Meshy:** Meshy is good at single props and poor at rooms. The rows marked **Room** are better built by hand or from flat pieces.

**Priority:** **A** is needed to play the game. **B** is decoration.

## Shared by every office: reuse, make nothing

| What | Existing file |
|---|---|
| Shopkeeper's cage and the sky outside the penthouse | Keep both from `assets/buildings/field_office/field_penthouse.glb` |
| Penthouse paintings | The frame from `field_painting_mover.glb` with each `field_office_<letter>_portrait.png`, in the same folder |
| Jokes to collect | `field_maze_memo.glb` in the same folder, upgraded in U1 |
| Toon Resistance briefing card | Already in `scenes/buildings/field_card.gd` |
| Difficulty stars on the sign and elevator | `assets/buildings/boss/critic_star.glb` |
| Every Cog | The game's own Cogs. No new Cogs are needed, except the special forms listed below |

**Sellbot** only gains a drink at its existing water coolers, using `assets/battle/gags/glass.glb`.

## Sprocket: the Field Office currency

Toons earn Sprockets only by defeating Field Offices. The file goes in the same folder as the elevators. The placeholder is the game's own `assets/battle/props/gear.glb`.

| ID | File | Pri | Size | Triangles | Parts to name | Description | Status |
|---|---|---|---|---|---|---|---|
| S1 | `sprocket.glb` | A | 2 x 2 x 0.5 | 600 | | A chunky, polished brass toothed wheel with a round hole in the middle, bright and friendly like a prize. It must look different from the plain gray gears that fly out of beaten Cogs, and still read clearly as a tiny picture beside a number | Final |

## Sprocket shops: five Rangers and their stalls

Each Cog HQ's Toon Resistance Outpost gets one new Ranger with a stall, where Toons spend Sprockets. They stand near the gag sellers, so look at `gs_sell.glb`, `gs_cash.glb`, `gs_law.glb`, `gs_boss.glb` and `gs_proto.glb` first. Match their chunky, colorful, homemade look, but make each new stall clearly different from the gag stall beside it. These are built by Toons, so they should be bright and cheerful even where they use Cog scraps.

**Stalls.** Folder: `assets/resistance/`. Leave the counter flat and at least 8 wide, about 3.8 high, with nothing on it: the game puts the goods there. The Ranger stands beside the stall. Each needs one large blank signboard, and a hook or arm where the game hangs the Sprocket, S1.

| ID | File | Pri | Size | Triangles | Parts to name | Description | Status |
|---|---|---|---|---|---|---|---|
| K1 | `sp_sell.glb` | A | 14 x 13 x 8 | 8,000 | | **Sellbot HQ, run by Marge Inn.** The back half of a burgundy used car. The open trunk is the counter, the raised lid is the roof, and a string of blank price tags hangs from it | Final |
| K2 | `sp_cash.glb` | A | 14 x 13 x 8 | 8,000 | | **Cashbot HQ, run by Robin Banks.** A cracked-open green bank safe lying on its back. The round door is propped up as the roof, and the counter is a row of safe deposit boxes with stacks of coins beside it | Final |
| K3 | `sp_law.glb` | A | 14 x 13 x 8 | 8,000 | | **Lawbot HQ, run by Barry Stir.** A wooden witness stand with a counter across the front, a giant gavel as the post for the sign, and a big scale of justice whose two pans are shelves | Final |
| K4 | `sp_boss.glb` | A | 14 x 13 x 8 | 8,000 | | **Bossbot HQ, run by Ty Coon.** A giant golf trophy cup cut open at the front, with the counter inside it, copper handles and three golf clubs holding up a striped awning | Final |
| K5 | `sp_proto.glb` | A | 14 x 13 x 8 | 8,000 | | **Protobot HQ, run by Patton Pending.** A tilted drafting table as the counter, under a tent of rolled blueprint paper held up by four giant pencils, with one corner still only drawn in white lines | Final |

**Uniforms.** Folder: `assets/resistance/uniform/`. The Rangers are ordinary Toons, so they need no model, only clothes. Start from the gag seller pictures, such as `sellC_shirt.png`, and keep every seam, pocket and edge in the same place, because they wrap around the same body. `tools/resistance/uniform.py` drew the originals. Keep the green Ranger shirt, scarf and star badge. Swap the striped apron for a brown leather tool vest with brass buckles, a brass Sprocket on the back, and a tool belt on the bottoms.

| ID | Files | Pri | Size | Description | Status |
|---|---|---|---|---|---|
| K6 | `sellS_shirt.png`, `sellS_sleeve.png`, `sellS_skirt.png` | A | 256 x 256, sleeve 128 x 128 | Marge Inn's uniform, with a red scarf (226, 62, 70) | Final |
| K7 | `cashS_shirt.png`, `cashS_sleeve.png`, `cashS_skirt.png` | A | 256 x 256, sleeve 128 x 128 | Robin Banks's uniform, with a yellow scarf (255, 190, 40) | Final |
| K8 | `lawS_shirt.png`, `lawS_sleeve.png`, `lawS_shorts.png` | A | 256 x 256, sleeve 128 x 128 | Barry Stir's uniform, with a light blue scarf (92, 178, 240) | Final |
| K9 | `bossS_shirt.png`, `bossS_sleeve.png`, `bossS_shorts.png` | A | 256 x 256, sleeve 128 x 128 | Ty Coon's uniform, with an orange scarf (245, 136, 46) | Final |
| K10 | `protoS_shirt.png`, `protoS_sleeve.png`, `protoS_shorts.png` | A | 256 x 256, sleeve 128 x 128 | Patton Pending's uniform, with a purple scarf (166, 104, 214) | Final |

**Goods for sale.** The furniture and pictures reuse other art, so make nothing extra for them. Because players will put these in their houses, they get seen from every side and up close: finish the backs and bottoms too.

| Shop | Furniture | Picture |
|---|---|---|
| Sellbot | Water cooler (`assets/battle/props/watercooler.glb`), filing cabinet (U3), sales trophy (R6) | Mover & Shaker |
| Cashbot | Piggy bank (C7), giant coin (C2), open safe (C9) | Money Bags |
| Lawbot | Eagle nest (L5), office fan (L9), scale of justice (L15) | Legal Eagle |
| Bossbot | Cheese wheel (B4), fruit bowl (B7), golf bag (B10) | The Big Cheese |
| Protobot | Wrong button (P4), gravity coil (P6), fish food dispenser (P12) | Think Tank |

The trophy, safe, scale, golf bag and dispenser are sold one at a time, so in R6, C9, L15, B10 and P12 each `prop` has to be a complete object with its origin on the floor in its own middle. Say in the commit which number is which. The pictures use the frame listed under "Reuse".

**Clothes for sale.** Folder: `assets/toons/clothes/catalog/`. Each set is flat pictures that wrap around the Toon body, for every Toon to wear. Use the same seams and edges as `sellC_shirt.png`, `sellC_sleeve.png`, `sellC_shorts.png` and `sellC_skirt.png` in `assets/resistance/uniform/`. Shirts, shorts and skirts are 256 x 256 and sleeves are 128 x 128. Every set needs all four files: `<name>_shirt.png`, `<name>_sleeve.png`, `<name>_shorts.png` and `<name>_skirt.png`.

| ID | Name | Pri | Description | Status |
|---|---|---|---|---|
| G1 | `sprocket_sell` | B | **Sellbot, the Showroom set.** A burgundy checkered salesman's jacket with a loud, crooked tie, and pinstriped bottoms | Final |
| G2 | `sprocket_cash` | B | **Cashbot, the Teller set.** A green bank teller's vest over a white shirt, with gold coins for buttons, and dark green bottoms with a coin belt buckle | Final |
| G3 | `sprocket_law` | B | **Lawbot, the Courtroom set.** A blue judge's robe with a ruffled white collar, and gray bottoms with a red tape belt | Final |
| G4 | `sprocket_boss` | B | **Bossbot, the Clubhouse set.** A brown and cream argyle golf sweater, and plaid bottoms | Final |
| G5 | `sprocket_proto` | B | **Protobot, the Blueprint set.** Half finished orange and gray work clothes, half blueprint paper with white drawn lines, split down the middle | Final |

## Elevators: one for each department

Folder: `assets/buildings/field_office/`. All five exist and work, but they share one plain dark car and only the door colors change. Each should look like it belongs to its own building. The same model is used on the street and inside the office, so the elevator Toons step into is the one they step out of.

These replace finished files, so **start from the file that is there** and keep all of this the same:

- **Parts:** `frame`, `elevator` (the car), `left_door` and `right_door`, in the same place in the file. A door's trim and emblem go under that door so they slide with it. The rest can be rebuilt.
- **Size:** 17.9 x 12.5 x 6.4 overall, with the same origin, so it still fits the building. The opening is 7 wide.
- **Doors:** saved open. Each slides 3.5 toward the middle to shut, so nothing may stick out far enough to hit the frame.
- **Car walls:** visible only from the inside. The camera sits behind the back wall and has to see through it.
- **Frame:** hidden in the penthouse, so the doors and car have to look right without it.
- **Emblems:** copy each department's from `assets/buildings/cog/cog-department-plaque-horizontal.glb`.

| ID | File | Pri | Size | Triangles | Parts to name | Description | Status |
|---|---|---|---|---|---|---|---|
| E1 | `field_lift_s.glb` | B | 17.9 x 12.5 x 6.4 | 3,500 | As above | **Sellbot, a flashy showroom.** Keep today's burgundy doors, brass trim and emblems. Add a burgundy and brass frame, padded pinstripe walls, a brass handrail and a red carpet | Final |
| E2 | `field_lift_m.glb` | B | 17.9 x 12.5 x 6.4 | 3,500 | As above | **Cashbot, a bank vault.** Riveted green steel doors that meet as one round vault door, with half a brass wheel on each, a brass arch on the frame, walls of safe deposit boxes and a tiled floor with a coin border | Final |
| E3 | `field_lift_l.glb` | B | 17.9 x 12.5 x 6.4 | 3,500 | As above | **Lawbot, a courthouse.** Slate blue doors with carved panels and emblems, fluted columns and square-toothed stone trim on the frame, tall blue wood paneling and a navy marble floor | Final |
| E4 | `field_lift_c.glb` | B | 17.9 x 12.5 x 6.4 | 3,500 | As above | **Bossbot, a private club.** Dark walnut doors with riveted copper bands and emblems, a heavy copper frame, buttoned brown leather walls and a putting green carpet | Final |
| E5 | `field_lift_p.glb` | B | 17.9 x 12.5 x 6.4 | 3,500 | As above | **Protobot, half finished.** Keep today's steel left door and blueprint right door. Carry the split through the frame and car: bolted steel on the left, blueprint panels and orange scaffolding on the right, with loose wires and a hazard-striped floor edge | Final |

## Penthouses: one battle room for each department

Folder: `assets/buildings/field_office/`. This is the top floor, where Toons fight the Cogs and rescue the shopkeeper. Today every office uses the same black room, `field_penthouse.glb`. Each department now gets its own, with its mascot as the owner. They should not look like the boss rooms in ordinary Cog buildings, `assets/buildings/cog/rooms/`.

**Start from a copy of `field_penthouse.glb`** and save it under the new name. Repaint, rebuild or replace anything you like, but keep these the same, because the fights depend on them:

- **Shape:** the walls, ceiling height and both elevator openings. The room is 54 wide, 100 long and 28 to 33 high.
- **Clear floor:** nothing standing within 12 units of the middle line, from one elevator to the other. The Cogs, Toons and camera use it.
- **Markers, not moved:** `elevatorIN_node`, `elevatorOUT_node` and `loc_painting1` to `loc_painting4`. Leave the wall behind each painting flat, 15 wide and 20 high.
- **Parts the game moves:** `cage`, `cage_door`, `hook__billboard`, `floorLamp1__billboard` to `floorLamp4__billboard`, and the flickering groups whose names start with `seq_node`. Keep the cage where it is. Restyle the lamps and screens if you like.
- **Direction:** follow the file, which has Z up.
- **Brightness:** today's room is so dark the walls disappear. Keep it moody, but light enough to see the theme and a dark-suited Cog.

| ID | File | Pri | Size | Triangles | Parts to name | Description | Status |
|---|---|---|---|---|---|---|---|
| R1 | `field_penthouse_s.glb` | A, **Room** | 54 x 33 x 100 | 14,000 | As above | **Sellbot: the Mover & Shaker's sales floor.** Burgundy walls with brass sunbursts, a wall of screens showing sales charts, award shelves, brass chandeliers and a rising arrow set into the floor | Final |
| R2 | `field_penthouse_m.glb` | A, **Room** | 54 x 33 x 100 | 14,000 | As above | **Cashbot: Money Bags' private vault.** Riveted green steel, walls of safe deposit boxes, pillars of stacked coins, coin counting machines, a round vault frame at each elevator and a giant coin set into the floor | Final |
| R3 | `field_penthouse_l.glb` | A, **Room** | 54 x 33 x 100 | 14,000 | As above | **Lawbot: the Legal Eagle's high court.** A towering judge's bench in place of the desk, stone columns, blue paneling, tall shelves of law books, twig nest details up high and scales of justice set into a navy marble floor | Final |
| R4 | `field_penthouse_c.glb` | A, **Room** | 54 x 33 x 100 | 14,000 | As above | **Bossbot: The Big Cheese's clubhouse.** Walnut paneling with copper bands, buttoned leather, a stone fireplace, golf trophies, cheese wheels aging on shelves and a putting green down the middle of the floor | Final |
| R5 | `field_penthouse_p.glb` | A, **Room** | 54 x 33 x 100 | 14,000 | As above | **Protobot: the Think Tank's unfinished lab.** One side bolted steel, the other blueprint panels and orange scaffolding, with bubbling tanks, loose wires, chalk outlines where furniture should be and a half-drawn gear on the floor | Final |
| R6 | `sellbot/penthouse_props.glb` | B | Each under 8 x 8 x 8 | 3,000 | `prop1` to `prop3` | A giant sales trophy, a megaphone on a stand and a chart on an easel, for the Sellbot penthouse | Final |

The other four offices' penthouse props are in their own tables: C9, L15, B10 and P12.

## Upgrades to older art

Folder: `assets/buildings/field_office/`. These pieces work today, but they still use the original game's small, blurry pictures. Most belong to the finished Sellbot maze. U1 and U10 are shared by every office, so keep those neutral instead of matching one department. U8 and U9 were replaced by the themed penthouses, R1 to R5.

These replace finished files, so **start from the file that is there**. Keep its size, origin, part names and direction. Several of these older files have Z up instead of Y, so follow the file and not the general rule above. The numbered `.png` files beside a model are copies of the pictures inside it, so change both. Where a row says to repaint, keep every picture in the same place on its sheet.

| ID | File | Pri | Size | Triangles | Parts to name | Description | Status |
|---|---|---|---|---|---|---|---|
| U1 | `field_maze_memo.glb`, `field_memo_card_0.png` | A | 1.4 x 1.8 x 0.3 | 200 | `memo` | The Joke page players collect all game. A crisp curled page with a purple ink splat. It keeps the word JOKE, which is the one exception to the no-writing rule. The `.png` is the same page for the screen | Final |
| U2 | `field_maze_balloon.glb` | A | 1.1 x 1.2 x 1.1 | 600 | `waterBalloon` | A round, wobbly water balloon with a knot on top and a soft highlight. Paint it white and light gray only, because the game tints it a random color. Origin at the bottom | Final |
| U3 | `field_maze_cabinet.glb` | A | 2.8 x 5.1 x 3.3 | 1,200 | `prop_cabinetSmFalling_cfg` | The filing cabinet that falls on Toons. Crooked, stuffed with papers, two drawers hanging open | Final |
| U4 | `field_maze_quadrant1.glb` to `field_maze_quadrant9.glb` | A | No change | No change | All | Repaint the furniture: desks, chairs, lamps, boxes, typewriters, phones, cabinets and cooler stands. All nine files share the same seven sheets, so paint each once at 1024 x 1024 and put it in all nine. Do not move or reshape anything, because players walk around it | Final |
| U5 | `field_maze_level.glb`, and the floor in the U4 files | A | No change | No change | All | Repaint the maze floor, outer walls and ceiling. Worn checkered office tile with scuffs and shoe marks, and dingy paneled walls with burgundy and brass trim, so it belongs to Sellbot. Keep the floor light enough to see Cogs and Jokes on it | Final |
| U6 | `field_maze_divider.glb`, and the dividers in the U4 files | A | 8.9 x 9.5 x 0.8 | 600 | All | Cubicle dividers in burgundy fabric with a brass edge, pinned memos and sticky notes, and small feet. Both have to match | Final |
| U7 | `field_maze_exit.glb` | A | 17.9 x 12.5 x 18 | 3,000 | `left_door`, `right_door`, `frame`, `elevator`, `light` | The maze exit everyone runs to. Match the Sellbot elevator, E1, and make the lamp above the doors easy to spot. The doors slide like the elevators' | Final |
| U10 | `minimap_frame.png`, `minimap_icons.png`, `field_boss_gui_0.png`, `field_boss_gui_1.png`, `field_flythru.glb` | B | Twice today's pixels | | | Redraw the maze map frame, map icons, Cog counter and Toon Resistance briefing screen. Keep the same layout and see-through areas, because the game cuts pieces out of these sheets | Final |
| U11 | `field_splash.glb` | B | 1 x 1, flat | 2 | | A crisp cartoon water splash with a see-through background, 512 x 512 | Final |

**Swaps the game side will make, so make nothing for these:**

| Older piece | Newer piece already in the game |
|---|---|
| Mover & Shaker and Legal Eagle paintings | `field_office_s_portrait.png` and `field_office_l_portrait.png` in the same folder |
| Street side walls, `walls.glb` | `assets/buildings/multi/suit_walls_multi.glb` |
| Street name sign, `sign.glb` | `assets/buildings/cog/cog_nameplate.glb` |
| Feather and Red Tape | `assets/battle/gags/feather.glb` and `assets/battle/gags/redtape.glb` |
| Maze water cooler, top part only | `assets/battle/gags/watercooler.glb` |
| Maze paper stacks | The `m_papers` parts of `assets/buildings/boss/auditor_counting.glb` |

## Cashbot: Inflation

Folder: `assets/buildings/field_office/cashbot/`. Mascot: Money Bags. Toons roll giant coins at four Money Bags, who swallow them and swell into balls. Each ball is pushed into a coin slot.

| ID | File | Pri | Size | Triangles | Parts to name | Description | Status |
|---|---|---|---|---|---|---|---|
| C1 | `vault_room.glb` | A, **Room** | 100 x 25 x 100 | 6,000 | | Square bank vault with riveted green steel walls and a tiled floor. One opening for the elevator, one across from it for the exit, and flat wall space for four slots | Final |
| C2 | `giant_coin.glb` | A | 4 x 4 x 0.6 | 400 | | A gold coin standing on its edge with the Cashbot emblem raised on both sides. Origin at its center | Final |
| C3 | `coin_machine.glb` | A | 6 x 9 x 5 | 2,500 | `lever`, `light` | A bulky coin press with a chute at the front that coins roll out of | Final |
| C4 | `coin_slot.glb` | A | 11 x 12 x 2 | 1,200 | `light` | A wall frame around a giant round-ended coin slot with a 9 unit wide opening, and a lamp on top. Origin at the back | Final |
| C5 | `vault_exit.glb` | A | 18 x 14 x 3 | 3,000 | `door`, `lock1` to `lock4` | A round vault door in a frame, with four chunky locks that open one at a time | Final |
| C6 | `money_bags_ball.glb` | A | 8 x 8 x 8 | 5,000 | | Money Bags swollen into a perfect ball: his face on the front, his green striped suit stretched tight with popped buttons, and tiny hands and feet sticking out. Origin at its center, because it rolls | Final |
| C7 | `piggy_bank.glb` | A | 4 x 3.5 x 5 | 1,800 | | A friendly pink piggy bank with a slot on its back. This is how Toons heal, so it has to look like it belongs to the Toons | Final |
| C8 | `piggy_bank_pieces.glb` | B | 5 x 1 x 5 | 800 | `piece1` to `piece6` | The same piggy bank burst into six large pieces | Final |
| C9 | `penthouse_props.glb` | B | Each under 8 x 8 x 8 | 3,000 | `prop1` to `prop3` | A gold bar stack, a ticker machine and an open safe, for the penthouse | Final |

Reuse: Mint shelves and stock in `assets/cog_hq/mint/`, safes from `assets/cog_hq/cfo_safe.glb` and `assets/interiors/bank/props/vault_safe.glb`, and `assets/interiors/bank/props/money_bag.glb`.

## Lawbot: Flying

Folder: `assets/buildings/field_office/lawbot/`. Mascot: Legal Eagle. Toons fly through a tall shaft of offices with a propeller pack. The original's code for this survives in `cogdominium/CogdoFlying*.py`, but none of its models do.

The course is one start, five to seven sections and one end. Each section is 170 units long, as in the original. The code lays the sections out from the pieces below, so nobody has to model eight whole sections.

| ID | File | Pri | Size | Triangles | Parts to name | Description | Status |
|---|---|---|---|---|---|---|---|
| L1 | `shaft_wall.glb` | A, **Room** | 34 x 70 x 2 | 1,200 | | One repeating panel of blue-gray office wall with tall windows, columns and filing shelves. Its left and right edges must join. Five make a section | Final |
| L2 | `start_platform.glb` | A, **Room** | 60 x 6 x 55 | 2,000 | | A marble courthouse landing with steps and a railing, open at the front | Final |
| L3 | `end_platform.glb` | A, **Room** | 60 x 20 x 55 | 2,500 | | A matching landing with a columned doorway for the exit elevator | Final |
| L4 | `lamp_platform.glb` | A | 16 x 14 x 16 | 900 | `cone` | A hanging office lamp, wide and flat enough on top to land on. `cone` is its beam of light. Origin at the top of the flat part | Final |
| L5 | `eagle_nest.glb` | A | 14 x 6 x 14 | 1,800 | | A giant bird's nest woven from pens, ties, scrolls and red tape, on a stone ledge | Final |
| L6 | `propeller_pack.glb` | A | 1.6 x 2 x 1.2 | 1,500 | `hub`, `light` | A cartoon backpack with straps, a small motor and a warning lamp. Origin where it touches a Toon's back | Final |
| L7 | `propeller_blades.glb` | A | 4 x 0.4 x 4 | 500 | `propeller1` to `propeller3` | Three wooden blades around the middle. They come off one at a time as fuel runs out. Also used as the fuel pickup. Origin at the hub | Final |
| L8 | `whirlwind.glb` | A | 8 x 60 x 8 | 1,200 | `ring1` to `ring4` | A cartoon tornado full of flying paper, in four stacked parts that spin at different speeds | Final |
| L9 | `wall_fan.glb` | A | 9 x 9 x 3 | 1,200 | `blades` | A big caged office fan that blows Toons along. Origin at the back | Final |
| L10 | `duct.glb` | A | 10 x 10 x 34 | 600 | | A square metal air duct to fly around. Both ends must join | Final |
| L11 | `paper_stack.glb` | A | 12 x 30 x 12 | 900 | | A leaning tower of law books and document boxes | Final |
| L12 | `red_tape_ring.glb` | A | 5 x 2 x 5 | 400 | | Loops of red tape circling a Toon, open in the middle, worn while protected | Final |
| L13 | `progress_meter.png` | A | 128 x 1024 pixels | | | A see-through picture for the screen: a tall course gauge with an X at the finish | Final |
| L14 | `fuel_gauge.png` | A | 256 x 256 pixels | | | A see-through picture for the screen: a round gauge with an empty middle | Final |
| L15 | `penthouse_props.glb` | B | Each under 8 x 8 x 8 | 3,000 | `prop1` to `prop3` | A bookcase of law books, a scale of justice and a perch with a gavel, for the penthouse | Final |

Reuse: `assets/battle/gags/feather.glb` for the healing feathers and `assets/battle/gags/redtape.glb` for the protection pickup.

Seven original sounds can be copied from `Original Toontown Assets/Game Assets/phase_5/audio/sfx/tt_s_ara_cfg_*.ogg`.

## Bossbot: Corporate Ladder

Folder: `assets/buildings/field_office/bossbot/`. Mascot: The Big Cheese. Toons climb four levels while Big Cheeses roll cheese wheels at them. A banana peel trips each one, and that opens the lift up.

| ID | File | Pri | Size | Triangles | Parts to name | Description | Status |
|---|---|---|---|---|---|---|---|
| B1 | `tower_level.glb` | A, **Room** | 90 x 24 x 90 | 5,000 | | One floor of a copper and wood office tower, with big windows and space for ramps. It is used four times, stacked | Final |
| B2 | `ramp.glb` | A, **Room** | 14 x 12 x 34 | 500 | | A wide carpeted office ramp with low rails. Origin at the bottom end | Final |
| B3 | `level_lift.glb` | A | 12 x 10 x 12 | 1,500 | `platform`, `gate` | An open brass lift with a gate across the front | Final |
| B4 | `cheese_wheel.glb` | A | 6 x 6 x 2.5 | 700 | | A giant yellow cheese wheel standing on its edge, with holes and a waxy rind. Origin at its center, because it rolls | Final |
| B5 | `cheese_rack.glb` | A | 12 x 8 x 6 | 1,200 | | A wooden rack stacked with cheese wheels, where the Big Cheese gets them | Final |
| B6 | `mail_cart.glb` | A | 4 x 5 x 6 | 1,500 | `wheel1` to `wheel4` | An overloaded office mail cart spilling letters. A Flunky pushes it from behind | Final |
| B7 | `fruit_bowl.glb` | A | 4 x 4 x 4 | 900 | | A small table with a big bowl of bananas, where Toons pick up peels | Final |
| B8 | `break_room.glb` | A, **Room** | 18 x 11 x 14 | 2,500 | | A cozy open-fronted break room with a counter, coffee machine and noticeboard | Final |
| B9 | `tower_exit.glb` | A | 18 x 14 x 3 | 1,800 | `door_left`, `door_right` | Grand double doors with brass handles for the top level | Final |
| B10 | `penthouse_props.glb` | B | Each under 8 x 8 x 8 | 3,000 | `prop1` to `prop3` | A golf bag, a cheese board on a stand and a globe, for the penthouse | Final |

Reuse: `assets/battle/gags/banana.glb` for the peel and `assets/cog_hq/picnic_cake.glb` for the healing cake.

## Protobot: Trial and Error

Folder: `assets/buildings/field_office/protobot/`. Mascot: Think Tank. Four Think Tanks watch from behind glass and run random trials that change the room's rules. Pressing every "wrong result" button overheats the one running the trial.

| ID | File | Pri | Size | Triangles | Parts to name | Description | Status |
|---|---|---|---|---|---|---|---|
| P1 | `test_room.glb` | A, **Room** | 90 x 30 x 90 | 5,000 | | A square test room. One half is finished gray steel, and the other is still a blue drawing with white lines and orange scaffolding | Final |
| P2 | `watch_booth.glb` | A | 16 x 14 x 8 | 2,500 | `glass`, `light` | A booth with a big window and a control desk where a Think Tank stands. It is used four times. Origin at the back | Final |
| P3 | `think_tank_overheated.glb` | A | 1 x 0.75 x 0.6 | 4,000 | | The head from `assets/cogs/heads/tk.glb`, but cracked, boiling and half empty, with a dazed face. Match that head's size and origin exactly | Final |
| P4 | `wrong_button.glb` | A | 4 x 4 x 4 | 900 | `button` | A stand with a huge red button on top | Final |
| P5 | `trial_board.glb` | A | 14 x 10 x 2 | 1,000 | `screen` | A hanging sign frame with a blank screen for the trial's name and clock. Origin at the top | Final |
| P6 | `gravity_coil.glb` | A | 8 x 14 x 8 | 1,500 | `ring` | A tall coil with a floating ring, for the low gravity trial | Final |
| P7 | `shrink_ray.glb` | A | 6 x 8 x 10 | 1,800 | `barrel` | A silly ray gun on a stand, for the shrinking trial | Final |
| P8 | `ice_blower.glb` | A | 8 x 8 x 8 | 1,500 | `fan` | A frosty machine with a wide nozzle, for the icy floor trial | Final |
| P9 | `float_platform.glb` | A | 10 x 1.5 x 10 | 400 | | A square panel, half built and half drawn. Origin at the top | Final |
| P10 | `lab_table.glb` | B | 10 x 4 x 5 | 1,000 | | A messy lab table with blueprints and flasks | Final |
| P11 | `test_exit.glb` | A | 18 x 14 x 3 | 1,800 | `door` | A heavy test chamber door that slides up, with hazard stripes | Final |
| P12 | `penthouse_props.glb` | B | Each under 8 x 8 x 8 | 3,000 | `prop1` to `prop3` | A drawing board, a rack of spare Cog heads and a fish food dispenser, for the penthouse | Final |

Made in code, so no model is needed: the Laff bubbles, the icy floor, the dark and the shrinking itself.

## Sounds

Use the game's own sounds first. These have no obvious match yet, and can be silent until someone makes or finds them:

- **Cashbot:** a giant coin rolling, a gulp, a body swelling up and a ball dropping into a slot
- **Bossbot:** a cheese wheel rolling and a cart rattling
- **Protobot:** water boiling, glass cracking and a trial buzzer

## Finished pieces: what to know

Every row above is Final. Every listed part name is there. These are the differences from the tables:

- **Prop order.** Each `penthouse_props.glb` holds three separate props, each with its own origin on the floor:

| Office | `prop1` | `prop2` | `prop3` |
|---|---|---|---|
| Sellbot | Sales trophy | Megaphone on a stand | Chart on an easel |
| Cashbot | Gold bars | Ticker machine | Safe |
| Lawbot | Law bookcase | Scales | Perch with a gavel |
| Bossbot | Golf bag | Cheese board | Globe |
| Protobot | Drawing board | Spare heads rack | Fish food dispenser |

- **Tower floor, B1.** It has four extra parts to hide or show: `floor_cover` and `ceiling_cover` close the two ramp holes, and `front_panel` and `back_panel` open the front and back walls. The ramps, B2, go at x -36: one at z 32 on the floor, and one at z -2, 12 up. Turn every second floor 180 degrees.
- **Red tape ring, L12, and propeller blades, L7.** The ring is 4.7 across instead of 5, and the blades are 3.6 across instead of 4.
- **Overheated Think Tank, P3.** It keeps the same built-in enlargement as `tk.glb`, so it swaps in at the same size and place.
- **Protobot penthouse, R5.** One flickering group is empty, because nothing lights up on the blueprint side.
- **Triangles.** Some pieces are over their listed count: S1 840, E2 3,670, U7 3,056, R2 16,085, R4 15,388, C1 7,842, C2 566, C5 4,586, L1 1,734, L2 2,718, L3 3,126, B1 6,162, P1 6,578 and P6 2,680.
- **Sprocket hooks.** Where the hook ends on each stall, in x, y, z: Sellbot 6.45, 7.8, 2.9. Cashbot 6.45, 6.9, 3.0. Lawbot 4.0, 5.6, 3.7. Bossbot 6.3, 7.4, 3.7. Protobot -6.6, 5.8, 3.8.
- **Skirts.** The game's skirt pictures have the waist at the bottom.

## Nothing left to decide

The healing items (C7, C8, B8), all five battle rooms, and the five Rangers with their shops are approved. Every row can be made as written.
