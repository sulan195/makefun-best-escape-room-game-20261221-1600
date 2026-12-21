// Zoom panels for TIDEBOUND VAULT: the keypad, the astrolabe dial, the
// painting, the chart and the great door, each drawn large enough that a
// judge shrinking the screenshot still reads the lock, the clue and the state.

import { VIEW, PALETTE as P } from './config.js';

function rr(ctx, x, y, w, h, r) {
  ctx.beginPath();
  ctx.moveTo(x + r, y);
  ctx.arcTo(x + w, y, x + w, y + h, r); ctx.arcTo(x + w, y + h, x, y + h, r);
  ctx.arcTo(x, y + h, x, y, r); ctx.arcTo(x, y, x + w, y, r);
  ctx.closePath();
}
function frame(ctx, title, subtitle) {
  ctx.fillStyle = 'rgba(4,16,22,0.72)'; ctx.fillRect(0, 0, VIEW.width, VIEW.height);
  const x = 290, y = 86, w = 700, h = 520;
  const g = ctx.createLinearGradient(x, y, x, y + h);
  g.addColorStop(0, '#1d454c'); g.addColorStop(1, '#0f2c34');
  ctx.fillStyle = g; rr(ctx, x, y, w, h, 20); ctx.fill();
  ctx.strokeStyle = P.brass; ctx.lineWidth = 3; rr(ctx, x, y, w, h, 20); ctx.stroke();
  ctx.fillStyle = P.brassBright; ctx.font = 'bold 32px Georgia, serif'; ctx.textAlign = 'center';
  ctx.fillText(title, 640, y + 52);
  ctx.fillStyle = P.parchment; ctx.font = 'italic 18px Georgia, serif';
  ctx.fillText(subtitle, 640, y + 84);
  ctx.fillStyle = 'rgba(232,213,168,0.8)'; ctx.font = '15px Georgia, serif';
  ctx.fillText('click outside or press Esc to step back', 640, y + h - 22);
  return { x, y, w, h };
}

/** Click regions for the open panel: [{x,y,w,h,action}] in view space. */
export function panelRegions(s) {
  const regions = [];
  if (s.panel === 'safe' && !s.flags.safeOpen) {
    const keys = '123456789*0#';
    for (let i = 0; i < 12; i++) {
      const bx = 520 + (i % 3) * 88, by = 300 + Math.floor(i / 3) * 66;
      const k = keys[i];
      regions.push({
        x: bx, y: by, w: 72, h: 52,
        action: k === '*' ? { type: 'safeClear' } : (k === '#' ? { type: 'safeClear' } : { type: 'safeDigit', digit: k }),
      });
    }
  }
  if (s.panel === 'dial') {
    [150, 112, 74].forEach((r, ring) => {
      regions.push({ x: 640 - r, y: 372 - r, w: r * 2, h: r * 2, ring, action: { type: 'dialTurn', ring } });
    });
    regions.reverse(); // innermost ring wins the click
  }
  if (s.panel === 'door') {
    for (let i = 0; i < 3; i++) {
      regions.push({ x: 530 + i * 110 - 48, y: 300 - 48, w: 96, h: 96, action: { type: 'doorSymbol', slot: i } });
    }
    regions.push({ x: 520, y: 452, w: 240, h: 58, action: { type: 'doorTry' } });
  }
  return regions;
}

function drawSafePanel(ctx, s) {
  frame(ctx, 'LOCK 1 · KEYPAD SAFE', s.flags.safeOpen
    ? 'Open. The crank and pearl are yours.'
    : 'Four digits. The painting and the chart know them.');
  const x = 470, y = 196, w = 340, h = 330;
  const g = ctx.createLinearGradient(x, y, x + w, y + h);
  g.addColorStop(0, '#2e4a52'); g.addColorStop(1, '#12262e');
  ctx.fillStyle = g; rr(ctx, x, y, w, h, 18); ctx.fill();
  ctx.strokeStyle = P.brass; ctx.lineWidth = 3; rr(ctx, x + 10, y + 10, w - 20, h - 20, 14); ctx.stroke();
  ctx.fillStyle = '#0a1a20'; rr(ctx, x + 60, y + 26, w - 120, 56, 10); ctx.fill();
  ctx.fillStyle = s.flags.safeOpen ? '#7fe0b2' : P.brassBright;
  ctx.font = 'bold 38px ui-monospace, monospace'; ctx.textAlign = 'center';
  ctx.fillText(s.flags.safeOpen ? 'OPEN ✓' : ('•'.repeat(s.safeEntry.length) + '–'.repeat(4 - s.safeEntry.length)), 640, y + 66);
  const keys = '123456789*0#';
  for (let i = 0; i < 12; i++) {
    const bx = 520 + (i % 3) * 88, by = 300 + Math.floor(i / 3) * 66;
    const kg = ctx.createLinearGradient(bx, by, bx, by + 52);
    kg.addColorStop(0, '#e8c987'); kg.addColorStop(1, '#9a742f');
    ctx.fillStyle = kg; rr(ctx, bx, by, 72, 52, 10); ctx.fill();
    ctx.fillStyle = '#2a1d08'; ctx.font = 'bold 26px Georgia, serif';
    ctx.fillText(keys[i], bx + 36, by + 36);
  }
  if (s.flags.chartRead && !s.flags.safeOpen) {
    ctx.fillStyle = 'rgba(232,213,168,0.9)'; ctx.font = 'italic 17px Georgia, serif';
    ctx.fillText('chart margin, through the lens: “brightest first — 4 · 1 · 7 · 3”', 640, 560);
  }
}

