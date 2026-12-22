# TIDEBOUND VAULT — 3 chained locks · 14 hotspots · 9 inventory items · brass wheels + astrolabe dial

![make.fun competition](https://make.fun/badge/best-escape-room-game-20261221-1600.svg)
![rank](https://make.fun/badge/best-escape-room-game-20261221-1600/sulan195/makefun-best-escape-room-game-20261221-1600/rank.svg)
![reward](https://make.fun/badge/best-escape-room-game-20261221-1600/sulan195/makefun-best-escape-room-game-20261221-1600/reward.svg)

An entry for [make.fun](https://make.fun) — *Make the best escape room game*.
Godot 4.7 edition, rebuilt from the canvas entry.

One room. Three chained locks. The tide is coming in — physically: harbour
water climbs the window glass past its engraved scale, floods the floor with
foam, reflections and floating chart tubes, and laps around every
inspection while the HUD and the wall tide clock agree on the same water.

You are locked in a cartographer's vault. Everything you need is in a single
frame: a star painting whose four brightest stars each carry a countable
cluster of smaller stars, a chart whose margin only a lens can read
("brightest first - count each cluster"), a safe opened by four brass coordinate
wheels (no modern keypad in a cartographer's vault), an astrolabe dial of
moon/wave/anchor rings, and a great door that wants oil, a brass gear, a
silver key and three tide symbols set in the order the room taught you.
Inspections are diegetic zooms on the objects themselves — the painting and
chart stay in frame beside the safe wheels, so clue and solution read together.

## How to play

- **Mouse** — search the 14 hotspots, turn the brass wheels and astrolabe
  rings, pull the safe lever, turn the door symbol wheels.
- **Number keys** — set the safe wheels left to right; **Enter** pulls the
  lever, **Shift+click** turns a wheel backwards, **Backspace** resets.
- **H** — a hint, escalating only as you ask. **Esc** — step back.
- Click an inventory item, then use it where it belongs (oil and gear on the
  door mechanism). The 12-minute tide is a soft timer: the room floods, it
  never hard-locks.

The chain: rug → iron key → drawer → lens + note → chart + painting → brass
wheels → tide crank + pearl → astrolabe dial → silver key + gear → oiled,
geared, symbol-set great door → dawn.

## Run it

Serve `game/` with any static server and open `index.html` in desktop Chrome.
The hand-in program is `main.ts` (Node 22): `MAKEFUN_OUTPUT_DIR=out node
main.ts` copies `game/` and `screenshots/` out and writes `dossier.json`.
The engine runtime lives under `game/vendor/`; `game/index.html` is a thin
shell. Source is the Godot project in `godot/` (single procedural
`main.gd`, no external assets): layered stone/wood noise textures, lantern
volumetric cone and dust, cold moon shaft, animated reflective tide water,
synthesised clicks and chimes.

Verify the puzzle logic headlessly:
`godot --headless --path godot -- --simtest` plays the full solve path and
checks every refusal (wrong wheels, ring without crank, gear before oil,
wrong door symbols).

MIT licensed. Original idea, art, sounds and names.
