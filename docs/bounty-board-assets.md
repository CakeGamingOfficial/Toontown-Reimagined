# Bounty Board and Badge Shop: bill of materials

This is the art list for the Bounty Board's menu and its Badge Shop. Toons take Bounties on the game's mini-bosses and mega-bosses, earn Bounty Badges, and spend them on boss-themed clothes and accessories that nobody can buy anywhere else. It is a handoff for whoever makes the final art, with Meshy or by hand.

**Status on 30 December 2026:** every row is ready to start. The game code is being built now, with plain placeholders at the paths below. The placeholders are not on GitHub yet, so an empty path is fine: add your file there.

## Hand-off message for the artist's Claude Code

> You are making the final art for the Bounty Board in Project Toontown, a Godot 4.8 game. You have Meshy. Someone else is building the menu, the shop and the code, so your job is art only.
>
> **Start here**
> 1. Get the latest `experimental` branch, then read `Godot Project/project-toontown/AGENTS.md` and this whole file.
> 2. Read "Keep Toontown's art style" in `docs/field-office-assets.md`. All of it applies here too.
> 3. Look at the bosses. Their faces are in `assets/gui/quests/icons/bosses/`, their painted clothes in `assets/cogs/cloth/`, and `scenes/shticker/cog_gallery.gd` says what each one does.
>
> Every path in this file that starts with `assets/`, `scenes/` or `tools/` is inside `Godot Project/project-toontown/`.
>
> **Most important: keep Toontown's art style**
>
> Every piece has to look like it came with the original Toontown, and sit naturally beside everything else already in this game. If a row's description and the style ever pull apart, the style wins.
>
> - **Shapes:** simple, chunky and a little crooked. Easy to recognize from the outline alone, even on a small Toon far away.
> - **Painting:** flat, cheerful colors with soft shadows and highlights painted in by hand. No photo textures, grit or noise.
> - **Surfaces:** matte. No metallic, roughness or normal maps, no reflections and no glow. Metal, glass and ice are painted to look that way.
> - **Mood:** silly, never scary, gross or violent. These are trophies a proud Toon shows off. No weapons, ropes or anything grim.
> - **With Meshy:** ask for a low poly, hand-painted, early 2000s cartoon game prop. Then simplify the shape, repaint the picture and remove the shine.
> - **Check it on a Toon.** If it stands out as newer, shinier or more detailed than the game's own hats, redo it.
>
> **Work in this order**
> 1. The badge, P1. It shows up everywhere.
> 2. The mini-boss accessories, A1 to A12.
> 3. The mega-boss accessories, A13 to A17.
> 4. The clothing sets, C1 to C6.
> 5. The menu pictures, P2 and P3.
>
> **For each row**
> 1. Make it from the row's description and the rules for its kind below.
> 2. Save it at the exact folder and file name listed. If a placeholder is there, replace it.
> 3. Let the Godot editor import it, and open it beside the existing piece named in the rules to check its size and direction.
> 4. Change its row from **Needed** to **Final**, and commit the art, its `.import` file and this file together.
>
> **Please don't**
> - change any game code, scenes or `.json` files
> - rename files, or remake anything listed under "Reuse"
> - put writing, numbers or logos on anything
> - mark anything Final that looks out of place beside the game's own art
>
> **When you finish a batch,** report which rows are Final, anything you had to change and why, and anything in this list that was unclear. If a row can't be made as written, leave it as Needed and say so.

## How the handoff works

1. The game is built with a plain placeholder at every path here.
2. A finished piece replaces its placeholder by using **the same path and file name**. No code should need to change.
3. If a piece needs a different size or origin to look right, say so in the commit, so the fit can be changed to match.

**Priority:** **A** is needed for the board and shop to look finished. **B** can come later.

## Reuse: make nothing

| What | Existing file or maker |
|---|---|
| The eight Bounty Boards | `assets/bounty_boards/` |
| The chalk WANTED posters, with every boss's chalk portrait | Drawn by a tool from `assets/gui/quests/icons/bosses/` |
| Boost pictures on the screen | The gag, jellybean and department icons the game already has |
| Every cheesy effect, with the snowman and pumpkin heads | The original game's own art |

