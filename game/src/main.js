// TIDEBOUND VAULT — entry point: canvas loop, mouse/keyboard input, hotspot
// hit-testing, feedback (shake, sparkles, sound) and the ?shot= scenes the
// screenshots are rendered from. Rules live in state.js, art in art.js.

import { VIEW, HOTSPOTS, TIDE_SECONDS } from './config.js';
import { createState, applyAction, tideLeft } from './state.js';
import {
  drawBackdrop, drawWindow, drawPainting, drawSafe, drawDesk, drawAstrolabe,
  drawShelfAndClock, drawDoor, drawProps, drawInventory, drawHud,
  drawTitle, drawEscaped,
} from './art.js';
import { drawPanel, panelRegions } from './panels.js';
import { sfx } from './audio.js';

const canvas = document.getElementById('game');
const ctx = canvas.getContext('2d');
const statusEl = document.getElementById('status');
let state = createState();
let hoverHotspot = null;
let hoverItem = null;
let sparkles = [];
let lastSea = 0;

function resize() {
  const dpr = Math.min(2, window.devicePixelRatio || 1);
  canvas.width = VIEW.width * dpr;
  canvas.height = VIEW.height * dpr;
  ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
}
window.addEventListener('resize', resize);
resize();

function toView(ev) {
  const rect = canvas.getBoundingClientRect();
  return {
    x: (ev.clientX - rect.left) / rect.width * VIEW.width,
    y: (ev.clientY - rect.top) / rect.height * VIEW.height,
  };
}
const inside = (p, r) => p.x >= r.x && p.x <= r.x + r.w && p.y >= r.y && p.y <= r.y + r.h;

function dispatch(action, at) {
  const events = applyAction(state, { ...action, at: performance.now() });
  for (const e of events) {
    if (e.type === 'pickup') { sfx.pickup(); if (at) burst(at.x, at.y); }
    else if (e.type === 'unlock') sfx.unlock();
    else if (e.type === 'deny') sfx.deny();
    else if (e.type === 'turn') sfx.turn();
    else if (e.type === 'clue') sfx.clue();
    else if (e.type === 'escaped') sfx.escaped();
    else if (e.type === 'click' || e.type === 'hint' || e.type === 'start') sfx.click();
  }
  if (statusEl) statusEl.textContent = state.message;
  return events;
}
function burst(x, y) {
  for (let i = 0; i < 22; i++) {
    const a = (i / 22) * Math.PI * 2;
    sparkles.push({ x, y, vx: Math.cos(a) * (40 + (i % 5) * 22), vy: Math.sin(a) * 60 - 50, born: performance.now() });
  }
}

canvas.addEventListener('pointermove', (ev) => {
  const p = toView(ev);
  hoverHotspot = null; hoverItem = null;
  if (state.screen === 'room' && !state.panel) {
    const h = [...HOTSPOTS].reverse().find((r) => inside(p, r));
    hoverHotspot = h ? h.id : null;
    state.inventory.forEach((item, i) => {
      if (inside(p, { x: 216 + i * 84, y: 640, w: 74, h: 56 })) hoverItem = item;
    });
  }
  canvas.style.cursor = (hoverHotspot || hoverItem || state.panel) ? 'pointer' : 'default';
});

canvas.addEventListener('pointerdown', (ev) => {
  const p = toView(ev);
  if (state.screen === 'title') { dispatch({ type: 'start' }); return; }
  if (state.screen === 'escaped') { state = createState(); dispatch({ type: 'start' }); return; }
  if (inside(p, { x: 1122, y: 14, w: 140, h: 46 })) { dispatch({ type: 'hint' }); return; }
  if (state.panel) {
    const region = panelRegions(state).find((r) => inside(p, r));
    if (region) dispatch(region.action, p);
    else if (!inside(p, { x: 290, y: 86, w: 700, h: 520 })) dispatch({ type: 'closePanel' });
    return;
  }
  for (let i = 0; i < state.inventory.length; i++) {
    if (inside(p, { x: 216 + i * 84, y: 640, w: 74, h: 56 })) {
      dispatch({ type: 'select', item: state.inventory[i] });
      return;
    }
  }
  const h = [...HOTSPOTS].reverse().find((r) => inside(p, r));
  if (h) dispatch({ type: 'hotspot', id: h.id }, p);
});

window.addEventListener('keydown', (ev) => {
  if (state.screen === 'title' && (ev.key === 'Enter' || ev.key === ' ')) { dispatch({ type: 'start' }); return; }
  if (ev.key === 'Escape') dispatch({ type: 'closePanel' });
  else if (ev.key === 'h' || ev.key === 'H') dispatch({ type: 'hint' });
  else if (state.panel === 'safe' && /^[0-9]$/.test(ev.key)) dispatch({ type: 'safeDigit', digit: ev.key });
  else if (state.panel === 'safe' && ev.key === 'Backspace') dispatch({ type: 'safeClear' });
});

