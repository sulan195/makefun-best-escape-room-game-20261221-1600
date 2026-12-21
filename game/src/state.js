// Pure puzzle state for TIDEBOUND VAULT: no DOM, no canvas, fully testable.
// Every player action funnels through applyAction so the browser, the
// screenshot scenes and the node test-suite all play the identical rules.

import { SAFE_CODE, DIAL_TARGET, DOOR_SYMBOLS, HINTS } from './config.js';

export function createState() {
  return {
    screen: 'title',            // title | room | escaped
    panel: null,                // painting | chart | safe | dial | door | note
    inventory: [],
    selected: null,
    flags: {
      rugLifted: false, drawerOpen: false, chartRead: false,
      safeOpen: false, crankFitted: false, dialSolved: false,
      oiled: false, gearSeated: false, doorUnlocked: false,
      lanternLit: true, barrelSearched: false, shelfSearched: false,
    },
    safeEntry: '',
    dial: [0, 0, 0],
    doorSymbols: ['sun', 'sun', 'sun'],
    message: 'The tide is coming in. Find a way out.',
    messageAt: 0,
    hintsUsed: 0,
    actions: 0,
    startedAt: null,
    escapedAt: null,
    shake: 0,
    sparkle: null,              // {x, y, at} pickup feedback anchor
  };
}

const has = (s, item) => s.inventory.includes(item);
function give(s, item, events) {
  if (!has(s, item)) { s.inventory.push(item); events.push({ type: 'pickup', item }); }
}
function say(s, text) { s.message = text; s.messageAt = s.actions; }
function deny(s, events, text) { say(s, text); s.shake = 1; events.push({ type: 'deny' }); }

export function objective(s) {
  const f = s.flags;
  if (s.screen === 'escaped') return 'Escaped — the vault keeps its secrets.';
  if (!f.rugLifted) return 'Search the room. The tide will not wait.';
  if (!f.drawerOpen) return 'Open the locked drawer.';
  if (!f.chartRead) return 'Read the star chart with the lens.';
  if (!f.safeOpen) return 'Open the keypad safe.';
  if (!f.dialSolved) return 'Wake the astrolabe dial.';
  if (!f.gearSeated) return 'Ready the great door mechanism.';
  if (!f.doorUnlocked) return 'Set the three tide symbols and turn the silver key.';
  return 'Step through.';
}

/** Apply one player action; returns a list of feedback events. */
export function applyAction(s, action) {
  const events = [];
  if (!action || typeof action.type !== 'string') return events;
  s.actions += 1;
  const f = s.flags;

  switch (action.type) {
    case 'start':
      if (s.screen === 'title') { s.screen = 'room'; s.startedAt = action.at ?? 0; events.push({ type: 'start' }); }
      break;
    case 'closePanel': s.panel = null; break;
    case 'select':
      s.selected = has(s, action.item) ? (s.selected === action.item ? null : action.item) : s.selected;
      break;
    case 'hint': {
      const i = Math.min(s.hintsUsed, HINTS.length - 1);
      say(s, 'Hint: ' + HINTS[i]); s.hintsUsed += 1; events.push({ type: 'hint' });
      break;
    }
    case 'hotspot': hotspot(s, action.id, events); break;
    case 'safeDigit':
      if (f.safeOpen) break;
      if (s.safeEntry.length < 4) { s.safeEntry += String(action.digit); events.push({ type: 'click' }); }
      if (s.safeEntry.length === 4) {
        if (s.safeEntry === SAFE_CODE) {
          f.safeOpen = true; give(s, 'crank', events); give(s, 'pearl', events);
          say(s, 'The safe sighs open: a tide crank and a humming pearl.');
          events.push({ type: 'unlock', what: 'safe' });
        } else {
          deny(s, events, 'Wrong code. The keypad buzzes, unimpressed.');
          s.safeEntry = '';
        }
      }
      break;
    case 'safeClear': s.safeEntry = ''; break;
    case 'dialTurn': {
      if (!f.crankFitted) { deny(s, events, 'The rings will not turn without a crank.'); break; }
      if (f.dialSolved) break;
      const ring = action.ring | 0;
      if (ring < 0 || ring > 2) break;
      s.dial[ring] = (s.dial[ring] + 1) % 6;
      events.push({ type: 'turn', ring });
      if (s.dial.every((v, i) => v === DIAL_TARGET[i])) {
        f.dialSolved = true; give(s, 'silverKey', events); give(s, 'gear', events);
        say(s, 'Moon, wave, anchor — a compartment clicks open: silver key and brass gear.');
        events.push({ type: 'unlock', what: 'dial' });
      }
      break;
    }
    case 'doorSymbol': {
      const slot = action.slot | 0;
      const wheel = ['sun', 'wave', 'moon', 'key', 'anchor', 'star'];
      if (slot < 0 || slot > 2) break;
      const next = wheel[(wheel.indexOf(s.doorSymbols[slot]) + 1) % wheel.length];
      s.doorSymbols[slot] = next;
      events.push({ type: 'turn', ring: slot });
      break;
    }
    case 'doorTry': {
      if (!f.oiled) { deny(s, events, 'The mechanism is rusted solid. It needs oil.'); break; }
      if (!f.gearSeated) { deny(s, events, 'A gear is missing from the door mechanism.'); break; }
      if (!has(s, 'silverKey')) { deny(s, events, 'The great door wants a silver key.'); break; }
      if (!s.doorSymbols.every((v, i) => v === DOOR_SYMBOLS[i])) {
        deny(s, events, 'The symbols grind and refuse. Wave, moon, key — in the room\'s order.');
        break;
      }
      f.doorUnlocked = true; s.screen = 'escaped'; s.escapedAt = action.at ?? null;
      say(s, 'The tide lock turns. Dawn, gulls, and dry stone steps.');
      events.push({ type: 'unlock', what: 'door' }, { type: 'escaped' });
      break;
    }
    default: break;
  }
  return events;
}

