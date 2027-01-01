# Slim Field Offices: bill of materials

This is the art list for the new street fronts of the five Field Offices. They are the same offices as today, at the width of their elevator. All five designs are approved, and they will replace the wide fronts on every street. It is a handoff for whoever makes the final models, with Meshy or by hand.

**Status on 1 January 2027:** all five rows are Needed. Nothing is at any of these paths yet, and the game doesn't use them yet. This is the whole list: five models.

## Hand-off message for the artist's Claude Code

> You are making the final models for the five slim Field Office fronts in Project Toontown, a Godot 4.8 game. Someone else is putting them on the streets, so your job is art only.
>
> **Start here**
> 1. Get the latest `experimental` branch, then read `Godot Project/project-toontown/AGENTS.md` and this whole file.
> 2. Read "Keep Toontown's art style" in `docs/field-office-assets.md`. All of it applies here too. If a row's description and the style ever pull apart, the style wins.
> 3. Open the pictures in `docs/slim-office-guide/`, and the five mockups in `docs/slim-office-guide/mockups/`.
>
> Every path in this file that starts with `assets/`, `scenes/` or `tools/` is inside `Godot Project/project-toontown/`.
>
> **Start from the mockups.** Each one is already the right size, with every part named and its animation in place. Keep its shape, then make it cleaner, rounder and better painted, until it matches its full-size brother, `assets/buildings/field_office/field_office_<letter>.glb`. The letters are s for Sellbot, m for Cashbot, l for Lawbot, c for Bossbot and p for Protobot. Meshy isn't needed here. If you use it for a detail, simplify and repaint what it makes.
>
> **Send everything back as one package**
>
> Send all five finished models back through GitHub as soon as they are ready, as **one total package**: one commit pushed to `experimental`, with every model, its `.import` file, any pictures Godot pulls out of it, and this file. If it truly can't all go in one, use as few packages as possible. Don't push office by office. Get the latest `experimental` again just before you push, and commit only your own files.
>
> **Work in this order**
> 1. **F2, Cashbot, first, to try the style.** Check it beside the full-size Cashbot office, and fix the style before you go on. Show a picture to the person you work for, but don't push it on its own.
> 2. Then F1 Sellbot, F3 Lawbot, F4 Bossbot and F5 Protobot.
>
> **For each row**
> 1. Make the model from its mockup, the row and the rules below.
> 2. Save it at the exact folder and file name listed, not over the mockup.
> 3. Let the Godot editor import it.
> 4. Check it as in "How to check a front" below.
> 5. Change its row from **Needed** to **Final**.
>
> **Please don't**
> - change any game code or scenes
> - change, rename or delete today's full-size offices or the elevators. The game still uses them
> - rename parts or the animation
> - put any writing on the models. The game adds the sign
> - use logos or characters from outside the game
>
> **When you are done,** report which rows are Final, any size or part name you had to change and why, and anything here that was unclear. If a row can't be made as written, leave it as Needed and say so.

## The pictures

Folder: `docs/slim-office-guide/`

| Picture | What it shows |
|---|---|
| `preview_five.png` | All five from the front. The main reference for every row |
| `preview_five_side.png` | All five from an angle, with their side walls and roofs |
| `preview_compare.png` | Each one beside today's full-size office |
| `preview_street_ttc.png` | Sellbot and Cashbot on a street in Toontown Central, with Toons for scale |
| `preview_street_dock.png` | Lawbot and Bossbot on a street in Donald's Dock |
| `preview_street_melody.png` | Protobot on a street in Minnie's Melodyland, with a Lawbot office behind it |

The elevators, signs, stars, gray walls and Toons in these pictures are not part of the models.

## Rules for all five

- **Width is the hard limit: 18.2, with nothing past 9.1 to either side.** Outhouses and neighboring shops stand right beside some lots. The top half sways up to 1.74 degrees each way, so `Upper` may be at most 17.6 wide standing still. That keeps it inside 18.2 while it sways.
- **Depth:** at most 12. Nothing farther back than 9 behind the doors. Up to 12.5 high, nothing farther out than 1.5 in front of the doors. Higher up, brows, eyes and roofs may lean out to 3.
- **Height:** about 35, the same as today's offices. Keep each within half a unit of its row.
- **Direction and origin:** Y is up and the front faces +Z. The origin is on the ground in the middle of the elevator doors.
- **The elevator is a separate model** and is not part of these files. `field_lift_<letter>.glb` (17.9 wide, 12.5 high, about 6.5 deep) stands at the origin and fills the whole ground floor front. Leave that space empty: nothing in front of the doors, and only thin trim over the outer 0.6 of its frame. The Cashbot arch may also cross the frame's upper corners, as in the mockup. Keep the 8 wide opening clear. Test with it in place.
- **Closed on every side.** On city streets the game puts plain gray Cog walls on both sides of the office, up to about 25 high. They cover part of the side walls, but on farm and forest streets the office stands alone. So paint the side walls and the back too, and leave no gaps, even seen from the ground looking up. `Upper` has to dip about half a unit into the ledge on `Fixed`, so no gap opens while it sways.
- **Sign and stars:** made by the game. A nameplate 11 wide and 4.4 high hangs from `sign_origin`, with up to five stars above it. Together they cover the middle 11 or so, from about 11.5 to 17.5 up. Put nothing important there and nothing that sticks out through them.
- **Parts, exactly as in the full-size files:** `office` holds `Upper`, `Fixed`, `sbfo_door_origin` and `sign_origin`, and the two eyes are inside `Upper`. `Upper` pivots at 15.6 up, in the middle. `sbfo_door_origin` is at 0, 0, 0. `sign_origin` is at 0 across, 13.6 up and 1.4 out.
- **Eyes:** only the pupils (or the drawn target on Protobot) are the named eye parts. The white shapes and brows belong to `Upper`. Keep pupils perfectly round, never squeezed. They slide about 1 to 2.7 sideways, so leave that much white around them.
- **Animation:** keep the one named `idle` that is in the mockup. It sways `Upper` and moves the eyes. Do not rename the parts it moves.
- **Materials:** keep the names in the mockup. `paint` is colored by vertex colors, and the others use the small pictures inside the file.
- **The portraits** are already in the game as `assets/buildings/field_office/field_office_<letter>_portrait.png`. Use them as they are. Don't paint new ones.

