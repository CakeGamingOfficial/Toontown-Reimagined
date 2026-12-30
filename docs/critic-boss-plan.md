# The Critic: boss fight plan and handoff

This is a handoff for whoever builds The Critic, a new Lawbot mini-boss who ends Minnie's Melodyland. It also covers moving the Metronome to Alto Avenue to make room for him.

**Status on 29 December 2026:** design only. Nothing here has been built. The code notes were read from the `experimental` branch at commit `9350b8770`, so check them against the current code before relying on them.

How to read it:

- **Agreed** means it was decided. Don't change it without asking.
- **Proposed** means it is a starting point. Tune it freely, and ask before replacing the idea itself.

This plan changes parts of `docs/taskline-plan.md`, which puts the Metronome on Tenor Terrace and makes him the end of the playground. Where the two disagree, this one is newer. Update that file as part of the work.

## The job in short

1. Move the Metronome's building from Tenor Terrace to Alto Avenue.
2. Make The Critic the last fight of Minnie's Melodyland, with new ToonTasks between him and the Metronome.
3. Build The Critic: his theater on Tenor Terrace, his look, his two-phase fight, his scenes and his rewards.
4. Make the fight fair for one to four Toons.

The move can land on its own, before the rest.

## Agreed design

### Who and where

- The Critic is a **Lawbot**, a judge at a rigged talent show.
- His theater is on **Tenor Terrace**. The Metronome's studio moves to **Alto Avenue**.
- The reason is the street Cogs. Alto has the most Protobots of Melodyland's streets, and Tenor has the most Lawbots:

| Street | Bossbot | Lawbot | Cashbot | Sellbot | Protobot |
| --- | --- | --- | --- | --- | --- |
| Alto Avenue | 5% | 5% | 5% | 45% | **40%** |
| Baritone Boulevard | 5% | 5% | 65% | 10% | 15% |
| Tenor Terrace | 35% | **35%** | 5% | 5% | 20% |

- **Don't change these percentages.** Neither department has to be the most common one on its street.

### Place in the taskline

- The Metronome is fought first. More ToonTasks follow, and then The Critic.
- The Critic is the last fight of the task chain and of the whole playground. Beating him sends the Toon on to Donald's Dreamland, the way the other playgrounds end.
- Toons can fight him again after finishing the taskline.

### Phase 1

- The Critic is in the battle but **immune to all damage**.
- Every Toon's **Sound gags are stronger** during this phase. Sound is recommended and must never be required.
- Cogs keep joining without end.
- He keeps a **score**, shown as **stars**.
- The phase lasts **6 rounds**.

### Intermission

- It starts after round 6. No new Cogs come, and the Toons must beat the Phase 1 Cogs that are left.
- **Everyone's gags are refilled.** Toons must have enough gags for the whole fight.
- Every Toon gets a boost for Phase 2 based on the score.

### Phase 2

- His immunity is gone, and Toons can damage him **from the start** of the phase.
- **Exactly 9 Cogs** arrive, for any team size. They are tougher than the Phase 1 Cogs. For smaller teams, their **levels** go down, never their number.
- He has a lot of health.
- The fight is won when **both The Critic and all 9 Cogs** are defeated.
- **Bad Review:** he marks one Toon, who does half damage until somebody uses Toon-Up on them. It also wears off after two rounds.
- **Final Verdict:** at half health he starts winding up a big attack on the whole group. Luring him, or doing enough damage that round, cancels it.

### Losing

- If the Toons lose in Phase 2, they start again from Phase 1.

### Rewards

- **First win:** the taskline reward and the blueprint piece.
- **Every win:** a few jellybeans, based on stars.
- **From Bounties, later:** his outfit pieces and a Rave Review card. Bounties don't exist yet, so **don't build these now**.

### Gag experience and ToonTask credit

- **No cap** on gag experience or ToonTask credit in Phase 1. If the endless Cogs turn out to be the best place to grind, make other places better instead.

## Proposed details

These numbers have not been playtested.

### Phase 1 score

| What the Toons do | Points |
| --- | --- |
| Damage to a Cog, not counting overkill | 1 for each point |
| Damage The Critic shrugs off | ½ for each point |
| Defeat a Cog | 25 |
| Each different gag track that lands in a round | 10 |

