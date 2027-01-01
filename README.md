# BUMPER CROP

Drive around, bump your friends, steal pieces of their cars. For 1-8 players, with bots filling empty seats. Made in **Godot 4.8** (4.8.stable.official.6b1d9928d).

## Start playing
1. Install [Godot 4.8](https://godotengine.org/download) (standard version, not .NET).
2. Import `project.godot`, wait for the first import, then press **F5**.
3. Choose **Play with bots**, then **START!**

To make a Windows .exe: Editor > Manage Export Templates > download, then Project > Export > Windows. The preset is ready and writes to `build/windows/`.

## Controls
| | Keyboard | Controller |
|---|---|---|
| Drive | WASD or arrows | Left stick, RT gas, LT reverse |
| Dash (hold to charge, let go) | Space | A |
| Brace (just before a hit: bounces them away) | Shift | LB |
| Abilities 1, 2, 3 | 1 2 3 or J K L | X Y B |
| Horn | H | RB |
| Camera: third / first person | C | Right stick click |
| Emotes | Z X V B | D-pad |
| Chat | T | |
| Menu | Esc | Start |
| Tuning menu | F1 | from the menu |

## Playing with friends
- **Same Wi-Fi:** press *Host a room* and read out the *Same Wi-Fi* code. Friends press *Join a friend*. Windows may ask to allow the game through its firewall; say yes.
- **Over the internet:** the game asks your router to open the port (UPnP). If it agrees, an *Internet* code appears. If not, forward **UDP port 24650** to your PC, or use a free virtual LAN tool.
- A code is just the host's address in friendlier letters. There is no server or account. Anyone you give an Internet code to can work out your IP address, so only share it with friends.
- If someone drops out, a bot drives until they rejoin with the same code and get their own car back. Joining mid-match takes over a bot.

### Room codes without router trouble: for you to decide
All connection code is in `_make_peer()` in `scripts/net.gd`. Any Godot `MultiplayerPeer` can replace it. Check prices before choosing.
| Option | Account needed | Cost |
|---|---|---|
| Keep it as it is | none | free |
| Steam (GodotSteam) | Steamworks partner | one-off app fee per game |
| WebRTC plus a small matchmaking server | any host | small monthly fee, more with a TURN relay |
| Hosted relay (e.g. Epic Online Services) | developer account | has free tiers |

## Tuning the feel
Press **F1** while driving; changes are instant and saved. *Copy values* puts them on the clipboard. To make them the default, edit `TUNE` at the top of `scripts/save.gd`.
- Hits too soft: raise `knock` and `bounce`. Too floaty: lower `pop`.
- Too slippery: raise `grip`. Too stiff: lower it.
- Dash: `dash_power`, `charge_time`. Brace too easy: lower `brace_time`.
- Piles vanish too fast: raise `steal_at` or `protect`.

## Please test on your own PC
Built in the cloud with no graphics card, sound or controller. Screenshots were checked with software rendering. **None of these have been tried:**
- [ ] **Driving and bumping feel.** The most important one. Play *Just Bump* for five minutes with F1 open.
- [ ] How it **sounds**: music, horns, hits and volume balance. Nobody has listened to it.
- [ ] 60 FPS at 1080p. Busy scenes are about 800 draw calls and under 1 million triangles, so it should be fine.
- [ ] A real controller, and menus using only a controller.
- [ ] First person for ten minutes: comfort, and whether the *BEHIND YOU!* warning is clear.
- [ ] Two PCs on the same Wi-Fi, then a real internet game.
- [ ] The Windows .exe. It exports, but has never been run on Windows.
- [ ] Colorblind palettes, with someone who needs them.

## Decisions made without you
- **Compatibility renderer:** runs on ordinary PCs, and is the one that could be checked in the cloud.
- **Cars don't use rigid-body physics.** Jolt finds the contacts; all bouncing is our own maths, so online prediction can replay it exactly.
- **Parts on cars have no collision.** A bigger pile makes one bigger, heavier, slower sphere.
- **Abilities run out** after a few uses, so everyone isn't always full.
- **Banking** needs you to stop by the truck for 0.7 s. Driving past doesn't count.
- **Backwards Bonus** doubles parts stolen and banked and goals; in modes without those, it adds a point per good hit.
- **Water** is off in Last Cart Standing, or you could float over the holes.
- **Low randomness** uses gentler twists, one Chaos Moment, and boxes that always hold abilities.
- **Just Bump** ends when the host picks *Change game* from the menu.
- Chaos Moments include a bomb delivery, because the Leaf Blower was meant to blow bombs about.

## For whoever continues this
| File | What it does |
|---|---|
| `scripts/content.gd` | **All content as data:** parts, abilities, twists, modes, arenas, carts, characters |
| `scripts/game.gd` | The running match. Every outcome goes through `ev()`, which runs on host and clients |
| `scripts/rounds.gd` | Host only: match flow, twists, chaos, gifts, mode rules |
| `scripts/car.gd`, `body.gd` | Driving model and movement; replayed by clients, so no randomness in there |
| `scripts/abilities.gd`, `thing.gd` | Ability effects; every loose object |
| `scripts/arena.gd` | Arena building and forces |
| `scripts/car_look.gd`, `toy.gd`, `fx.gd` | Looks, model builder, sound and particles |
| `scripts/net.gd` | Connection, room codes, fake lag |
| `scripts/main.gd`, `menu.gd`, `garage.gd`, `hud.gd`, `cam.gd`, `ui.gd` | Screens, rooms, camera |

```sh
tests/test.sh                 # bump rules, abilities, content (seconds)
tests/test.sh soak            # bots through every mode, arena, twist and chaos moment (2 min)
tests/test.sh balance         # do some carts win too often?
tests/net.sh 100 5            # host + 2 clients, 100 ms each way, 5% loss, one reconnects
tests/shots.sh OUTDIR         # screenshots (Linux, needs xvfb)
tests/shots.sh ui             # plays through real key presses and every menu
```
Try lag yourself: run two copies, adding `-- --windowed --lag=60 --loss=2` to each.

### Progress
Everything in the original plan exists and runs: 12 abilities and 3 combinations, 11 twists, 5 Chaos Moments, 4 arenas, 5 modes plus Mix It Up, customization with saving and unlocks, both cameras, bots at 3 levels, online play with prediction, late joining and reconnecting, ghosts, awards and replay.

**Known limits**
- Your own car is predicted; a bump's final result still takes one round trip. At about 240 ms ping the worst 1% of corrections were 2-4 m, which are smoothed but visible.
- Internet play beyond one machine is untested.
- Keys can't be rebound in the game.
- Bots play to a fair standard but don't plan around the map.
- Opening a room port depends on your router.

## Licences
Everything was made for this project (models are code, sounds come from `tools/make_audio.py`) except the font **Lilita One** by Juan Montoreano, SIL Open Font License 1.1 (`assets/LilitaOne-OFL.txt`). Godot is MIT licensed.