## Pictures

Folder: `assets/gui/bounty/`. Save them as `.png`.

| ID | File | Pri | Size | Description | Status |
|---|---|---|---|---|---|
| P1 | `badge.png` | A | 256 x 256, see-through background | **The Bounty Badge.** A chunky, polished brass sheriff's star with rounded points and a small ball on each tip. A Cog gear sits in the middle with a cream Toon paw print over it. It has to read clearly at 24 pixels, beside a number, and look different from the plain yellow stars of the Field Offices | Needed |
| P2 | `board_wood.png` | B | 512 x 512, repeats in every direction | **The menu's wooden frame.** Warm, honey-colored planks with painted grain and a few soft knots. Calm enough for white words on top | Needed |
| P3 | `board_slate.png` | B | 512 x 512, repeats in every direction | **The menu's chalkboard.** Dark green slate, close to (34, 78, 62), with faint wiped-off chalk smudges. Very low contrast, since chalk pictures and words go on top | Needed |

## Accessories

Folder: `assets/toons/accessories/bounty/`. Each is one `.glb` with one picture inside it, up to 512 x 512, and one joined model with no moving parts.

**Fit comes first.** The game already knows how to fit the original hats, glasses and backpacks on every species and body size. A new piece has to use the same origin, direction and scale as the original it replaces, or it will float or sink into the head. Do not follow the usual "front faces +Z" rule here:

| Kind | Start from, in `assets/toons/accessories/` | Rough size in that file's own units |
|---|---|---|
| Hat | `tt_m_chr_avt_acc_hat_minersHardhatWithLight.glb` | 5.4 x 5.4 x 1.8, with the brim at 0 |
| Glasses | `tt_m_chr_avt_acc_msk_goggles.glb` | 3.5 x 3.2 x 1.6 |
| Backpack | `tt_m_chr_avt_acc_pac_jetPack.glb` | 4 x 1.9 x 4.8 |

Load that file, build the new piece around it, then delete the original. Taller hats and wider backpacks are welcome, but keep the part that touches the Toon in the same place. Leave the eyes and mouth clear. Players see these from behind most of the time, so finish the back well.

**Mini-boss accessories, 10 Badges each**

| ID | File | Kind | Pri | Triangles | Boss and description | Status |
|---|---|---|---|---|---|---|
| A1 | `foreman_hat.glb` | Hat | A | 700 | **Factory Foreman.** His bright yellow hard hat with a short peak, three ridges along the top and one friendly dent | Needed |
| A2 | `supervisor_visor.glb` | Hat | A | 500 | **Mint Supervisor.** A green see-through-looking teller's visor on a dark band, with a gold coin on the front | Needed |
| A3 | `clerk_stamp.glb` | Backpack | A | 800 | **Office Clerk.** His giant rubber stamp, worn upside down on the back: a round wooden handle, a brass collar and a red rubber pad with a plain cross | Needed |
| A4 | `president_cap.glb` | Hat | A | 700 | **Club President.** His puffy tartan golf cap in orange, yellow and green, with a green band and a big red pompom | Needed |
| A5 | `warden_goggles.glb` | Glasses | A | 700 | **Lab Warden.** Round lab goggles with thick amber rims, pale mint glass and a dark rubber strap | Needed |
| A6 | `groundbreaker_beacon.glb` | Hat | A | 700 | **The Groundbreaker.** A yellow cap with a black and yellow striped band, a round orange beacon on top and two stubby exhaust pipes | Needed |
| A7 | `metronome_headset.glb` | Hat | A | 800 | **The Metronome.** His big padded headphones in purple and gold, with a small microphone on a bent arm | Needed |
| A8 | `critic_pen.glb` | Backpack | A | 800 | **The Critic.** His giant fountain pen, worn slanted across the back: dark blue barrel, gold bands and a broad gold nib pointing down | Needed |
| A9 | `auditor_specs.glb` | Glasses | A | 700 | **The Night Auditor.** Square orange spectacles with a yellow pencil tucked behind one side | Needed |
| A10 | `lawbot_wig.glb` | Hat | A | 1,000 | **The Abominable Lawbot.** A white, curly judge's wig frosted over, with chunky pale blue icicles along the bottom | Needed |
| A11 | `branch_nest.glb` | Hat | A | 1,000 | **The Branch Manager.** A messy twig nest with two crooked branches sticking out like antlers, a few green leaves and one yellow sticky note | Needed |
| A12 | `mastermind_cloud.glb` | Hat | A | 900 | **The Mastermind.** A small, puffy purple storm cloud that floats just over the head, with one fat yellow lightning bolt under it. Match `assets/buildings/boss/mastermind_cloud.glb` and `mastermind_bolt.glb` | Needed |