- The score becomes 1 to 5 stars. Star goals are set **per Toon**, so a Toon playing alone can earn all five.
- Sound does about 25% more damage. It already hits every Cog, so keep the boost small.
- Each round he makes a request, such as "Use two different tracks!" or "Finish someone off!" Doing it earns bonus points, and ignoring it costs nothing.
- Show the phase as "Act 1 of 6".
- Phase 1 Cog levels for 1, 2, 3 and 4 Toons: 1 to 2, 2 to 3, 3 to 4, and 4 to 5.

### Intermission and gags

- Refill each Toon to the gags they **walked in with**, not to a fresh loadout. Leave level 7 gags out of the refill.
- In Phase 1, the audience throws each Toon back one gag they have used after every act. In Phase 2, it does so as each wave arrives.
- Each star gives 5% more gag damage in Phase 2, up to 25%. Three and five stars also heal the group.

### Fair for any team size

The aim is a Phase 2 of about the same length for every team.

| Toons | Level of the 9 Cogs | The Critic's health | Most Cogs out at once, with him |
| --- | --- | --- | --- |
| 1 | About 3 | 75 | 2 |
| 2 | About 5 | 170 | 3 |
| 3 | About 6 | 265 | 4 |
| 4 | About 7 | 360 | 4 |

- He is level 9. The health column is a level 9 Cog's usual 110, less 35, plus 95 for each extra Toon. In `boss_places.gd` that is `"more_hp": Vector2i(-35, 95)`.
- At about 25 damage per Toon per round, Phase 2 takes roughly 10 to 12 rounds. That is arithmetic, not a play-through.
- **Bad Review when alone:** a Toon can't use Toon-Up on themselves, so it should wear off after one round instead of two.
- **Final Verdict:** the damage that cancels it is set per Toon, so Lure is never needed. The Metronome's loud note already works this way (`NEED_EACH` in `keep_beat.gd`).
- **If a Toon leaves or goes sad:** Cogs that have not come out yet drop to the smaller team's levels.
- **Alone in the finale:** he only attacks every other round, his Final Verdict does 8 damage, and the crowd cheers the Toon up a little each time a Cog is beaten. Three test runs with 45 laff and only Throw and Squirt all won.
- If one Toon alone still finds it too hard, lower The Critic's damage first. Don't lower the number of Cogs.

**Optional, for the older bosses:** the Metronome's health already grows with the team, but the Groundbreaker has 72 health for any team size, because his row has no `more_hp`. The same treatment would help him.

### Look

- A tall Lawbot, built on the Big Wig (`bw`), whose levels allow 9.
- A long, pinched face and a monocle.
- A judge's wig with curls made of rolled-up newspaper.
- A plum velvet tuxedo, a giant red pen and a set of score paddles.
- His theater has a stage, rows of seats, a judge's desk and a big scoreboard for the stars.

### Personality and lines

Dramatic, snobby and impossible to please. Secretly, he always wanted to be on stage himself.

| Moment | What happens | Line |
| --- | --- | --- |
| Entrance | A spotlight searches the stage and finds him already in the judge's chair, writing | "I've seen enough. You haven't started? I've still seen enough." |
| Phase 1 | He holds up a score paddle after each round | "Two stars. One for showing up, one for leaving soon." |
| Intermission | The score comes in high, and he snaps his pen | "The audience LIKED it? Then I'll have to close this show myself!" |
| Bad Review | He writes about one Toon | "I'm putting this in print!" |
| Final Verdict | He winds up the big attack | "The verdict is in, and it's a pan!" |
| Defeat | The crowd throws flowers. He takes a bow by mistake, enjoys it, and falls apart | "Was that... applause? For me?" |

He also needs a list of ordinary attack lines, like the other two bosses have.

### The ToonTasks between the bosses

1. **Read the labels.** Beating the Metronome earns the key to his tape library. Every stolen laugh has a star rating in red pen. He only recorded them, and somebody else was judging them.
2. **Get on the list.** Win audition tickets back from Lawbots. Tenor Terrace is the best street for this.
3. **Find an audience.** Rescue shopkeepers from Cog buildings. They fill the seats at the show.
4. **The Critic.**