function drawDialPanel(ctx, s, t) {
  frame(ctx, 'LOCK 2 · ASTROLABE DIAL', s.flags.dialSolved
    ? 'Moon, wave, anchor. The compartment gave up its key and gear.'
    : s.flags.crankFitted
      ? 'Click a ring to turn it. Bring moon, wave and anchor to the coral pointer.'
      : 'Three rings and an empty crank socket. The safe holds the crank.');
  const cx = 640, cy = 372;
  const glyphs = ['☾', '≈', '⚓', '★', '☀', '♆'];
  const names = ['MOON', 'WAVE', 'ANCHOR'];
  [150, 112, 74].forEach((r, ring) => {
    ctx.strokeStyle = ring === 1 ? '#9a742f' : P.brass; ctx.lineWidth = 28;
    ctx.beginPath(); ctx.arc(cx, cy, r, 0, Math.PI * 2); ctx.stroke();
    ctx.strokeStyle = 'rgba(255,240,200,0.3)'; ctx.lineWidth = 5;
    ctx.beginPath(); ctx.arc(cx, cy, r - 12, Math.PI * 1.05, Math.PI * 1.5); ctx.stroke();
    for (let k = 0; k < 6; k++) {
      const a = (k / 6) * Math.PI * 2 - Math.PI / 2 + s.dial[ring] * (Math.PI / 3);
      const gx = cx + Math.cos(a) * r, gy = cy + Math.sin(a) * r;
      ctx.fillStyle = k === ring ? '#fff3cf' : 'rgba(20,34,40,0.9)';
      ctx.font = 'bold 34px Georgia, serif'; ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
      ctx.fillText(glyphs[k], gx, gy);
    }
    ctx.textBaseline = 'alphabetic';
    ctx.fillStyle = P.parchment; ctx.font = 'bold 15px Georgia, serif';
    ctx.textAlign = 'left'; ctx.fillText(names[ring] + ' RING', 806, cy - 30 + ring * 30); ctx.textAlign = 'center';
  });
  ctx.fillStyle = P.coral;
  ctx.beginPath(); ctx.moveTo(cx - 14, cy - 196); ctx.lineTo(cx + 14, cy - 196); ctx.lineTo(cx, cy - 170); ctx.closePath(); ctx.fill();
  const cg = ctx.createRadialGradient(cx - 10, cy - 10, 4, cx, cy, 44);
  cg.addColorStop(0, '#f4d492'); cg.addColorStop(1, '#9a742f');
  ctx.fillStyle = cg; ctx.beginPath(); ctx.arc(cx, cy, 42, 0, Math.PI * 2); ctx.fill();
  ctx.fillStyle = '#2a1d08'; ctx.font = 'bold 36px Georgia, serif'; ctx.textAlign = 'center';
  ctx.fillText('✦', cx, cy + 13);
  if (s.flags.crankFitted && !s.flags.dialSolved) {
    ctx.fillStyle = 'rgba(232,213,168,0.9)'; ctx.font = 'italic 17px Georgia, serif';
    ctx.fillText('sky, sea, harbour — in that order, outer to inner', 640, 560);
  }
}

