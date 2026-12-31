# Custom gloves: bill of materials

This is the art list for the custom gloves. Every Toon wears the same plain white gloves today. This list adds 50 new designs: 25 themed on the five Cog departments and 25 on Toon life. Players buy 30 of them in Clarabelle's Catalog and earn the other 20. It is a handoff for whoever paints the final art.

**Status on 31 December 2026:** every row is Final. All 105 pictures are at the paths below. The game doesn't use them yet.

## Hand-off message for the artist's Claude Code

> You are painting the custom gloves for Project Toontown, a Godot 4.8 game. Someone else is building the shops, the Wardrobe and the code, so your job is art only.
>
> **Start here**
> 1. Get the latest `experimental` branch, then read `Godot Project/project-toontown/AGENTS.md` and this whole file.
> 2. Read "Keep Toontown's art style" in `docs/field-office-assets.md`. All of it applies here too.
> 3. Open the pictures in `docs/glove-guide/`. They show which part of the picture lands on which part of the hand.
>
> Every path in this file that starts with `assets/`, `scenes/` or `tools/` is inside `Godot Project/project-toontown/`.
>
> **These are flat pictures, not models.** The game keeps its own hands, so don't make any glove models. You have Meshy, but it isn't needed here. At most, use it for ideas, then paint the glove yourself.
>
> **Most important: keep Toontown's art style**
>
> Every glove has to look like it came with the original Toontown. If a row's description and the style ever pull apart, the style wins.
>
> - **Think big.** On screen a glove is about the size of a thumb, and often smaller. Use a few bold shapes, thick lines and strong light and dark. If a detail is gone at 48 pixels, leave it out.
> - **Painting:** flat, cheerful colors with soft shadows, folds and highlights painted in by hand. No photo textures, grit or noise.
> - **Shine:** paint soft, hand-painted highlights, so metal, glass and satin already look right without any help. Don't paint realistic reflections. The game adds the moving shine, sparkle or glow on top.
> - **Mood:** silly, never scary, gross or violent.
> - **No writing.** No letters, numbers or brand logos on any glove. The five department emblems are the only signs allowed.
>
> **Send everything back as one package**
>
> Send all the finished gloves back through GitHub as soon as they are ready, as **one total package**: one commit pushed to `experimental`, with every picture, its `.import` file and this file. The whole list is only 105 small pictures, so it should fit. If it truly can't all go in one, use as few packages as possible, with the A rows first. Don't push row by row or batch by batch. Get the latest `experimental` again just before you push, and commit only your own files.
>
> **Work in this order**
> 1. **A small first batch, to try the style:** H28 Polka Dots, H1 Used Car Dealer and H3 Sellbot Emblem. Together they test two plain colors, painted metal and an emblem. Check them beside the classic glove, and fix the style before you paint more. Show the previews to the person you work for, but don't push these three on their own.
> 2. The other Catalog gloves for the Cog departments: H2, H6 to H8, H11 to H13, H16 to H18, and H21 to H23.
> 3. The other Toon gloves in the Catalog: H26 to H40.
> 4. The earned Toon gloves, H41 to H49, and the Badge Shop gloves: H5, H10, H15, H20 and H25.
> 5. The B rows: H4, H9, H14, H19, H24 and H50.
>
> **For each row**
> 1. Paint it from the row's description and the rules in "The files" below.
> 2. Save every file in the row at the exact folder and name listed. If a placeholder is there, replace it.
> 3. Check it with the preview in "How to check a glove", in the row's two colors and in two very different ones.
> 4. Let the Godot editor import it.
> 5. Change its row from **Needed** to **Final**, and keep it on your computer until the whole package is ready.
>
> **Please don't**
> - change any game code, scenes or `.json` files
> - change the classic white glove, or any picture or model in `assets/toons/parts/`
> - rename files or folders, or add files that aren't listed
> - change a design's name or materials
> - mark anything Final that looks out of place beside the game's own art
>
> **When you send the package,** report which rows are Final, any color or effect you would change and why, what you chose for the emblem gloves, and anything in this list that was unclear. Send the preview pictures with the report, but don't commit them. If a row can't be made as written, leave it as Needed, send the rest and say so.

## How the handoff works

1. Nothing is at these paths yet. Later, the game gets a plain placeholder at every path here, with the same names.
2. A finished picture replaces its placeholder by using **the same path and file name**. No code should need to change.
3. **A finished picture always wins.** If yours is there first, no placeholder is put over it, so you can start before the game is ready.

**Priority:** **A** is needed when gloves first open. **B** can come later: the five pairs sold for Sprockets, and Toon Hall Hero, which nobody can earn yet.

## How the picture wraps around the hand

All six Toon bodies share one glove layout, so one picture fits every Toon. The classic glove, `assets/toons/parts/hd/torso_ld_1.png`, is 128 x 256. The new ones are 256 x 512, twice as sharp, with the same layout.

| Guide in `docs/glove-guide/` | What it is |
|---|---|
| `glove_guide.png` | The layout with every part labeled, and the emblem boxes. 512 x 1024, twice the size of the finished picture |
| `glove_outline.png` | Only the outlines, with a see-through background. Shrink it to half size, put it on a top layer while you paint, and hide it before you save. To select the glove itself, fill the see-through areas outside the outline from every side, then take the opposite |
| `glove_parts.png` | The same colored parts, seen on both hands |
| `preview.py` | Shows your glove on the game's own hands. See "How to check a glove" |