Follow the taskline's own rules: several versions for each step, never the same sort twice in a row, and everything works alone or with friends.

## Part 1: moving the Metronome

What is there now, in `scenes/buildings/boss_places.gd`: `slug` `tenor_terrace`, `block` 20, `zone` 4300, `shop` 4820.

**Pick a shop on Alto Avenue.** These four have a door but no name or shopkeeper. The shop number is 4600 plus the block. Door positions are from `alto_avenue_buildings.json`.

| Block | Shop | Door position |
| --- | --- | --- |
| 46 | 4646 | (-6.8, 0, 34.4) |
| 49 | 4649 | (118.2, 0, -171.6) |
| 53 | 4653 | (208.2, 0, -41.6) |
| 56 | 4656 | (148.2, 0, -80.6) |

Nobody has looked at them in the game yet. Choose the one with the most room for a sign, a roof arm and the things standing in front. Each has one door, while the Tenor Terrace shop has two.

**Change these:**

- `boss_places.gd`: `slug`, `block`, `zone` (4100), `shop` and `street`.
- `boss_front.gd`: `_ARM_AT`, `_RECORDING_AT` and `_STUDIO_SOLID` are measured for the old shop, and so is the model `metronome_front.glb`. Refit all of them.
- `scenes/quests/taskline/minnies_melodyland.json`: tasks 3491 to 3494 say the cable leads to Tenor Terrace and "that empty shop at the far end". Task 3500 names Tenor Terrace and has `"street": 4300`.
- `scenes/shticker/cog_gallery.gd`: the `place` of `boss_metronome`.
- `docs/taskline-plan.md`.

**Watch for:** a saved street may already have a Cog building on the shop you pick. `free_blocks` keeps new ones away, but check what happens to an old one.

The Critic can take over shop 4820. It is across from the tunnel to Donald's Dreamland, which is why the first plan chose it: Toons finish the playground right where the next one begins. That is still true for The Critic.

## Part 2: the taskline

The lane `mm.finale` has four steps today:

| Step | Tasks | What it is |
| --- | --- | --- |
| 0 | 3481 to 3483 | Final exam, `pay` 900 |
| 1 | 3486 to 3488 | Take the tapes to Fran Foley |
| 2 | 3491 to 3494 | Take back Cog buildings |
| 3 | 3500 | The Metronome, `pay` 303 |

**Proposed: put the new steps in a lane of their own**, such as `mm.critic`, that `needs` `mm.finale`.

- A Toon's place in a lane is saved as a step number. A new lane leaves everyone's saved place alone.
- A boss's door opens when its `lane` is done or the Toon holds its task (`_may_visit` in `task_events.gd`). With both bosses in one lane, a Toon who had just beaten the Metronome couldn't go back to help a friend until The Critic was beaten too.

**Move from the Metronome to The Critic:** `pay` 303 (teleport access), the blueprint piece, and the words that send the Toon to Donald's Dreamland. The Metronome's task then needs a new ending and the key to the tape library.

**Check these:**

- The playground must not count as finished until the new lane is done.
- Toons who already beat the Metronome and moved on must not be pulled back.
- Toons who beat him but are still in Melodyland must not lose or repeat `pay` 303.
- The Critic's blueprint piece should be the fourth one. The Dreamland plan has the Night Auditor drop the fifth.

**Ask first:** the design says the final chain *starts* with the Metronome. Today three steps come before him in `mm.finale`, and the story needs them because the tapes lead to him. The proposal treats everything after him as the final chain. Confirm that this is what was meant.

## Part 3: building The Critic

### Where each piece goes

The two existing bosses are the pattern to follow. The Groundbreaker is in `groundwork.gd` and the Metronome is in `keep_beat.gd`.