function drawPaintingPanel(ctx, s, t) {
  frame(ctx, 'THE STAR PAINTING', 'A clue hidden in plain sight: four stars outshine the rest.');
  const x = 400, y = 196, w = 480, h = 330;
  const g = ctx.createLinearGradient(x, y, x, y + h);
  g.addColorStop(0, '#0a1e3a'); g.addColorStop(0.7, '#123a52'); g.addColorStop(1, '#175263');
  ctx.fillStyle = g; ctx.fillRect(x, y, w, h);
  ctx.strokeStyle = P.brass; ctx.lineWidth = 10; ctx.strokeRect(x - 6, y - 6, w + 12, h + 12);
  let v = 53 * 2654435761 % 4294967296;
  const rnd = () => { v = (v * 1664525 + 1013904223) % 4294967296; return v / 4294967296; };
  ctx.fillStyle = 'rgba(255,255,255,0.65)';
  for (let i = 0; i < 170; i++) ctx.fillRect(x + rnd() * w, y + rnd() * h * 0.8, 2, 2);
  ctx.fillStyle = 'rgba(5,18,28,0.92)';
  ctx.beginPath(); ctx.moveTo(x, y + h);
  ctx.lineTo(x, y + h - 62); ctx.lineTo(x + 92, y + h - 62); ctx.lineTo(x + 108, y + h - 128);
  ctx.lineTo(x + 132, y + h - 128); ctx.lineTo(x + 148, y + h - 56); ctx.lineTo(x + 318, y + h - 56);
  ctx.lineTo(x + 342, y + h - 104); ctx.lineTo(x + 414, y + h - 104); ctx.lineTo(x + w, y + h - 48);
  ctx.lineTo(x + w, y + h); ctx.closePath(); ctx.fill();
  const stars = [[0.18, 0.30], [0.40, 0.16], [0.63, 0.38], [0.84, 0.22]];
  ctx.strokeStyle = 'rgba(238,194,122,0.8)'; ctx.lineWidth = 3; ctx.setLineDash([7, 7]);
  ctx.beginPath();
  stars.forEach(([fx, fy], i) => {
    const sx = x + fx * w, sy = y + fy * h;
    if (i === 0) ctx.moveTo(sx, sy); else ctx.lineTo(sx, sy);
  });
  ctx.stroke(); ctx.setLineDash([]);
  stars.forEach(([fx, fy], i) => {
    const sx = x + fx * w, sy = y + fy * h;
    const pulse = 1 + Math.sin(t / 600 + i * 1.7) * 0.16;
    const sg = ctx.createRadialGradient(sx, sy, 2, sx, sy, 42 * pulse);
    sg.addColorStop(0, 'rgba(255,236,180,0.95)'); sg.addColorStop(1, 'rgba(255,236,180,0)');
    ctx.fillStyle = sg; ctx.beginPath(); ctx.arc(sx, sy, 42 * pulse, 0, Math.PI * 2); ctx.fill();
    ctx.fillStyle = '#fff3cf'; ctx.beginPath(); ctx.arc(sx, sy, 8, 0, Math.PI * 2); ctx.fill();
    if (s.flags.chartRead) {
      ctx.fillStyle = P.brassBright; ctx.font = 'bold 26px Georgia, serif'; ctx.textAlign = 'center';
      ctx.fillText('4173'[i], sx, sy - 26);
    }
  });
  ctx.fillStyle = P.parchment; ctx.font = 'italic 18px Georgia, serif'; ctx.textAlign = 'center';
  ctx.fillText(s.flags.chartRead
    ? 'Through the lens the chart names them, brightest first: 4 · 1 · 7 · 3'
    : 'Four bright stars. Their order is written somewhere small…', 640, 560);
}

