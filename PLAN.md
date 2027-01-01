# BUMPER CROP: build plan

Status: BUILT. See README.md for progress. Kept for its reasoning; the optional ideas at the end were not built.
The full spec is the owner's prompt in the original chat session; it wins over this file.
Priorities: bumping > cartoon feel > smooth multiplayer > abilities and randomness > customization > arenas and modes.

## Key technical decisions (proposed)
- **Cars:** one Jolt RigidBody3D each, sphere/box collider, custom arcade forces. No wheel simulation.
- **Bumps:** the host computes the result itself from closing speed, angle and weight, then sets velocities. Don't rely on raw physics bounce; it is hard to tune and hard to sync.
- **Stolen parts:** visual meshes on fixed sockets with NO physics bodies. The pile only changes the car's collider size, weight and stats. Loose parts use simple bodies from a pool.
- **Simulation separate from visuals:** squash, wobble, stars, shake and sound react to events. Headless tests run the simulation alone.
- **One bump event** (attacker, victim, power, angle, parts, tick) drives effects, sound, scores, awards and replay.
- **Networking:** 60 Hz simulation, about 20-30 Hz snapshots. Predict own car, interpolate others, show a small instant bump locally, then blend to the host's result.
- **Connection layer:** everything goes through one `Transport` interface; ENet first, relay or Steam later.
- **Randomness:** one host seed per match; results are sent to clients as events, never rolled locally.
- **Content as data:** Resources for parts, abilities, twists, modes and arenas. Twists change a shared modifier set, so they combine without special cases.
- **Replay:** ring buffer of the last few seconds of transforms and events; keep only the best hit.

## Performance budget (60 FPS at 1080p, ordinary PC)
- Shared toon material with per-instance colours; few unique materials.
- MultiMesh for ducks, tiles and repeated props.
- Pool particles, loose parts, BONK words and sounds; cap each, oldest removed first.
- Cap visible parts per car (start at 12); extra parts still count but merge into a pile mesh.
- One shadow-casting light; blob shadows for small things. Outlines on cars and characters only.
- Bots think at about 10 Hz, staggered across frames.

## Order of work
| # | Step | Done when |
|---|---|---|
| 1 | Install Godot, project, .gitignore, art guide, README | Runs headless, version recorded |
| 2 | Driving, bump formula, tuning menu | Bump tests pass: side/rear steal more, light beats heavy sometimes |
| 3 | Effects, sound, parts stealing, both cameras | OWNER PLAYTEST 1: is bumping fun? |
| 4 | Two instances with 50/100/200 ms delay and 1-5% loss | Same scores and part owners on both sides |
| 5 | Bots, Carnival, Bumper Crop, Just Bump | Full bot match finishes unattended |
| 6 | 5 abilities: Glove, Plunger, Pogo, Leaf Blower, Goose | Each has a warning, a counter and a test |
| 7 | 4 twists: Low gravity, Tiny, Ice, Rubber ducks | Bot match passes with each |
| 8 | Basic character and cart customization, menus, Windows export | OWNER PLAYTEST 2 |
| 9 | Remaining abilities and combos, twists, Chaos Moments | One commit each, bot tested |
| 10 | Remaining arenas, then modes | One commit each, bot tested |
| 11 | Remaining customization, unlocks, lobby, reconnect, late join, chat, awards, replay | OWNER PLAYTEST 3 |
| 12 | Accessibility, balance, performance, polish | Every twist, mode and arena soak-tested |

## Working efficiently
- Build the headless bot-match runner in step 5 and reuse it for everything after.
- Generate meshes and sounds from small shared helpers, not one-off files.
- Print short test summaries (crashes, stuck cars, win spread), not full logs.
- Screenshot only at milestones. Update the README progress list with every commit.

## Risks
1. Bumps feeling wrong with delay: prototype before any content.
2. Big piles getting unreadable: size cap, player-coloured outline.
3. First person causing motion sickness: steady horizon, low default shake.
4. Too much chaos at once: limit one twist plus one Chaos Moment at a time.
5. Feel and frame rate can't be judged in the cloud: owner must test on a PC.

## Optional small ideas (NOT approved; owner picks)
- **Last-second BONK:** brief slow motion on a match-winning hit.
- **Revenge sticker:** a mark on whoever last robbed you; stealing back gives a small bonus.
- **Wobble warning:** the next part to fall off visibly rattles.
- **Musical pile:** the bigger the leader's pile, the more instruments join the music.
- **Crown duck:** the leader wears a squeaking duck, so everyone knows who to chase.
- **Honk duel:** two players honking at each other make their horns get steadily sillier.
- **Photo finish:** a group picture of the final piles on the results screen.
- **Practice corner:** a few crash dummies in Just Bump.