Where things are in the finished 256 x 512 picture, measured from the top left:

| Part | Palm side | Back of the hand |
|---|---|---|
| Whole half | Top half, y 0 to 255 | Bottom half, y 256 to 511 |
| Cuff | x 0 to 32, y 110 to 237 | x 0 to 32, y 375 to 500 |
| Thumb | x 62 to 133, y 0 to 112 | x 66 to 135, y 263 to 368 |
| Hand | x 31 to 120, y 63 to 246 | x 32 to 120, y 329 to 511 |
| Fingers | x 120 to 255, y 82 to 246 | x 120 to 255, y 347 to 511 |

- **The hand is a mitten.** The fingers are one shape with a separate thumb. The classic glove hints at fingers with three short dark lines on the back, at x 88 to 152, y 408 to 472. Paint three lines, ridges or seams there where they suit the design, or leave them out. The back emblem covers that place, so on emblem gloves start them past x 170.
- **Cuff left, fingertips right.** The cuff opens at the left edge, and the fingertips end at the right edge.
- **The cuff is small.** It is only about a tenth of the glove's length, and it tilts away, so give it one bold idea. Big ones, like a ruffle or a fringe, can run onto the hand, to about x 45. On short Toons the cuff sticks out in front of the lower palm, so keep the palm's main picture in the middle, about where the palm emblem box is.
- **The two halves meet at the edges.** The top edge of the palm joins the top edge of the back, on the thumb side. The bottom edges join on the little finger side. A stripe drawn straight up and down at the same x in both halves runs all the way around the hand.
- **The back is stretched.** Things there come out about 1.3 times as long, from cuff to fingertips, as they are painted. To get a round dot, paint it about three quarters as wide as it is tall. On the palm, circles stay close to round.
- **Both hands use the same picture, mirrored.** Everything except the emblem has to look right either way around.
- **Which way is up:** on the back, the top of a picture points to the cuff. On the palm, it points to the fingertips. That goes for every face, flag, flower and heart, not only the emblems.
- **Fill the whole picture, right to every edge.** From far away, the game uses very simple hands that also show the space outside the outlines. Carry each color at least 8 pixels past its outline, then fill the rest with the plain main color: pure white in `paint.png` and full red in `mask.png`, with no shadows or patterns.
- **Keep one spot plain.** At x 213 to 242, y 259 to 316, keep that same pure white and full red. Blue can lie over it if the effect covers the whole main color. From far away, that spot is all that shows on tall Toons in shorts.

## The files

Each design has its own folder, `assets/toons/gloves/<folder>/`. Save everything as `.png` at 256 x 512. Leave the import settings the way Godot makes them.

**`paint.png`: the painted glove.** No see-through parts.
- Paint the parts a player can recolor in **light grays**. The game multiplies them by the color, so pure white gives exactly that color and darker grays give its shadows. Keep most of it between 200 and 255, with folds down to about 130.
- **The game has no lights,** so the paint has to make the hand look round. Let the gray fade to a soft shadow of about 130 to 170 in the last 10 pixels before the outline, on both halves, as the classic glove does.
- The classic palm is much darker than its back. Make yours only a step darker, so its pattern doesn't get lost.
- Paint the parts with a fixed color in that color. The rows call these "always": always red, always brass.

**`mask.png`: which part is which.** Plain red, green and blue, with no see-through parts.

| Channel | Full (255) means | Black means |
|---|---|---|
| Red | This part takes the **main color** | It doesn't |
| Green | This part takes the **trim color** | It doesn't |
| Blue | The row's **effect** goes here | No effect here |

- Never put red and green on the same spot. A part with neither keeps the colors you painted.
- Blue can lie over red, green or a fixed color. So shiny main color parts are magenta, and shiny trim is cyan.
- Use full, flat values, and soften only the last pixel at an edge.
- Every glove needs a clear area of main color and one of trim color, so both of a player's choices can be seen.
- Rows with no effect have no blue at all.

**`emblem.png`: only for the five emblem gloves.** The same size and layout, see-through everywhere except the emblem.

| Box | Place | Which way up |
|---|---|---|
| Palm | x 80 to 175, y 118 to 213 | The top of the emblem points right, to the fingertips |
| Back | x 90 to 163, y 384 to 479 | The top of the emblem points left, to the cuff |

- That way the back is upright while a Toon stands with its arms down, and the palm is upright when it waves.
- Turn the emblem, but never mirror it. Painted like that, the back reads right on the right hand and the palm on the left hand. The game turns the other two, inside the same boxes, so nothing may stick out of a box.
- The back box is narrower because of the stretch. Squeeze the emblem to fill it.
- Paint the glove under the emblem too, and don't paint the emblem into `paint.png`. The emblem keeps its own colors.

**Effects.** The game adds these while it runs. A glove has one at most, and only where the mask is blue.