function hotspot(s, id, events) {
  const f = s.flags;
  switch (id) {
    case 'rug':
      if (!f.rugLifted) {
        f.rugLifted = true; give(s, 'ironKey', events);
        say(s, 'Under the sodden rug: an iron key, stamped with a wave.');
      } else say(s, 'Only wet wool and a darker stain now.');
      break;
    case 'drawer':
      if (f.drawerOpen) { say(s, 'The drawer holds charts of coasts that moved.'); break; }
      if (!has(s, 'ironKey')) { deny(s, events, 'Locked. The keyhole is stamped with a wave.'); break; }
      f.drawerOpen = true; give(s, 'lens', events); give(s, 'note', events);
      say(s, 'The iron key turns. Inside: a chart lens and a tide note.');
      events.push({ type: 'unlock', what: 'drawer' });
      break;
    case 'desk':
      if (!has(s, 'lens')) { say(s, 'A star chart, its marginalia too small to read.'); s.panel = 'chart'; }
      else {
        s.panel = 'chart';
        if (!f.chartRead) {
          f.chartRead = true;
          say(s, 'Through the lens: "Brightest first — 4, 1, 7, 3." The painting keeps the rest.');
          events.push({ type: 'clue', what: 'chart' });
        }
      }
      break;
    case 'painting':
      s.panel = 'painting';
      say(s, f.chartRead
        ? 'Four bright stars burn through the varnish: the safe code, in chart order.'
        : 'A constellation over a drowned harbour. Four stars are brighter than the rest.');
      break;
    case 'safe': s.panel = 'safe'; break;
    case 'astrolabe':
      s.panel = 'dial';
      if (!f.crankFitted && has(s, 'crank')) {
        f.crankFitted = true;
        say(s, 'The tide crank seats with a brass clunk. Now the rings can turn.');
        events.push({ type: 'unlock', what: 'crank' });
      } else if (!f.crankFitted) say(s, 'Three rings — moon, wave, anchor — and an empty crank socket.');
      break;
    case 'door': s.panel = 'door'; break;
    case 'barrel':
      if (!f.barrelSearched) {
        f.barrelSearched = true; give(s, 'oilCan', events); give(s, 'matches', events);
        say(s, 'In the barrel: an oil can and dry matches.');
      } else say(s, 'Salt pork and regrets.');
      break;
    case 'shelf':
      if (!f.shelfSearched) {
        f.shelfSearched = true;
        say(s, 'Charts of every coast except the way out. Three spines are gilt: wave, moon, key.');
        events.push({ type: 'clue', what: 'shelf' });
      } else say(s, 'The spines still whisper their order.');
      break;
    case 'window':
      say(s, 'Moonlit water, rising. The harbour lights are going out one by one.');
      break;
    case 'lantern':
      if (!f.lanternLit && !has(s, 'matches')) { deny(s, events, 'Too dark to relight without a match.'); break; }
      f.lanternLit = !f.lanternLit;
      say(s, f.lanternLit ? 'The lantern flares back to life.' : 'Darkness, except the sea-glow. Bold.');
      events.push({ type: 'click' });
      break;
    case 'clock':
      say(s, 'The tide clock ticks backwards toward high water.');
      break;
    case 'globe':
      say(s, 'A brass globe. Every ocean is labelled "not yet".');
      break;
    case 'grate':
      say(s, 'Water is already worrying through the grate. No way down.');
      break;
    default: break;
  }
  // Using a selected item on the door mechanism.
  if (id === 'door' && s.selected === 'oilCan' && !f.oiled) {
    f.oiled = true; say(s, 'Oil sighs into the rust. The mechanism remembers how to move.');
    events.push({ type: 'unlock', what: 'oil' });
  }
  if (id === 'door' && s.selected === 'gear' && !f.gearSeated) {
    if (!f.oiled) deny(s, events, 'The gear will not seat in a rusted mechanism. Oil first.');
    else {
      f.gearSeated = true; say(s, 'The brass gear seats. Twelve teeth, one chipped, all willing.');
      events.push({ type: 'unlock', what: 'gear' });
    }
  }
}

/** Seconds of tide left at time `now` (ms epoch-ish, same clock as start). */
export function tideLeft(s, now, totalSeconds) {
  if (s.startedAt == null) return totalSeconds;
  const elapsed = Math.max(0, (now - s.startedAt) / 1000);
  return Math.max(0, totalSeconds - elapsed);
}
