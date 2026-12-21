# TIDEBOUND VAULT — 3 chained locks · 14 hotspots · 9 inventory items · keypad + astrolabe dial

![make.fun competition](https://make.fun/badge/best-escape-room-game-20261221-1600.svg)
![rank](https://make.fun/badge/best-escape-room-game-20261221-1600/sulan195/makefun-best-escape-room-game-20261221-1600/rank.svg)
![reward](https://make.fun/badge/best-escape-room-game-20261221-1600/sulan195/makefun-best-escape-room-game-20261221-1600/reward.svg)

An entry for [make.fun](https://make.fun) — *Make the best escape room game*.

One room. Three chained locks. The tide is coming in.

You are locked in a cartographer's vault as moonlit water worries through the
floor grate. Everything you need is in a single frame: a star painting whose
four brightest stars hide in plain sight, a chart whose margin only a lens can
read, a keypad safe, an astrolabe dial of moon/wave/anchor rings, and a great
door that wants oil, a brass gear, a silver key and three tide symbols set in
the order the room taught you.

## How to play

- **Mouse** — search the 14 hotspots, open panels, turn rings and symbol wheels.
- **Number keys** — type the safe code; **Backspace** clears it.
- **H** — a hint, escalating only as you ask. **Esc** — step back from a panel.
- Click an inventory item, then use it where it belongs (oil and gear on the door).

The chain: rug → iron key → drawer → lens + note → chart + painting → keypad
safe → tide crank + pearl → astrolabe dial → silver key + gear → oiled,
geared, symbol-set great door → dawn.

## Run it

Static files, no build step, no network: serve `game/` with any static server
and open `index.html` in desktop Chrome. The hand-in program is `main.ts`
(Node 22): `MAKEFUN_OUTPUT_DIR=out node main.ts` copies `game/` and
`screenshots/` out and writes `dossier.json`.

## Structure

- `game/src/config.js` — palette, items, hotspots, puzzle answers.
- `game/src/state.js` — pure puzzle rules (no DOM), shared by game, screenshot
  scenes and tests.
- `game/src/art.js` — the painterly room: stone, wood, lantern glow, rising tide.
- `game/src/panels.js` — zoom panels for keypad, dial, painting, chart, door.
- `game/src/audio.js` — synthesised clicks, turns, chimes and sea wash.
- `game/src/main.js` — loop, input, feedback, `?shot=` screenshot scenes.
- `tests/run.mjs` — node test-suite: full solve path, wrong-code/ring/symbol
  refusals, hint ladder, counted-content checks.

MIT licensed. Original idea, art, sounds and names.