| Effect | Used for |
|---|---|
| None | Cotton, wool, fur, paper, leather, plain rubber |
| Shine | Metal, satin, glass, polish. A highlight that moves as the Toon does |
| Sparkle | Glitter and scales. Small twinkles |
| Glow | Circuit Breaker only. The lit parts stay bright |

## Default colors

These are the Toon colors from `scenes/toons/toon_style.gd`, by the names the original game gave them. They are only what a new pair starts with. Players can pick any color for either part, so check that a design still works in others.

| Color | Red, green, blue | Color | Red, green, blue |
|---|---|---|---|
| White | 255, 255, 255 | Peach | 247, 176, 178 |
| Bright Red | 238, 68, 72 | Maroon | 181, 60, 112 |
| Brown | 163, 91, 69 | Tan | 254, 177, 130 |
| Coral | 212, 128, 76 | Orange | 253, 123, 43 |
| Yellow | 254, 229, 82 | Cream | 254, 244, 152 |
| Lime | 140, 210, 83 | Sea Green | 62, 189, 131 |
| Light Blue | 111, 231, 213 | Aqua | 89, 209, 243 |
| Blue | 49, 143, 197 | Royal Blue | 73, 84, 185 |
| Purple | 139, 72, 191 | Pink | 229, 157, 231 |
| Plum | 178, 178, 204 | Black | 76, 76, 89 |

Toon "Black" is a dark gray and "Plum" is a pale silver, which makes it the color for steel and chrome. Each Cog pair starts with its department's color as its main or trim color. The Big Cheese is the one exception, because it has to be yellow cheese in red wax.

## Cog gloves

In each table, the first three are sold in the Catalog, the fourth is sold for Sprockets by that department's Ranger, and the fifth is sold for Bounty Badges.

**Sellbot:** burgundy and chrome, like a loud used car lot.

| ID | Design | Folder and files | Pri | Materials | Main color | Trim color | Effect | Description | Status |
|---|---|---|---|---|---|---|---|---|---|
| H1 | **Used Car Dealer** | `used_car_dealer/` `paint.png`, `mask.png` | A | shiny plastic, chrome cuffs | Maroon (181, 60, 112): the plastic | Plum (178, 178, 204): the chrome | Shine: all of it | **Back:** puffy, smooth plastic like the hood of a loud used car, with one fat wavy highlight and three deep grooves for fingers. **Palm:** the same plastic a shade darker, with a raised seam around it. **Cuff:** a big chrome bumper ring, painted as wide light and dark bands | Final |
| H2 | **Cold Caller** | `cold_caller/` `paint.png`, `mask.png` | A | ribbed rubber, phone cord trim | Maroon (181, 60, 112): the rubber | Black (76, 76, 89): the phone cord | None | **Back:** thick rubber with chunky ribs running all the way around the hand. **Palm:** the same ribs, flatter and darker, with one plain round pad in the middle. **Cuff:** a curly old phone cord wound around it in fat loops, with one loose curl reaching up the back | Final |
| H3 | **Sellbot Emblem** | `sellbot_emblem/` `paint.png`, `mask.png`, `emblem.png` | A | smooth leather, chrome | Maroon (181, 60, 112): the leather | Plum (178, 178, 204): the chrome | Shine: chrome | **Back and palm:** smooth leather with a chrome ring and rivets around the emblem, and two chrome arrows at the fingertips. **Cuff:** a chrome bumper ring | Final |
| H4 | **Showroom Shine** | `showroom_shine/` `paint.png`, `mask.png` | B | car paint, chrome, tire-tread palms | Maroon (181, 60, 112): the car paint | Plum (178, 178, 204): the chrome | Shine: car paint and chrome | **Back:** deep, polished car paint with a chrome swoosh like a tail fin sweeping from the cuff to the fingertips, and two round headlight knuckles. **Palm:** black rubber tire tread in big zigzag blocks, always black. **Cuff:** a chrome wheel rim with thick spokes | Final |
| H5 | **V.P. Treads** | `vp_treads/` `paint.png`, `mask.png` | A | steel gears, rubber tank treads | Maroon (181, 60, 112): the painted steel | Plum (178, 178, 204): the bare steel gears | Shine: all the steel | **Back:** a painted steel plate with one huge gear and a smaller one locked into it, and a few fat rivets. **Palm:** heavy black rubber tank treads, in wide blocks right across the hand, always black. **Cuff:** a ring of short, thick gear teeth | Final |

**Cashbot:** bank green and gold.

