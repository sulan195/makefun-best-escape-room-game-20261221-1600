// Node test-suite for TIDEBOUND VAULT rules (state.js is DOM-free).
// Run: node tests/run.mjs — exits non-zero on the first failure count > 0.
import { createState, applyAction, objective, tideLeft } from '../game/src/state.js';
import { HOTSPOTS, ITEMS, SAFE_CODE, DIAL_TARGET, DOOR_SYMBOLS, HINTS } from '../game/src/config.js';

let passed = 0, failed = 0;
function check(name, cond) {
  if (cond) { passed++; console.log('ok -', name); }
  else { failed++; console.log('FAIL -', name); }
}
const act = (s, a) => applyAction(s, a);
const hot = (s, id) => act(s, { type: 'hotspot', id });

// Counted content promised in the title/README.
check('14 hotspots', HOTSPOTS.length === 14);
check('9 inventory items defined', Object.keys(ITEMS).length === 9);
check('3 locks: safe code, dial, door symbols', SAFE_CODE.length === 4 && DIAL_TARGET.length === 3 && DOOR_SYMBOLS.length === 3);
check('hint ladder present', HINTS.length >= 6);

// Locked paths refuse politely before their keys exist.
let s = createState();
act(s, { type: 'start', at: 0 });
hot(s, 'drawer');
check('drawer refuses without iron key', !s.flags.drawerOpen);
act(s, { type: 'safeDigit', digit: '9' }); act(s, { type: 'safeDigit', digit: '9' });
act(s, { type: 'safeDigit', digit: '9' }); act(s, { type: 'safeDigit', digit: '9' });
check('wrong safe code refused and cleared', !s.flags.safeOpen && s.safeEntry === '');
act(s, { type: 'dialTurn', ring: 0 });
check('dial refuses without crank', s.dial[0] === 0);
act(s, { type: 'doorTry' });
check('door refuses un-oiled', s.screen === 'room');

// Full solve path, exactly as a player would chain it.
s = createState();
act(s, { type: 'start', at: 0 });
check('objective starts at search', /Search/.test(objective(s)));
hot(s, 'rug');
check('rug yields iron key', s.inventory.includes('ironKey'));
hot(s, 'drawer');
check('drawer yields lens and note', s.inventory.includes('lens') && s.inventory.includes('note'));
hot(s, 'desk');
check('chart read through lens', s.flags.chartRead);
act(s, { type: 'closePanel' });
hot(s, 'barrel'); hot(s, 'shelf');
check('barrel yields oil and matches', s.inventory.includes('oilCan') && s.inventory.includes('matches'));
hot(s, 'safe');
for (const d of SAFE_CODE) act(s, { type: 'safeDigit', digit: d });
check('safe opens with chart code, crank + pearl', s.flags.safeOpen && s.inventory.includes('crank') && s.inventory.includes('pearl'));
act(s, { type: 'closePanel' });
hot(s, 'astrolabe');
check('crank fits on first astrolabe visit', s.flags.crankFitted);
for (let ring = 0; ring < 3; ring++) {
  for (let i = 0; i < DIAL_TARGET[ring]; i++) act(s, { type: 'dialTurn', ring });
}
check('dial solves to moon/wave/anchor, key + gear', s.flags.dialSolved && s.inventory.includes('silverKey') && s.inventory.includes('gear'));
act(s, { type: 'closePanel' });
// Gear before oil must refuse; oil then gear must seat.
act(s, { type: 'select', item: 'gear' }); hot(s, 'door');
check('gear refuses before oil', !s.flags.gearSeated);
act(s, { type: 'select', item: 'oilCan' }); hot(s, 'door');
check('oil applied', s.flags.oiled);
act(s, { type: 'select', item: 'gear' }); hot(s, 'door');
check('gear seats after oil', s.flags.gearSeated);
// Wrong symbols refuse even with everything else ready.
act(s, { type: 'doorTry' });
check('wrong door symbols refused', s.screen === 'room');
const wheel = ['sun', 'wave', 'moon', 'key', 'anchor', 'star'];
DOOR_SYMBOLS.forEach((want, slot) => {
  while (s.doorSymbols[slot] !== want) act(s, { type: 'doorSymbol', slot });
});
act(s, { type: 'doorTry', at: 600000 });
check('wave/moon/key escapes', s.screen === 'escaped' && s.flags.doorUnlocked);
check('all 9 items were collectable in one run', s.inventory.length === 9);

// Hints escalate and clamp; tide timer is soft and monotone.
s = createState(); act(s, { type: 'start', at: 0 });
for (let i = 0; i < HINTS.length + 3; i++) act(s, { type: 'hint' });
check('hints clamp at last rung', s.message.includes(HINTS[HINTS.length - 1]));
check('tide left decreases, never negative', tideLeft(s, 60000, 720) === 660 && tideLeft(s, 99999999, 720) === 0);
// Garbage actions are inert.
const before = JSON.stringify(s.inventory);
act(s, null); act(s, { type: 'nope' }); act(s, { type: 'dialTurn', ring: 99 });
check('garbage actions inert', JSON.stringify(s.inventory) === before);

console.log(`\n${passed} passed, ${failed} failed`);
process.exit(failed ? 1 : 0);