| Piece | File |
| --- | --- |
| Building, rooms, level, health, crew, props, music | `scenes/buildings/boss_places.gd` |
| Sign and props on the shop front | `scenes/buildings/boss_front.gd` |
| Which Cogs come, and when | `_boss_cogs` in `scenes/buildings/building_runs.gd` |
| His rules | A new file beside `scenes/battle/keep_beat.gd` |
| Calling those rules in battle | `scenes/battle/street_fights.gd`. Search for `_BEAT` |
| Notices, menus and battle movies | `street_fight.gd`, `battle_menu.gd` and `gag_movie.gd` in `scenes/battle` |
| Entrance scene and lines | `scenes/battle/boss_scenes.gd` |
| Defeat scene | `scenes/battle/boss_farewell.gd` |
| What happens after the win | `_play_win` in `scenes/buildings/cog_building.gd`, with a file like `studio_win.gd` |
| Outfit and head | `scenes/cogs/cog_outfits.gd` |
| Gallery entry, under Lawbots | `scenes/shticker/cog_gallery.gd` |

### Traps in the current code

1. **He would block his own Cogs.** In a mini-boss room, `_join_reserves` sends the next wave only when no Cog is left standing. In both phases The Critic is still standing, so nothing would ever come. The rule has to leave him out.
2. **A battle holds four Cogs** (`MAX_COGS`), and he takes one of the places.
3. **There is no endless supply of Cogs.** `_boss_cogs` makes the whole list before the fight. Phase 1 has to make more as it goes.
4. **Level 9 would open up gag experience.** `ToonLoadout.credit_level` uses the highest Cog level in the battle, and a gag earns experience only if its level is below that. While he is immune, leave him out of it, so the low-level Cogs set the limit. This isn't a cap, only the usual rule.
5. **`restock()` is not the refill.** It clears the regular gags and fills the pouch its own way. To give back what a Toon walked in with, save their gags at the start of the fight.
6. **Immunity has to cover everything:** Trap, Drop, SOS cards, Unites, Pink Slips and damage over several Cogs. Decide what Lure does to him in Phase 1.
7. **The server decides.** Score, phase, stars and marks belong on the fight's own rows, so everyone in the group sees the same thing. Gags are different: each player's own game fills its own pouch, as `_apply_restock` in `street_fight.gd` does for SOS cards.
8. **The boss task counts on a win only.** `_credit_place` in `cog_building.gd` reports it for every Toon still standing.

### Suggested order

1. Move the Metronome, and check it.
2. Add The Critic's place, rooms and a plain version of him, using stand-in art.
3. Build Phase 1, the score and the intermission.
4. Build Phase 2, Bad Review and Final Verdict.
5. Add the new ToonTasks and move the rewards.
6. Add the art, scenes, lines and gallery entry.
7. Playtest with one, two, three and four Toons, and set the numbers.

## How to know it is done

- The Metronome's studio stands on Alto Avenue, can be entered, and every ToonTask points there.
- A new Toon can go from the Metronome to The Critic to Donald's Dreamland.
- Old saves work from before the Metronome, from just after him, and from Dreamland.
- The Critic takes no damage from anything in Phase 1.
- Exactly 9 Cogs come in Phase 2 for one, two, three and four Toons.
- Beating only The Critic, or only the 9 Cogs, does not end the fight.
- Losing in Phase 2 starts again from Phase 1.
- Gags are refilled at the intermission.
- One Toon can win without Sound and without Lure.
- Toons can go back and fight him again, and only get the first-win reward once.
- A Toon who leaves or goes sad does not leave the fight stuck.

Project rules are in `AGENTS.md` in the game folder. The taskline has its own checks:

```
godot --headless --path . -s res://tools/taskline/check.gd -- list
godot --headless --path . -s res://tools/taskline/check.gd -- play 6
godot --headless --path . -s res://tools/taskline/check.gd -- melody 6
```

Use a copy of the save folder for these. `play` sometimes reports "nothing spoils on the way to Barbara Seville". That looks like a problem in the check itself, when a Toon carries two fragile things at once, and it was seen before any of this work.

## Not part of this job

- **Bounties:** a later system that sends Toons back to storyline mini-bosses for rewards, tied to Daily and Weekly tasks. Its rules aren't worked out.
- **His outfit pieces and the Rave Review card**, which come from Bounties.
- **Street Cog percentages**, which stay as they are.

## Questions to ask before building

1. Is it right to keep the three tasks before the Metronome, and treat everything after him as the final chain?
2. Is it fine for Bad Review to wear off after one round for a Toon playing alone?
3. How many jellybeans should each star be worth?