| ID | Design | Folder and files | Pri | Materials | Main color | Trim color | Effect | Description | Status |
|---|---|---|---|---|---|---|---|---|---|
| H6 | **Pinstripe Banker** | `pinstripe_banker/` `paint.png`, `mask.png` | A | wool, gold thread | Sea Green (62, 189, 131): the wool | Yellow (254, 229, 82): the gold thread | Shine: gold thread | **Back:** soft banker's wool with five thick gold stripes from the cuff to the fingertips. **Palm:** plain wool, a shade darker, with a gold seam around the edge. **Cuff:** a neat turned-up suit cuff with a gold edge and one big blank gold button | Final |
| H7 | **Penny Pincher** | `penny_pincher/` `paint.png`, `mask.png` | A | copper, leather | Sea Green (62, 189, 131): the leather | Coral (212, 128, 76): the copper | Shine: copper | **Back:** smooth leather with one giant blank copper penny in the middle, with a thick raised rim. **Palm:** leather with a copper pad on the thumb and fingertips, ready to pinch. **Cuff:** leather, laced with a row of small copper coins | Final |
| H8 | **Cashbot Emblem** | `cashbot_emblem/` `paint.png`, `mask.png`, `emblem.png` | A | leather, gold coins | Sea Green (62, 189, 131): the leather | Yellow (254, 229, 82): the gold | Shine: gold | **Back and palm:** leather with a gold ring around the emblem, notched like the edge of a coin, and rows of blank gold coins at the fingertips. **Cuff:** a fat gold band | Final |
| H9 | **Vault Door** | `vault_door/` `paint.png`, `mask.png` | B | brushed steel, brass bolts | Sea Green (62, 189, 131): the brushed steel | Yellow (254, 229, 82): the brass bolts and wheel | Shine: steel and brass | **Back:** a round steel vault door with a chunky, three-spoked brass wheel on it, and big brass bolts around the rim. **Palm:** plain steel plates with soft brush strokes and a bolt in each corner. **Cuff:** a thick steel ring with sliding brass bolts | Final |
| H10 | **C.F.O. Bullion** | `cfo_bullion/` `paint.png`, `mask.png` | A | polished gold, velvet | Yellow (254, 229, 82): the gold | Sea Green (62, 189, 131): the velvet | Shine: gold | **Back:** fat gold bars stacked like bricks from the knuckles to the fingertips, each with a sloped edge and one bright highlight. **Palm:** plush, dark velvet, like the inside of a jewel box, with a gold border. **Cuff:** a puffy velvet roll between two gold rings | Final |

**Lawbot:** courtroom blue, with paper, gold and red tape.

| ID | Design | Folder and files | Pri | Materials | Main color | Trim color | Effect | Description | Status |
|---|---|---|---|---|---|---|---|---|---|
| H11 | **Fine Print** | `fine_print/` `paint.png`, `mask.png` | A | parchment, ink | Cream (254, 244, 152): the parchment | Blue (49, 143, 197): the ink | None | **Back:** old parchment with rows of wavy ink squiggles, getting smaller toward the fingertips. They must never form a letter or a number. **Palm:** plain parchment with soft folds and one big ink blot. **Cuff:** torn, curled paper with a bold ink line around it | Final |
| H12 | **Red Tape** | `red_tape/` `paint.png`, `mask.png` | A | cotton wrapped in satin ribbon | Blue (49, 143, 197): the cotton | Bright Red (238, 68, 72): the ribbon | Shine: ribbon | **Back:** plain cotton tangled up in wide, shiny ribbon that crosses over itself, with a floppy bow in the middle. **Palm:** the same ribbon, crossing once in the middle. **Cuff:** wound with ribbon, with two loose ends hanging down | Final |
| H13 | **Lawbot Emblem** | `lawbot_emblem/` `paint.png`, `mask.png`, `emblem.png` | A | leather, silver | Blue (49, 143, 197): the leather | Plum (178, 178, 204): the silver | Shine: silver | **Back and palm:** leather with a scalloped silver seal around the emblem, and grooves like a courtroom column at the fingertips. **Cuff:** a silver band with a wide leather stripe | Final |
| H14 | **Legal Eagle** | `legal_eagle/` `paint.png`, `mask.png` | B | feathers, leather | Blue (49, 143, 197): the feathers | Tan (254, 177, 130): the leather | None | **Back:** three rows of big, rounded feathers that overlap like roof tiles and point to the fingertips. **Palm:** wrinkly eagle-foot leather with three chunky pads. **Cuff:** a ruff of long, fluffy feathers tied with a leather cord | Final |
| H15 | **Scales of Justice** | `scales_of_justice/` `paint.png`, `mask.png` | A | marble, gold | Blue (49, 143, 197): the marble | Yellow (254, 229, 82): the gold | Shine: marble and gold | **Back:** smooth marble with a few bold, pale veins, and a big gold scale of justice with two level pans. **Palm:** plain marble with a gold line around it. **Cuff:** the top of a marble column, with fat grooves and a gold band | Final |

**Bossbot:** country club brown and cream.