## The five fronts

Folder: `assets/buildings/field_office/`. Sizes are wide x high x deep.

| ID | File | Pri | Size | Triangles | Parts to name | Description | Status |
|---|---|---|---|---|---|---|---|
| F1 | `field_office_s_slim.glb` | A | 18.2 x 34.6 x 11.9 | 5,500 | `office`, `Upper`, `Fixed`, `Eye_L`, `Eye_R`, `sbfo_door_origin`, `sign_origin` | **Sellbot, a crooked burgundy tower.** A tall, slightly lopsided box, wider at the bottom. Two big gold brows and two gold bars below them cross in a large X between the eyes, held by a ribbed gold clasp. The whites are sharp, slanted shapes in dark gold frames. Three small crooked windows sit above the X. The roof is three flat burgundy and black slabs, each smaller than the one below and all tilted the same way, with pink edge strips and gold studs. Mover & Shaker's portrait leans in a gold frame across the front of the slabs. Side walls: his portrait again, pink pillars, a row of short gold bars under it, and three windows higher up. Shape: `preview_five.png`, first from the left, and `preview_street_ttc.png`, left | Needed |
| F2 | `field_office_m_slim.glb` | A | 18.2 x 34.9 x 12 | 5,500 | Same as F1 | **Cashbot, a green vault with a rounded top.** Green steel with rounded upper corners. Two big round whites nearly touch, each in a brass ring with studs, with brown and gold coin pupils. Two thick mint slabs, bolted at both ends, slant down to the middle as brows. A riveted brass arch frames the elevator from the ground to just behind the sign. Above the brows is a mint ledge with studs, then a rounded roof box with a brown grille on each side of Money Bags' brass-framed portrait. Side walls: his portrait below and a round brass vault wheel above. Shape: `preview_five.png`, second, and `preview_street_ttc.png`, right | Needed |
| F3 | `field_office_l_slim.glb` | A | 18.2 x 35.2 x 12 | 5,500 | Same as F1 | **Lawbot, a slate blue courthouse.** Straight walls with flat fluted columns at the front corners, along the upper sides and across the back. Two big twelve-sided whites in stone frames, with plain black pupils. Two light blue slab brows slant down to the middle. Above them is a navy beam with a row of small square blocks, then a wide triangular courthouse roof, light blue with a navy face. Legal Eagle's portrait hangs in a stone frame in the middle of the triangle, under its own little peaked cap. The elevator has plain stone trim. Side walls: his portrait between two fluted columns. Shape: `preview_five.png`, third, and `preview_street_dock.png`, left | Needed |
| F4 | `field_office_c_slim.glb` | A | 18.2 x 35 x 12 | 5,500 | Same as F1 | **Bossbot, a stack of heavy copper beams.** A dark brown face that gets slightly wider toward the top, with a copper post at each edge. The whites are sharp, angled shapes. Between them is a long copper wedge of a nose, narrow at the top and wide at the bottom. Two thick copper beams with bolts slant down to it as brows. The roof is three big riveted beams stacked crookedly: copper, dark brown, copper, each narrower than the one below. The Big Cheese's portrait leans across the front of them in a copper frame. Side walls: his portrait below and a crossed wooden brace above, with the same brace on the back. Shape: `preview_five.png`, fourth, and `preview_street_dock.png`, right | Needed |
| F5 | `field_office_p_slim.glb` | A | 18.2 x 34.7 x 11.9 | 5,500 | `office`, `Upper`, `Fixed`, `MechanicalEye`, `BlueprintReticle`, `sbfo_door_origin`, `sign_origin` | **Protobot, half built and half drawn.** The left half is finished gray steel plates with one real eye: a white, angled shape under a heavy dark steel brow. The right half is a blue drawing with a white grid. Its eye is only a white outline with a circle and a cross in it, and no brow. An orange toothed strip runs down the seam between them. The roof is a solid steel beam on the left and an open orange scaffold truss on the right, with two short lamp posts behind. Think Tank's portrait stands in an orange frame in the middle of the roof, like the other four offices' portraits. Don't put the big round gear badge from the full-size office up there. Hazard stripes run above the elevator, with steel trim on its left and orange on its right. Side walls: Think Tank's portrait on both, on steel plates on the left side and on blueprint with orange scaffolding on the right side. Shape: `preview_five.png`, fifth, and `preview_street_melody.png`, right | Needed |

The mockups use 3,126 (Sellbot), 4,956 (Cashbot), 2,868 (Lawbot), 2,582 (Bossbot) and 2,412 (Protobot) triangles, so there is room for rounder edges and better trim. Spend them on the face and roof first. The triangle counts in the rows are the most each one may use.

## How to check a front

1. Put it in an empty scene with `field_lift_<letter>.glb` at the same spot, and a Toon in front for scale.
2. Measure it standing still: 18.2 wide at most, and `Upper` 17.6 at most.
3. Play `idle`. Nothing may pass 9.1 to either side, no gap may open above the ledge, and the pupils must stay on the whites.
4. Walk around it, and look up from the ground beside it. There may be no holes and no missing walls.
5. Stand it beside the full-size office in the game's own light. It should look like the same office on a smaller lot.