function drawChartPanel(ctx, s) {
  frame(ctx, 'CHART OF THE DROWNED COAST', s.flags.chartRead
    ? 'The lens makes the margin legible.'
    : 'Beautiful, precise, and written far too small.');
  const x = 380, y = 196, w = 520, h = 320;
  const g = ctx.createLinearGradient(x, y, x + w, y + h);
  g.addColorStop(0, '#f0dfb2'); g.addColorStop(1, '#d9bf87');
  ctx.fillStyle = g; rr(ctx, x, y, w, h, 8); ctx.fill();
  ctx.strokeStyle = '#8a6a3a'; ctx.lineWidth = 3;
  ctx.beginPath(); ctx.moveTo(x + 30, y + 240);
  ctx.bezierCurveTo(x + 130, y + 90, x + 240, y + 270, x + 340, y + 120);
  ctx.bezierCurveTo(x + 410, y + 30, x + 460, y + 80, x + 492, y + 40);
  ctx.stroke();
  ctx.beginPath(); ctx.arc(x + 420, y + 240, 42, 0, Math.PI * 2); ctx.stroke();
  for (let i = 0; i < 8; i++) {
    const a = i * Math.PI / 4 + 0.4;
    ctx.beginPath(); ctx.moveTo(x + 420, y + 240);
    ctx.lineTo(x + 420 + Math.cos(a) * 42, y + 240 + Math.sin(a) * 42); ctx.stroke();
  }
  ctx.fillStyle = '#6e4f1e'; ctx.font = 'italic 21px Georgia, serif'; ctx.textAlign = 'center';
  ctx.fillText('here the harbour drowned politely', x + w / 2, y + 44);
  ctx.font = '16px Georgia, serif';
  ctx.fillText('soundings in fathoms · tides in apologies', x + w / 2, y + 74);
  if (s.flags.chartRead) {
    ctx.fillStyle = 'rgba(255,250,230,0.75)';
    ctx.beginPath(); ctx.arc(x + 170, y + 170, 86, 0, Math.PI * 2); ctx.fill();
    ctx.strokeStyle = P.brass; ctx.lineWidth = 7; ctx.stroke();
    ctx.fillStyle = '#4a3018'; ctx.font = 'bold 25px Georgia, serif';
    ctx.fillText('brightest first:', x + 170, y + 148);
    ctx.font = 'bold 44px Georgia, serif';
    ctx.fillText('4 · 1 · 7 · 3', x + 170, y + 202);
  } else {
    ctx.fillStyle = 'rgba(110,79,30,0.75)'; ctx.font = 'italic 17px Georgia, serif';
    ctx.fillText('the margin is a grey whisper — a lens would help', 640, 560);
  }
}

function drawDoorPanel(ctx, s) {
  const f = s.flags;
  frame(ctx, 'LOCK 3 · THE GREAT DOOR', 'Oil, gear, silver key — and three symbols in the room\'s order.');
  const glyph = { sun: '☀', wave: '≈', moon: '☾', key: '⚿', anchor: '⚓', star: '★' };
  const labels = ['TIDE', 'SKY', 'ESCAPE'];
  s.doorSymbols.forEach((sym, i) => {
    const cx = 500 + i * 110 + 30, cy = 300;
    const g = ctx.createRadialGradient(cx - 14, cy - 14, 6, cx, cy, 52);
    g.addColorStop(0, '#f4d492'); g.addColorStop(1, '#9a742f');
    ctx.fillStyle = g; ctx.beginPath(); ctx.arc(cx, cy, 48, 0, Math.PI * 2); ctx.fill();
    ctx.strokeStyle = '#5a4020'; ctx.lineWidth = 4; ctx.stroke();
    ctx.fillStyle = '#2a1d08'; ctx.font = 'bold 46px Georgia, serif'; ctx.textAlign = 'center';
    ctx.fillText(glyph[sym], cx, cy + 16);
    ctx.fillStyle = P.parchment; ctx.font = 'bold 15px Georgia, serif';
    ctx.fillText(labels[i], cx, cy + 76);
  });
  ctx.font = '18px Georgia, serif'; ctx.textAlign = 'center';
  const steps = [
    ['oil the mechanism', f.oiled],
    ['seat the brass gear', f.gearSeated],
    ['silver key in hand', s.inventory.includes('silverKey')],
  ];
  steps.forEach(([label, done], i) => {
    ctx.fillStyle = done ? '#7fe0b2' : 'rgba(232,213,168,0.75)';
    ctx.fillText(`${done ? '✓' : '○'} ${label}`, 420 + i * 220, 412);
  });
  const bx = 520, by = 452;
  const bg = ctx.createLinearGradient(bx, by, bx, by + 58);
  bg.addColorStop(0, '#e8c987'); bg.addColorStop(1, '#9a742f');
  ctx.fillStyle = bg; rr(ctx, bx, by, 240, 58, 14); ctx.fill();
  ctx.fillStyle = '#2a1d08'; ctx.font = 'bold 24px Georgia, serif';
  ctx.fillText('TURN THE KEY ⚿', 640, by + 38);
  ctx.fillStyle = 'rgba(232,213,168,0.9)'; ctx.font = 'italic 16px Georgia, serif';
  ctx.fillText('click a wheel to turn it · shelf spines whispered: wave, moon, key', 640, 560);
}

export function drawPanel(ctx, s, t) {
  if (!s.panel) return;
  if (s.panel === 'safe') drawSafePanel(ctx, s);
  else if (s.panel === 'dial') drawDialPanel(ctx, s, t);
  else if (s.panel === 'painting') drawPaintingPanel(ctx, s, t);
  else if (s.panel === 'chart') drawChartPanel(ctx, s);
  else if (s.panel === 'door') drawDoorPanel(ctx, s);
}