| ID | Design | Folder and files | Pri | Materials | Main color | Trim color | Effect | Description | Status |
|---|---|---|---|---|---|---|---|---|---|
| H16 | **Tee Time** | `tee_time/` `paint.png`, `mask.png` | A | white leather, mesh | White (255, 255, 255): the leather | Brown (163, 91, 69): the mesh and piping | None | **Back:** a crisp golf glove in white leather, with a wide panel of round-holed mesh over the fingers and a big strap flap. **Palm:** soft leather with three deep creases. **Cuff:** a stretchy band with colored piping, and a blank round snap | Final |
| H17 | **Argyle Executive** | `argyle_executive/` `paint.png`, `mask.png` | A | knitted wool, suede | Brown (163, 91, 69): the wool and suede | Cream (254, 244, 152): the argyle diamonds | None | **Back:** chunky knitted wool with three big argyle diamonds in a row, crossed by thick dashed lines. **Palm:** plain, soft suede, a shade darker, with a stitched edge. **Cuff:** thick knitted ribs with one stripe | Final |
| H18 | **Bossbot Emblem** | `bossbot_emblem/` `paint.png`, `mask.png`, `emblem.png` | A | leather, stitched patch | Brown (163, 91, 69): the leather | Tan (254, 177, 130): the patch and stripes | None | **Back and palm:** leather with a stitched round patch around the emblem, and slanted club tie stripes at the fingertips. **Cuff:** two stripes | Final |
| H19 | **The Big Cheese** | `the_big_cheese/` `paint.png`, `mask.png` | B | cheese, red wax rind | Yellow (254, 229, 82): the cheese | Bright Red (238, 68, 72): the wax rind | Shine: wax rind | **Back:** smooth yellow cheese with five or six big round holes, shaded inside. **Palm:** cheese with two larger holes and a small bite out of one edge. **Cuff:** a thick, glossy wax rind, peeled back at one spot in a curl. The same rind runs along the edge of the hand | Final |
| H20 | **C.E.O. Black Tie** | `ceo_black_tie/` `paint.png`, `mask.png` | A | silk, silver cufflinks | Black (76, 76, 89): the silk | Brown (163, 91, 69): the satin band and bow | Shine: silk, satin and cufflinks | **Back:** smooth black silk with a big, floppy satin bow tie across the middle. **Palm:** plain silk with one soft fold. **Cuff:** a crisp white shirt cuff, always white, with a satin band and one large round silver cufflink, always silver | Final |

**Protobot:** half finished: safety orange and blueprint blue.

| ID | Design | Folder and files | Pri | Materials | Main color | Trim color | Effect | Description | Status |
|---|---|---|---|---|---|---|---|---|---|
| H21 | **Lab Safety** | `lab_safety/` `paint.png`, `mask.png` | A | thick rubber | Orange (253, 123, 43): the rubber | Royal Blue (73, 84, 185): the grips and rim | None | **Back:** thick, clumsy lab rubber with three fat finger ridges and a plain round patch. **Palm:** rows of big raised grip dots. **Cuff:** a wide rolled rubber rim, as chunky as a tire | Final |
| H22 | **Blueprint** | `blueprint/` `paint.png`, `mask.png` | A | drafting paper, white ink | Royal Blue (73, 84, 185): the paper | White (255, 255, 255): the ink | None | **Back:** drafting paper with a wide, faint grid and a big gear, half solid lines and half dashes. **Palm:** the grid, with a plain drawing of a wrench and a few arrows. **Cuff:** a curled paper edge with a thick ink line, held by a pin. No words, numbers or measurements | Final |
| H23 | **Protobot Emblem** | `protobot_emblem/` `paint.png`, `mask.png`, `emblem.png` | A | thick rubber | Orange (253, 123, 43): the rubber | Royal Blue (73, 84, 185): the ring and stripes | None | **Back and palm:** thick rubber with a ring around the emblem that is half solid line and half dashes, and a safety stripe band at the fingertips. **Cuff:** the same safety stripes | Final |
| H24 | **Circuit Breaker** | `circuit_breaker/` `paint.png`, `mask.png` | B | circuit board, copper, glowing lights | Royal Blue (73, 84, 185): the circuit board | Coral (212, 128, 76): the copper lines | Glow: the lights and two of the copper lines | **Back:** a circuit board with one square chip in the middle, thick copper lines running from it to the fingertips, and four round amber lights, always amber. **Palm:** wide copper lines meeting at one big light. **Cuff:** a row of copper plugs, like the edge of a game cartridge | Final |
| H25 | **C.R.D. Spill** | `crd_spill/` `paint.png`, `mask.png` | A | glass, wet paint | Royal Blue (73, 84, 185): the glass | Orange (253, 123, 43): the biggest spill | Shine: glass and wet paint | **Back:** pale, see-through-looking glass like a lab beaker, with wet paint running from the cuff in fat drips. The largest is the trim color, and two smaller ones are always red and yellow. **Palm:** glass with one big paint splat. **Cuff:** a thick glass lip with paint pooling on it | Final |

## Emblem gloves

Each department has one pair with its emblem on both the palm and the back of the hand. **Everything else is up to you:** the materials, the colors, the pattern, the cuff and the effect. Only these are fixed: the emblem, its two boxes and the rules for the files. The two colors in the rows above are only a suggestion. If you change them or pick an effect, write it in the row.

Use the emblems the game already has, in `assets/gui/cogs/`. Each is a round 240 x 240 picture with a see-through background. Don't redraw or recolor them.

| ID | Glove | Emblem | What it looks like |
|---|---|---|---|
| H3 | Sellbot Emblem | `SalesIcon.png` | Burgundy, with steel bars that climb like a chart |
| H8 | Cashbot Emblem | `MoneyIcon.png` | Green, with a riveted steel dollar sign |
| H13 | Lawbot Emblem | `LegalIcon.png` | Blue, with a steel gavel |
| H18 | Bossbot Emblem | `CorpIcon.png` | Tan, with a striped steel necktie |
| H23 | Protobot Emblem | `ProtoIcon.png` | Blueprint blue, with a gear that is half drawn |