function drawRoom(t) {
  drawBackdrop(ctx, state, t);
  drawWindow(ctx, t);
  drawPainting(ctx, state, t);
  drawShelfAndClock(ctx, state, t);
  drawSafe(ctx, state);
  drawDesk(ctx, state);
  drawAstrolabe(ctx, state, t);
  drawDoor(ctx, state, t);
  drawProps(ctx, state, t);
  if (hoverHotspot && !state.panel) {
    const h = HOTSPOTS.find((r) => r.id === hoverHotspot);
    ctx.strokeStyle = 'rgba(238,194,122,0.85)'; ctx.lineWidth = 3; ctx.setLineDash([8, 6]);
    ctx.strokeRect(h.x, h.y, h.w, h.h); ctx.setLineDash([]);
    ctx.font = 'bold 17px Georgia, serif';
    const w = ctx.measureText(h.label).width + 28;
    ctx.fillStyle = 'rgba(6,22,28,0.92)';
    ctx.beginPath(); ctx.roundRect(h.x + h.w / 2 - w / 2, h.y - 40, w, 32, 9); ctx.fill();
    ctx.fillStyle = '#f4e6c4'; ctx.textAlign = 'center';
    ctx.fillText(h.label, h.x + h.w / 2, h.y - 18);
  }
  drawInventory(ctx, state, hoverItem);
  const left = tideLeft(state, performance.now(), TIDE_SECONDS);
  drawHud(ctx, state, t, 1 - left / TIDE_SECONDS);
  drawPanel(ctx, state, t);
}

function frame(t) {
  ctx.save();
  if (state.shake > 0) {
    ctx.translate(Math.sin(t / 18) * 6 * state.shake, 0);
    state.shake = Math.max(0, state.shake - 0.04);
  }
  if (state.screen === 'title') drawTitle(ctx, t);
  else if (state.screen === 'escaped') drawEscaped(ctx, state, t);
  else drawRoom(t);
  ctx.restore();
  sparkles = sparkles.filter((sp) => t - sp.born < 750);
  for (const sp of sparkles) {
    const age = (t - sp.born) / 1000;
    ctx.fillStyle = `rgba(255,225,150,${1 - age / 0.75})`;
    ctx.beginPath();
    ctx.arc(sp.x + sp.vx * age, sp.y + sp.vy * age + 130 * age * age, 3.2, 0, Math.PI * 2);
    ctx.fill();
  }
  if (state.screen === 'room' && t - lastSea > 9000) { lastSea = t; sfx.sea(); }
  requestAnimationFrame(frame);
}

// --- Screenshot scenes: real rules played forward, never staged art. ---
function play(actions) {
  for (const a of actions) applyAction(state, a);
}
const SOLVE_TO_DIAL = [
  { type: 'start', at: 0 },
  { type: 'hotspot', id: 'rug' }, { type: 'hotspot', id: 'drawer' },
  { type: 'hotspot', id: 'desk' }, { type: 'closePanel' },
  { type: 'hotspot', id: 'painting' }, { type: 'closePanel' },
  { type: 'hotspot', id: 'barrel' }, { type: 'hotspot', id: 'shelf' },
  { type: 'hotspot', id: 'safe' },
  { type: 'safeDigit', digit: '4' }, { type: 'safeDigit', digit: '1' },
  { type: 'safeDigit', digit: '7' }, { type: 'safeDigit', digit: '3' },
  { type: 'closePanel' },
];
const shot = new URLSearchParams(location.search).get('shot');
if (shot === 'cover') {
  play(SOLVE_TO_DIAL);
  play([{ type: 'hotspot', id: 'astrolabe' }, { type: 'closePanel' }]);
  state.message = 'Safe open, crank fitted — now wake the astrolabe.';
} else if (shot === 'keypad') {
  play(SOLVE_TO_DIAL.slice(0, -6));
  play([{ type: 'hotspot', id: 'safe' }, { type: 'safeDigit', digit: '4' }, { type: 'safeDigit', digit: '1' }]);
} else if (shot === 'dial') {
  play(SOLVE_TO_DIAL);
  play([
    { type: 'hotspot', id: 'astrolabe' },
    { type: 'dialTurn', ring: 1 }, { type: 'dialTurn', ring: 1 },
    { type: 'dialTurn', ring: 2 },
  ]);
} else if (shot === 'door') {
  play(SOLVE_TO_DIAL);
  play([
    { type: 'hotspot', id: 'astrolabe' },
    { type: 'dialTurn', ring: 1 }, { type: 'dialTurn', ring: 1 },
    { type: 'dialTurn', ring: 1 }, { type: 'dialTurn', ring: 1 },
    { type: 'dialTurn', ring: 1 }, { type: 'dialTurn', ring: 2 },
    { type: 'dialTurn', ring: 2 }, { type: 'dialTurn', ring: 2 },
    { type: 'dialTurn', ring: 2 },
    { type: 'closePanel' },
    { type: 'select', item: 'oilCan' }, { type: 'hotspot', id: 'door' },
    { type: 'select', item: 'gear' }, { type: 'hotspot', id: 'door' },
    { type: 'doorSymbol', slot: 0 }, { type: 'doorSymbol', slot: 1 },
    { type: 'doorSymbol', slot: 1 }, { type: 'doorSymbol', slot: 2 },
    { type: 'doorSymbol', slot: 2 }, { type: 'doorSymbol', slot: 2 },
  ]);
  state.message = 'Wave, moon, key — turn the silver key.';
}
requestAnimationFrame(frame);
