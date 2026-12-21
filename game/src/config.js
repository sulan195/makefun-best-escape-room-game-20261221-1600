// TIDEBOUND VAULT — shared constants: palette, items, hotspots, puzzle answers.
// One clear job: every number the room, the puzzles and the tests agree on.

export const VIEW = { width: 1280, height: 720 };

export const PALETTE = {
  stoneDeep: '#102b33', stone: '#1d454c', stoneLight: '#2c5f63',
  brass: '#c9973f', brassBright: '#eec27a', parchment: '#e8d5a8',
  moonSilver: '#cfd8dc', coral: '#e0654a', seaGlow: '#3fa7a0',
  ink: '#0a1a20', wood: '#5a3d26', woodDark: '#3c2817',
};

export const SAFE_CODE = '4173';            // bright stars in the painting, chart order
export const DIAL_TARGET = [0, 5, 4];       // turns bringing moon, wave, anchor to the pointer
export const DOOR_SYMBOLS = ['wave', 'moon', 'key']; // tide, sky, escape
export const TIDE_SECONDS = 12 * 60;        // soft timer; room floods, never hard-locks

export const ITEMS = {
  ironKey:   { name: 'Iron Key',    icon: 'key',    blurb: 'Cold, heavy, stamped with a wave.' },
  lens:      { name: 'Chart Lens',  icon: 'lens',   blurb: 'Ground glass. Tiny writing swims into focus.' },
  note:      { name: 'Tide Note',   icon: 'note',   blurb: '"Brightest first. The chart keeps the order."' },
  crank:     { name: 'Tide Crank',  icon: 'crank',  blurb: 'Fits the astrolabe pedestal.' },
  pearl:     { name: 'Vault Pearl', icon: 'pearl',  blurb: 'It hums faintly near the door.' },
  silverKey: { name: 'Silver Key',  icon: 'skey',   blurb: 'Cut for the great door.' },
  gear:      { name: 'Brass Gear',  icon: 'gear',   blurb: 'Twelve teeth, one chipped.' },
  oilCan:    { name: 'Oil Can',     icon: 'oil',    blurb: 'For mechanisms that have waited too long.' },
  matches:   { name: 'Matches',     icon: 'match',  blurb: 'Dry. Three left.' },
};
export const ITEM_ORDER = Object.keys(ITEMS);

// Fourteen searchable hotspots in the single-frame room (x, y, w, h in view space).
export const HOTSPOTS = [
  { id: 'window',    label: 'Arched window',   x: 70,   y: 90,  w: 190, h: 300 },
  { id: 'painting',  label: 'Star painting',   x: 300,  y: 80,  w: 250, h: 190 },
  { id: 'safe',      label: 'Keypad safe',     x: 300,  y: 300, w: 170, h: 190 },
  { id: 'desk',      label: 'Chart desk',      x: 500,  y: 360, w: 270, h: 170 },
  { id: 'drawer',    label: 'Locked drawer',   x: 540,  y: 430, w: 170, h: 70 },
  { id: 'astrolabe', label: 'Astrolabe dial',  x: 800,  y: 300, w: 170, h: 230 },
  { id: 'shelf',     label: 'Chart shelf',     x: 990,  y: 90,  w: 210, h: 240 },
  { id: 'door',      label: 'Great door',      x: 1010, y: 330, w: 190, h: 300 },
  { id: 'rug',       label: 'Sodden rug',      x: 430,  y: 545, w: 330, h: 70 },
  { id: 'lantern',   label: 'Hanging lantern', x: 610,  y: 40,  w: 90,  h: 150 },
  { id: 'clock',     label: 'Tide clock',      x: 880,  y: 70,  w: 110, h: 150 },
  { id: 'barrel',    label: 'Supply barrel',   x: 90,   y: 470, w: 130, h: 150 },
  { id: 'globe',     label: 'Brass globe',     x: 700,  y: 180, w: 110, h: 150 },
  { id: 'grate',     label: 'Floor grate',     x: 790,  y: 560, w: 150, h: 60 },
];

export const HINTS = [
  'Something flat hides under the sodden rug.',
  'The drawer wants the iron key. The lens reads what eyes cannot.',
  'Four bright stars in the painting; the chart, through the lens, keeps their order.',
  'The safe holds a crank. The astrolabe is thirsty for it.',
  'Turn each astrolabe ring to moon, wave, anchor — sky, sea, harbour.',
  'Oil the door mechanism, seat the gear, then silver key.',
  'Final symbols, in the order the room taught you: wave, moon, key.',
];