Give the emblem a calm, contrasting place to sit, since its background is close to its department's own color. This makes a first `emblem.png` that is already turned, squeezed and in the right places:

```
python docs/glove-guide/preview.py --emblem "Godot Project/project-toontown/assets/gui/cogs/SalesIcon.png" "Godot Project/project-toontown/assets/toons/gloves/sellbot_emblem/emblem.png"
```

## Toon gloves in the Catalog

| ID | Design | Folder and files | Pri | Materials | Main color | Trim color | Effect | Description | Status |
|---|---|---|---|---|---|---|---|---|---|
| H26 | **Two-Tone** | `two_tone/` `paint.png`, `mask.png` | A | Cotton | Aqua (89, 209, 243): the finger half | Orange (253, 123, 43): the hand half and the thumb | None | **Back:** two bold blocks of soft cotton that meet in one straight stitched line across the middle of the hand, at about 120 pixels from the left. The thumb stays with the hand half. **Palm:** the same two blocks, meeting at the same line. **Cuff:** a plain, fat cotton roll in the finger color | Final |
| H27 | **Candy Stripes** | `candy_stripes/` `paint.png`, `mask.png` | A | Satin | Bright Red (238, 68, 72): every other stripe | White (255, 255, 255): the stripes between | Shine: all of it | **Back:** wide, glossy candy cane stripes running right around the hand. **Palm:** the same stripes, meeting the ones on the back at the edges. **Cuff:** a smooth satin roll in the main color with a tiny bow | Final |
| H28 | **Polka Dots** | `polka_dots/` `paint.png`, `mask.png` | A | Cotton, felt | Purple (139, 72, 191): the cotton | Yellow (254, 229, 82): the dots | None | **Back:** plain cotton with about seven big felt dots, each a little uneven, with a soft shadow under one side. **Palm:** four larger dots. **Cuff:** a cotton roll in the dot color | Final |
| H29 | **Sweethearts** | `sweethearts/` `paint.png`, `mask.png` | A | Felt, lace | Pink (229, 157, 231): the felt | Bright Red (238, 68, 72): the hearts | None | **Back:** soft felt with one big stitched heart and a small one on each side. **Palm:** one large heart. **Cuff:** a frilly ruffle of white lace with big round holes, always white | Final |
| H30 | **Fuzzy Paws** | `fuzzy_paws/` `paint.png`, `mask.png` | A | Plush fur | Tan (254, 177, 130): the fur | Peach (247, 176, 178): the paw pads | None | **Back:** fluffy plush in big, soft tufts that all point to the fingertips. **Palm:** a paw, with one large rounded pad and four toe beans in smooth pink plush. **Cuff:** an extra shaggy ring of fur | Final |
| H31 | **Patchwork** | `patchwork/` `paint.png`, `mask.png` | A | Denim, mixed scraps | Blue (49, 143, 197): the denim | Cream (254, 244, 152): the big stitches | None | **Back:** worn denim with four large patches held on by thick, crooked stitches. The patches are always red checks, yellow dots, green stripes and plain orange. **Palm:** denim with one big square patch. **Cuff:** a turned-up jeans hem with a double row of stitches | Final |
| H32 | **Work Gloves** | `work_gloves/` `paint.png`, `mask.png` | A | Suede, canvas | Cream (254, 244, 152): the canvas | Coral (212, 128, 76): the suede | None | **Back:** sturdy canvas with three thick, sewn lines, and suede over the fingertips. **Palm:** one big suede patch with a stitched edge and a soft worn spot. **Cuff:** a wide, stiff canvas band with a suede stripe | Final |
| H33 | **Winter Mittens** | `winter_mittens/` `paint.png`, `mask.png` | A | Knitted wool, fleece | Royal Blue (73, 84, 185): the knitted wool | White (255, 255, 255): the snowflake and fleece | None | **Back:** fat knitted stitches with one large, simple snowflake. **Palm:** plain knitting in wide rows. **Cuff:** a thick, puffy roll of fleece | Final |
| H34 | **Rubber Duckies** | `rubber_duckies/` `paint.png`, `mask.png` | A | Squeaky rubber | Yellow (254, 229, 82): the duck | Orange (253, 123, 43): the bill | None | Each hand is a bath duck. **Back:** smooth, round rubber with two big black and white eyes, always those colors, and a wide bill covering the fingertips. **Palm:** a plain rubber belly with a small round squeaker hole, and the underside of the bill. **Cuff:** a ring of short rubber tail feathers | Final |
| H35 | **Oven Mitts** | `oven_mitts/` `paint.png`, `mask.png` | A | Quilted cotton | Bright Red (238, 68, 72): the quilting | Cream (254, 244, 152): the pad and binding | None | **Back:** puffy cotton quilted into large diamonds, with a soft dimple where the lines cross. **Palm:** a big, thick heat pad with its own wide quilting. **Cuff:** a fat cloth binding with a hanging loop on one side | Final |
| H36 | **Cowpoke** | `cowpoke/` `paint.png`, `mask.png` | A | Fringed leather | Brown (163, 91, 69): the leather | Tan (254, 177, 130): the fringe and lacing | None | **Back:** tough leather with a big brass star, always brass, and thick crossed lacing under it. **Palm:** smooth leather with one curved stitched line. **Cuff:** wide, with a row of long, chunky fringe that hangs over the back of the hand | Final |
| H37 | **Night at the Opera** | `night_at_the_opera/` `paint.png`, `mask.png` | A | Velvet, satin | Maroon (181, 60, 112): the velvet | Cream (254, 244, 152): the satin | Shine: satin | **Back:** deep, plush velvet with three long satin pleats from the cuff to the fingers. **Palm:** plain velvet with a soft, lighter brush mark. **Cuff:** a wide satin band with three large pearl buttons, always pearl | Final |
| H38 | **Rain or Shine** | `rain_or_shine/` `paint.png`, `mask.png` | A | Clear vinyl, cotton lining | Light Blue (111, 231, 213): the cotton lining | Yellow (254, 229, 82): the sun and piping | Shine: the vinyl, all over | **Back:** clear raincoat vinyl over soft cotton, shown by a few wide, pale highlights, with five fat raindrops, always pale blue. **Palm:** a big, simple sun with short, thick rays. **Cuff:** a folded vinyl hem with colored piping and one round snap | Final |
| H39 | **Jellybean** | `jellybean/` `paint.png`, `mask.png` | A | Shiny jelly | Pink (229, 157, 231): the jelly | Aqua (89, 209, 243): the biggest beans | Shine: all of it | **Back:** wobbly, shiny jelly with four plump jellybeans floating in it. Two are the trim color, one is always yellow and one always red. **Palm:** one giant bean across the hand. **Cuff:** a ring of beans packed side by side, in the trim color | Final |
| H40 | **Cream Pie** | `cream_pie/` `paint.png`, `mask.png` | A | Pie crust, whipped cream | White (255, 255, 255): the whipped cream | Tan (254, 177, 130): the crust | None | **Back:** big, soft swirls of whipped cream with one fat cherry on top, always red. **Palm:** a woven pie crust, with dark cherry filling showing in the gaps, always red. **Cuff:** a thick crust edge, pressed into waves, with a blob of cream dripping over it | Final |