**Mega-boss accessories, 30 Badges each.** These are the best things in the shop. Make each one big, bold and easy to spot across a playground.

| ID | File | Kind | Pri | Triangles | Boss and description | Status |
|---|---|---|---|---|---|---|
| A13 | `vp_gear_wings.glb` | Backpack | A | 1,800 | **The V.P.** A pair of wide wings made of overlapping burgundy and brass gears, biggest at the shoulders, with a dab of cream pie on one | Needed |
| A14 | `cfo_crane.glb` | Backpack | A | 1,800 | **The C.F.O.** A little yellow crane on the back. Its arm reaches up over one shoulder and holds a round red magnet with a gold coin stuck to it | Needed |
| A15 | `cj_scales.glb` | Hat | A | 1,500 | **The Chief Justice.** A small navy and gold hat with a scale of justice standing on it. One pan is lower, weighed down by a cream pie | Needed |
| A16 | `ceo_dinner.glb` | Hat | A | 1,500 | **The C.E.O.** A silver serving tray worn as a hat. The domed lid is tipped open to show a golf ball sitting on lettuce | Needed |
| A17 | `crd_paint_tanks.glb` | Backpack | A | 1,800 | **The C.R.D.** Three round paint tanks in red, yellow and blue on a gray frame, with bent orange pipes and a big brass valve wheel | Needed |

## Clothes

Folder: `assets/toons/clothes/catalog/`. Each set is flat pictures that wrap around the Toon body. Use the same seams and edges as `sprocket_sell_shirt.png`, `sprocket_sell_sleeve.png`, `sprocket_sell_shorts.png` and `sprocket_sell_skirt.png` in the same folder. Shirts, shorts and skirts are 256 x 256 and sleeves are 128 x 128. The skirt pictures have the waist at the bottom.

Every set needs all four files: `<name>_shirt.png`, `<name>_sleeve.png`, `<name>_shorts.png` and `<name>_skirt.png`. Shirts and bottoms cost 15 Badges each. They have to look clearly different from the five Sprocket sets.

| ID | Name | Pri | Description | Status |
|---|---|---|---|---|
| C1 | `bounty_hunter` | A | **The Bounty Hunter set.** A tan western vest with a brass star over a red checked shirt, and blue jeans with a big belt buckle. The skirt is denim with a fringe | Needed |
| C2 | `bounty_vp` | B | **The V.P. set.** A deep burgundy jacket with wide lapels, tank tread stripes down the sleeves, and dark bottoms with a gear for a buckle | Needed |
| C3 | `bounty_cfo` | B | **The C.F.O. set.** A dark green jacket with gold pinstripes and a coin pocket watch, and black bottoms with a gold side stripe | Needed |
| C4 | `bounty_cj` | B | **The Chief Justice set.** A navy robe top with a gold sash and a tall white collar, and bottoms with a scale of justice near the hem | Needed |
| C5 | `bounty_ceo` | B | **The C.E.O. set.** A chocolate brown dinner jacket with satin lapels, a white napkin tucked in at the neck, and pressed brown bottoms | Needed |
| C6 | `bounty_crd` | B | **The C.R.D. set.** A white lab coat splashed with red, yellow and blue paint, and gray bottoms with orange patches | Needed |
