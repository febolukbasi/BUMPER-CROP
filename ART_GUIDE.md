# Art guide
A toy box that came alive: chunky, rounded, bright, slightly stupid.

- **Shapes:** everything is built from five rounded primitives (`scripts/toy.gd`). No sharp edges, no thin details.
- **Characters:** head as big as the body, eyes as big as they can go, tiny limbs.
- **Colour:** saturated toys on calmer, slightly darker floors. Each player's colour is on their floor ring and name tag (paint is free choice). Nothing else on the floor uses a ring.
- **Shading:** two-step toon light, soft rim, dark purple outline (never black). One sun casts shadows.
- **Motion:** stretch when fast, squash when hit, overshoot on everything. Nothing stops dead.
- **Feedback order on a hit:** squash, stars and BONK word, flying part, then camera shake.
- **Warnings:** anything dangerous flashes orange for at least 0.8 s first and has its own sound.
- **Sound:** fairground organ, rubber, springs, brass. All synthesised by `tools/make_audio.py`.
- **Never:** blood, gore, lost body parts. Only cars fall apart.