## Earned Toon gloves

These are prizes, so make them the ones everybody wants.

| ID | Design | Folder and files | Pri | Materials | Main color | Trim color | Effect | Description | Status |
|---|---|---|---|---|---|---|---|---|---|
| H41 | **Golden Gags** | `golden_gags/` `paint.png`, `mask.png` | A | Polished gold, whipped cream | Yellow (254, 229, 82): the gold | White (255, 255, 255): the whipped cream | Shine: gold | **Back:** polished gold with three famous gags raised out of it: a cream pie, a squirting flower and a horn. Keep each to a simple, bold shape. **Palm:** smooth gold with one big splat of whipped cream. **Cuff:** a gold pie tin rim, piled with cream swirls | Final |
| H42 | **Fish Scales** | `fish_scales/` `paint.png`, `mask.png` | A | Shimmering scales, rope | Aqua (89, 209, 243): the scales | Tan (254, 177, 130): the rope | Sparkle: scales | **Back:** rows of large, round fish scales, each lighter at its edge, that overlap toward the fingertips. **Palm:** smaller, paler scales, like a fish's belly. **Cuff:** a thick, twisted rope tied in a big knot | Final |
| H43 | **Hole in One** | `hole_in_one/` `paint.png`, `mask.png` | A | Dimpled rubber, mesh | White (255, 255, 255): the golf ball rubber | Lime (140, 210, 83): the mesh and the grass | None | **Back:** golf ball rubber covered in big round dimples, with a small patch of grass and a red flag, always red, standing in its hole. **Palm:** wide mesh with round holes. **Cuff:** a ring of chunky grass blades | Final |
| H44 | **Checkered Flag** | `checkered_flag/` `paint.png`, `mask.png` | A | Racing leather, carbon fiber | White (255, 255, 255): the light checks | Bright Red (238, 68, 72): the thumb, stripe and cuff | Shine: carbon fiber | **Back:** racing leather in a bold flag pattern of large squares. The dark squares are always black. One wide stripe crosses the knuckles. **Palm:** a dark carbon fiber weave in big slanted squares, always dark gray. **Cuff:** a padded racing strap with a plain square buckle | Final |
| H45 | **Green Thumb** | `green_thumb/` `paint.png`, `mask.png` | A | Leaves, moss, petals | Lime (140, 210, 83): the leaves | Pink (229, 157, 231): the petals | None | **Back:** big, overlapping leaves with one thick vein each, and one large flower with five round petals and a yellow middle, always yellow. **Palm:** soft moss in puffy clumps, always mossy green, with two fallen petals. **Cuff:** a ring of petals. The whole thumb is the same moss, so it is green in every color | Final |
| H46 | **World Traveler** | `world_traveler/` `paint.png`, `mask.png` | A | Old maps, leather straps | Cream (254, 244, 152): the map paper | Brown (163, 91, 69): the straps | None | **Back:** an old folded map with simple islands in soft blue sea, always blue, and one dotted red trail, always red. **Palm:** plain map paper with crossed fold lines and a big compass star with no letters. **Cuff:** two leather straps with chunky brass buckles, always brass | Final |
| H47 | **Laugh Riot** | `laugh_riot/` `paint.png`, `mask.png` | A | Confetti, glitter | Purple (139, 72, 191): the background | Yellow (254, 229, 82): the grin and streamers | Sparkle: the background | **Back:** glittery cloth with one huge, open, laughing grin, and big confetti squares and dots around it. The confetti is always red, blue, green and white. **Palm:** a burst of confetti from the middle. **Cuff:** curly paper streamers | Final |
| H48 | **Cog Crusher** | `cog_crusher/` `paint.png`, `mask.png` | A | Scrap metal, bolts, tape | Plum (178, 178, 204): the scrap metal | Orange (253, 123, 43): the tape | Shine: scrap metal | **Back:** three dented metal plates that don't quite line up, held with big bolts and one bent Cog gear. The bolts are always dark gray. **Palm:** one flattened plate with two crossed strips of tape. **Cuff:** wrapped around and around in wide tape, with a torn end sticking out | Final |
| H49 | **Daily Doer** | `daily_doer/` `paint.png`, `mask.png` | A | Quilted cotton, gold stars | Blue (49, 143, 197): the quilted cotton | Yellow (254, 229, 82): the stars | Shine: stars | **Back:** cotton quilted into big, even squares like the days on a calendar, with a fat gold star in four of them. **Palm:** the same quilting with one giant star. **Cuff:** a plain padded roll with a gold stitched line | Final |
| H50 | **Toon Hall Hero** | `toon_hall_hero/` `paint.png`, `mask.png` | B | Velvet, gold braid | Royal Blue (73, 84, 185): the velvet | Yellow (254, 229, 82): the gold braid | Shine: gold braid | **Back:** rich velvet with three rows of thick gold braid, each ending in a loop and a round button, like a parade uniform. **Palm:** plain velvet with one gold braid border. **Cuff:** a wide, stiff band with two gold stripes and short, chunky tassels | Final |

**How players earn them,** in case it helps with the mood:

| ID | Design | How to earn it |
|---|---|---|
| H41 | Golden Gags | Fill up every gag track |
| H42 | Fish Scales | Catch every kind of fish |
| H43 | Hole in One | Win every golf trophy |
| H44 | Checkered Flag | Win 10 racing trophies |
| H45 | Green Thumb | Win the Master Gardener trophy |
| H46 | World Traveler | Visit every playground |
| H47 | Laugh Riot | Reach the most Laff a Toon can have |
| H48 | Cog Crusher | Finish your whole Cog Gallery |
| H49 | Daily Doer | Finish 50 Daily and 10 Weekly ToonTasks |
| H50 | Toon Hall Hero | Finish the main story |

## How to check a glove

You don't need the game's code, or even Godot. You need Python 3 with Pillow (`pip install pillow`). Run this from the top folder of the repo, and save the picture somewhere outside it:

```
python docs/glove-guide/preview.py "Godot Project/project-toontown/assets/toons/gloves/polka_dots" ../polka_dots.png --main 139,72,191 --trim 254,229,82
```

It first says what is wrong with the files, if anything: a wrong size, a missing file or color, red on top of green, paint outside the emblem boxes, or a far-away spot that isn't plain. Then it draws the glove in those two colors on the real right and left hands, palm and back, with a tiny copy of each at about game size. Add `--all-bodies` to see all six Toon bodies.

It doesn't show the shine, sparkle or glow, because the game adds those.

Look for these things:
- The tiny copies still show what the glove is.
- Stripes and bands meet at the edges of the hand, and nothing important is cut in half there.
- Dots, coins and flowers on the back look round.
- The emblem reads the right way on all four pictures.
- It still looks good in two very different colors.
- It looks like it belongs with the classic glove, `assets/toons/parts/hd/torso_ld_1.png`, only better dressed.

## Reuse: make nothing

| What | Existing file or maker |
|---|---|
| The classic white glove, in every color | `assets/toons/parts/`. It stays exactly as it is |
| The hands and all their animations | The game's own Toon bodies |
| The five department emblems | `assets/gui/cogs/` |
| Shine, sparkle and glow | Added by the game |
| Pictures of the gloves for the Catalog, shops and Wardrobe | Not needed. The plan is to show the real glove |
| The Cogs' own hands, and the green gloves of the Green Toon effect | Already in the game |

## Notes for the game's code

The artist can skip this part. It was measured from the Toon bodies on 31 December 2026.

- **The sum:** paint x (1 + red x (main - 1) + green x (trim - 1)), for each color channel. Load the mask as plain data, not as a color picture.
- **Hands:** the right hand is at positive x in the torso models. On the near (1000) and middle (500) models, turn the emblem on the palm half of the right hand and the back half of the left hand. Turning means flipping the box top to bottom in the picture, which swaps the emblem's left and right and keeps its top where it is.
- **The far (250) models are laid out differently.** There, both halves already read right on the right hand, and both need turning on the left. They only show past 80 feet, where an emblem is a few pixels, so it can also be left off.
- **The far tall body in shorts** (`torso_ls_250.glb`) only uses the plain spot described above, so its gloves are one flat color.
- **The middle models** have fewer corners, so the emblem bends a little there, most of all on the back of the two short bodies.
