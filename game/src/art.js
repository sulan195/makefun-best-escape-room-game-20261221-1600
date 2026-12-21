// Painterly canvas art for TIDEBOUND VAULT: layered gradients, stone and wood
// texture, lantern glow, rising water. Everything is drawn by the game's own
// code — no images, no network — so screenshots are real renders of this file.

import { VIEW, PALETTE as P, ITEMS } from './config.js';
import { objective } from './state.js';

function grad(ctx, x0, y0, x1, y1, stops) {
  const g = ctx.createLinearGradient(x0, y0, x1, y1);
  for (const [o, c] of stops) g.addColorStop(o, c);
  return g;
}
function rr(ctx, x, y, w, h, r) {
  ctx.beginPath();
  ctx.moveTo(x + r, y);
  ctx.arcTo(x + w, y, x + w, y + h, r); ctx.arcTo(x + w, y + h, x, y + h, r);
  ctx.arcTo(x, y + h, x, y, r); ctx.arcTo(x, y, x + w, y, r);
  ctx.closePath();
}
// Deterministic speckle so texture is identical every frame (no flicker).
function speckle(ctx, x, y, w, h, n, colour, alpha, seed = 7) {
  let v = seed * 2654435761 % 4294967296;
  const rnd = () => { v = (v * 1664525 + 1013904223) % 4294967296; return v / 4294967296; };
  ctx.save(); ctx.globalAlpha = alpha; ctx.fillStyle = colour;
  for (let i = 0; i < n; i++) ctx.fillRect(x + rnd() * w, y + rnd() * h, 2, 2);
  ctx.restore();
}
function shadow(ctx, x, y, w, h, a = 0.35) {
  ctx.save(); ctx.globalAlpha = a; ctx.fillStyle = '#04141a';
  ctx.beginPath(); ctx.ellipse(x, y, w, h, 0, 0, Math.PI * 2); ctx.fill(); ctx.restore();
}

export function drawBackdrop(ctx, s, t) {
  ctx.fillStyle = grad(ctx, 0, 0, 0, VIEW.height, [[0, '#0d2a33'], [0.62, P.stone], [1, '#0a2029']]);
  ctx.fillRect(0, 0, VIEW.width, VIEW.height);
  // Stone courses with mortar lines and per-block shading.
  for (let row = 0; row < 9; row++) {
    const y = 40 + row * 62, off = row % 2 ? 60 : 0;
    for (let x = -60 + off; x < VIEW.width; x += 150) {
      const tone = 0.9 + ((row * 7 + x / 150) % 3) * 0.08;
      ctx.fillStyle = `rgba(${Math.round(34 * tone)},${Math.round(78 * tone)},${Math.round(84 * tone)},0.55)`;
      rr(ctx, x + 3, y + 3, 144, 56, 6); ctx.fill();
      ctx.strokeStyle = 'rgba(4,20,26,0.5)'; ctx.lineWidth = 2; ctx.stroke();
    }
  }
  speckle(ctx, 0, 30, VIEW.width, 560, 900, '#9fd8d2', 0.05, 11);
  speckle(ctx, 0, 30, VIEW.width, 560, 700, '#04141a', 0.16, 23);
  // Damp stains bleeding down the stone + a cold shaft from the window.
  for (let i = 0; i < 7; i++) {
    const sx = 120 + i * 175, sw = 46 + (i % 3) * 26;
    const sg2 = ctx.createLinearGradient(sx, 40, sx, 560);
    sg2.addColorStop(0, 'rgba(6,26,30,0.34)'); sg2.addColorStop(1, 'rgba(6,26,30,0)');
    ctx.fillStyle = sg2;
    ctx.beginPath(); ctx.ellipse(sx, 300, sw, 270, 0, 0, Math.PI * 2); ctx.fill();
  }
  const shaft = ctx.createLinearGradient(160, 120, 620, 620);
  shaft.addColorStop(0, 'rgba(190,225,235,0.13)'); shaft.addColorStop(1, 'rgba(190,225,235,0)');
  ctx.fillStyle = shaft;
  ctx.beginPath(); ctx.moveTo(96, 110); ctx.lineTo(236, 110); ctx.lineTo(660, 640); ctx.lineTo(300, 640); ctx.closePath(); ctx.fill();
  speckle(ctx, 0, 0, VIEW.width, VIEW.height, 2600, '#000000', 0.05, 131);
  speckle(ctx, 0, 0, VIEW.width, VIEW.height, 1500, '#cfe8e2', 0.035, 137);
  // Floor: wet planks converging, with sheen.
  ctx.fillStyle = grad(ctx, 0, 590, 0, 720, [[0, '#4a3421'], [1, '#241708']]);
  ctx.fillRect(0, 590, VIEW.width, 130);
  ctx.strokeStyle = 'rgba(0,0,0,0.45)'; ctx.lineWidth = 2;
  for (let i = 0; i <= 10; i++) {
    ctx.beginPath(); ctx.moveTo(i * 128, 590); ctx.lineTo(i * 150 - 90, 720); ctx.stroke();
  }
  for (let y = 612; y < 720; y += 26) { ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(VIEW.width, y); ctx.stroke(); }
  speckle(ctx, 0, 590, VIEW.width, 120, 500, '#e8d5a8', 0.05, 31);
  // Rising tide water over the floorboards.
  const rise = s.screen === 'room' ? Math.min(46, (t / 1000) * 0.12) : 18;
  const wy = 668 - rise;
  ctx.fillStyle = grad(ctx, 0, wy, 0, 720, [[0, 'rgba(63,167,160,0.34)'], [1, 'rgba(10,60,70,0.62)']]);
  ctx.beginPath(); ctx.moveTo(0, wy);
  for (let x = 0; x <= VIEW.width; x += 32) ctx.lineTo(x, wy + Math.sin(x / 90 + t / 700) * 3);
  ctx.lineTo(VIEW.width, 720); ctx.lineTo(0, 720); ctx.closePath(); ctx.fill();
  ctx.strokeStyle = 'rgba(180,240,232,0.5)'; ctx.lineWidth = 2;
  ctx.beginPath();
  for (let x = 0; x <= VIEW.width; x += 32) {
    const y = wy + Math.sin(x / 90 + t / 700) * 3;
    if (x === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
  }
  ctx.stroke();
}

export function drawWindow(ctx, t) {
  const x = 86, y = 96, w = 158, h = 286;
  shadow(ctx, x + w / 2, y + h + 26, 110, 16);
  ctx.fillStyle = grad(ctx, x, y, x, y + h, [[0, '#0b2438'], [0.55, '#14425c'], [1, '#1d6a72']]);
  ctx.beginPath();
  ctx.moveTo(x, y + h); ctx.lineTo(x, y + 70);
  ctx.quadraticCurveTo(x + w / 2, y - 46, x + w, y + 70);
  ctx.lineTo(x + w, y + h); ctx.closePath(); ctx.fill();
  ctx.save(); ctx.clip();
  // Moon, stars, sea with moving glints, distant harbour lights.
  const mg = ctx.createRadialGradient(x + 108, y + 74, 4, x + 108, y + 74, 60);
  mg.addColorStop(0, 'rgba(240,246,230,0.95)'); mg.addColorStop(0.35, 'rgba(207,216,220,0.5)'); mg.addColorStop(1, 'rgba(207,216,220,0)');
  ctx.fillStyle = mg; ctx.fillRect(x, y, w, 180);
  ctx.fillStyle = '#eef3e4'; ctx.beginPath(); ctx.arc(x + 108, y + 74, 21, 0, Math.PI * 2); ctx.fill();
  ctx.fillStyle = 'rgba(160,175,180,0.5)';
  ctx.beginPath(); ctx.arc(x + 100, y + 66, 5, 0, Math.PI * 2); ctx.arc(x + 116, y + 84, 4, 0, Math.PI * 2); ctx.fill();
  speckle(ctx, x, y, w, 150, 70, '#ffffff', 0.8, 41);
  ctx.fillStyle = 'rgba(8,44,58,0.85)'; ctx.fillRect(x, y + 196, w, h - 196);
  ctx.strokeStyle = 'rgba(190,240,235,0.65)'; ctx.lineWidth = 2;
  for (let i = 0; i < 9; i++) {
    const yy = y + 206 + i * 10, len = 14 + (i % 3) * 12;
    const xx = x + 18 + ((i * 37 + Math.sin(t / 900 + i) * 8) % 110);
    ctx.beginPath(); ctx.moveTo(xx, yy); ctx.lineTo(xx + len, yy); ctx.stroke();
  }
  ctx.fillStyle = '#ffd98a';
  for (let i = 0; i < 5; i++) { ctx.beginPath(); ctx.arc(x + 16 + i * 32, y + 192, 2.4, 0, Math.PI * 2); ctx.fill(); }
  ctx.restore();
  ctx.strokeStyle = P.woodDark; ctx.lineWidth = 12;
  ctx.beginPath();
  ctx.moveTo(x, y + h); ctx.lineTo(x, y + 70);
  ctx.quadraticCurveTo(x + w / 2, y - 46, x + w, y + 70);
  ctx.lineTo(x + w, y + h); ctx.stroke();
  ctx.lineWidth = 7; ctx.strokeStyle = P.wood;
  ctx.beginPath(); ctx.moveTo(x + w / 2, y + 8); ctx.lineTo(x + w / 2, y + h); ctx.stroke();
  ctx.beginPath(); ctx.moveTo(x, y + 168); ctx.lineTo(x + w, y + 168); ctx.stroke();
  ctx.fillStyle = P.woodDark; ctx.fillRect(x - 14, y + h, w + 28, 16);
}

export function drawPainting(ctx, s, t) {
  const x = 312, y = 92, w = 226, h = 166;
  shadow(ctx, x + w / 2, y + h + 18, 130, 13, 0.3);
  ctx.fillStyle = grad(ctx, x, y, x + w, y + h, [[0, '#8a6428'], [0.5, P.brass], [1, '#6e4f1e']]);
  rr(ctx, x - 12, y - 12, w + 24, h + 24, 8); ctx.fill();
  ctx.fillStyle = grad(ctx, x, y, x, y + h, [[0, '#0a1e3a'], [0.7, '#123a52'], [1, '#175263']]);
  ctx.fillRect(x, y, w, h);
  speckle(ctx, x, y, w, h, 120, '#ffffff', 0.55, 53);
  // Drowned harbour silhouette + the constellation: four bright stars.
  ctx.fillStyle = 'rgba(5,18,28,0.9)';
  ctx.beginPath(); ctx.moveTo(x, y + h);
  ctx.lineTo(x, y + h - 34); ctx.lineTo(x + 44, y + h - 34); ctx.lineTo(x + 52, y + h - 66);
  ctx.lineTo(x + 64, y + h - 66); ctx.lineTo(x + 72, y + h - 30); ctx.lineTo(x + 150, y + h - 30);
  ctx.lineTo(x + 162, y + h - 54); ctx.lineTo(x + 196, y + h - 54); ctx.lineTo(x + w, y + h - 26);
  ctx.lineTo(x + w, y + h); ctx.closePath(); ctx.fill();
  const stars = [[0.18, 0.30], [0.40, 0.16], [0.63, 0.38], [0.84, 0.22]];
  ctx.strokeStyle = 'rgba(238,194,122,0.75)'; ctx.lineWidth = 2; ctx.setLineDash([5, 5]);
  ctx.beginPath();
  stars.forEach(([fx, fy], i) => {
    const sx = x + fx * w, sy = y + fy * h;
    if (i === 0) ctx.moveTo(sx, sy); else ctx.lineTo(sx, sy);
  });
  ctx.stroke(); ctx.setLineDash([]);
  stars.forEach(([fx, fy], i) => {
    const sx = x + fx * w, sy = y + fy * h;
    const tier = [1, 0.78, 0.58, 0.4][i];
    const pulse = tier * (1 + Math.sin(t / 600 + i * 1.7) * 0.1);
    const g = ctx.createRadialGradient(sx, sy, 1, sx, sy, 22 * pulse);
    g.addColorStop(0, 'rgba(255,236,180,0.95)'); g.addColorStop(1, 'rgba(255,236,180,0)');
    ctx.fillStyle = g; ctx.beginPath(); ctx.arc(sx, sy, 22 * pulse, 0, Math.PI * 2); ctx.fill();
    ctx.fillStyle = '#fff3cf'; ctx.beginPath(); ctx.arc(sx, sy, 1.8 + 3.4 * tier, 0, Math.PI * 2); ctx.fill();
  });
  ctx.fillStyle = P.parchment; ctx.font = 'italic 15px Georgia, serif'; ctx.textAlign = 'center';
  ctx.fillText('“the harbour that drowned politely”', x + w / 2, y + h + 34);
}

export function drawSafe(ctx, s) {
  const x = 316, y = 312, w = 150, h = 176;
  shadow(ctx, x + w / 2, y + h + 14, 95, 13);
  ctx.fillStyle = grad(ctx, x, y, x + w, y + h, [[0, '#2e4a52'], [0.5, '#1c343c'], [1, '#12262e']]);
  rr(ctx, x, y, w, h, 14); ctx.fill();
  ctx.strokeStyle = P.brass; ctx.lineWidth = 3; rr(ctx, x + 8, y + 8, w - 16, h - 16, 10); ctx.stroke();
  // Keypad: 3x4 brass buttons, display showing entry dots.
  ctx.fillStyle = '#0a1a20'; rr(ctx, x + 28, y + 20, w - 56, 34, 6); ctx.fill();
  ctx.fillStyle = s.flags.safeOpen ? '#7fe0b2' : P.brassBright;
  ctx.font = 'bold 22px ui-monospace, monospace'; ctx.textAlign = 'center';
  ctx.fillText(s.flags.safeOpen ? 'OPEN' : ('•'.repeat(s.safeEntry.length) + '–'.repeat(4 - s.safeEntry.length)), x + w / 2, y + 45);
  for (let r = 0; r < 4; r++) for (let c = 0; c < 3; c++) {
    const bx = x + 30 + c * 36, by = y + 66 + r * 26;
    ctx.fillStyle = grad(ctx, bx, by, bx, by + 20, [[0, '#e8c987'], [1, '#9a742f']]);
    rr(ctx, bx, by, 28, 20, 5); ctx.fill();
    ctx.fillStyle = '#2a1d08'; ctx.font = 'bold 13px Georgia, serif';
    ctx.fillText('123456789*0#'[r * 3 + c], bx + 14, by + 15);
  }
  ctx.fillStyle = P.parchment; ctx.font = 'bold 14px Georgia, serif';
  ctx.fillText('KEYPAD SAFE', x + w / 2, y + h + 24);
}

export function drawDesk(ctx, s) {
  const x = 500, y = 386;
  shadow(ctx, x + 135, y + 150, 160, 16);
  ctx.fillStyle = grad(ctx, x, y, x, y + 130, [[0, '#6e4a2c'], [1, '#3c2817']]);
  rr(ctx, x, y + 34, 270, 96, 8); ctx.fill();
  ctx.fillStyle = grad(ctx, x - 12, y, x - 12, y + 40, [[0, '#8a5f36'], [1, '#54381e']]);
  rr(ctx, x - 12, y, 294, 42, 8); ctx.fill();
  speckle(ctx, x, y, 270, 130, 260, '#2a1a0c', 0.25, 61);
  // Star chart parchment with coast lines and compass rose.
  ctx.save(); ctx.translate(x + 92, y - 6); ctx.rotate(-0.05);
  ctx.fillStyle = grad(ctx, -78, -44, 78, 44, [[0, '#f0dfb2'], [1, '#d9bf87']]);
  rr(ctx, -78, -44, 156, 88, 4); ctx.fill();
  ctx.strokeStyle = '#8a6a3a'; ctx.lineWidth = 2;
  ctx.beginPath(); ctx.moveTo(-70, 26);
  ctx.bezierCurveTo(-34, -18, 6, 30, 40, -8); ctx.bezierCurveTo(56, -26, 66, -14, 72, -30);
  ctx.stroke();
  ctx.beginPath(); ctx.arc(48, 22, 13, 0, Math.PI * 2); ctx.stroke();
  for (let i = 0; i < 4; i++) {
    const a = i * Math.PI / 2 + 0.4;
    ctx.beginPath(); ctx.moveTo(48, 22);
    ctx.lineTo(48 + Math.cos(a) * 13, 22 + Math.sin(a) * 13); ctx.stroke();
  }
  ctx.fillStyle = '#6e4f1e'; ctx.font = 'italic 12px Georgia, serif'; ctx.textAlign = 'center';
  ctx.fillText('chart of the drowned coast', 0, -30);
  ctx.restore();
  // Candle, inkwell, stacked books.
  ctx.fillStyle = '#e8d5a8'; ctx.fillRect(x + 226, y - 22, 12, 30);
  const cg = ctx.createRadialGradient(x + 232, y - 30, 2, x + 232, y - 30, 34);
  cg.addColorStop(0, 'rgba(255,205,120,0.9)'); cg.addColorStop(1, 'rgba(255,205,120,0)');
  ctx.fillStyle = cg; ctx.beginPath(); ctx.arc(x + 232, y - 30, 34, 0, Math.PI * 2); ctx.fill();
  ctx.fillStyle = '#ffb85c'; ctx.beginPath(); ctx.ellipse(x + 232, y - 29, 4, 8, 0, 0, Math.PI * 2); ctx.fill();
  const bookCols = ['#7a3b2e', '#2e5a52', '#31456e'];
  bookCols.forEach((c, i) => {
    ctx.fillStyle = c; rr(ctx, x + 176, y + 18 - i * 13, 58 - i * 6, 12, 3); ctx.fill();
    ctx.fillStyle = 'rgba(238,194,122,0.8)'; ctx.fillRect(x + 182, y + 22 - i * 13, 30, 2);
  });
  // Drawer front with wave-stamped keyhole.
  const dx = x + 48, dy = y + 62;
  ctx.fillStyle = s.flags.drawerOpen ? '#241708' : grad(ctx, dx, dy, dx, dy + 52, [[0, '#7a5330'], [1, '#4a3018']]);
  rr(ctx, dx, dy, 174, 52, 6); ctx.fill();
  ctx.strokeStyle = P.brass; ctx.lineWidth = 2; rr(ctx, dx + 6, dy + 6, 162, 40, 5); ctx.stroke();
  ctx.fillStyle = P.brassBright; ctx.beginPath(); ctx.arc(dx + 87, dy + 24, 8, 0, Math.PI * 2); ctx.fill();
  ctx.fillStyle = '#241708'; ctx.beginPath(); ctx.arc(dx + 87, dy + 22, 3.4, 0, Math.PI * 2); ctx.fill();
  ctx.fillRect(dx + 85.4, dy + 22, 3.2, 8);
  if (s.flags.drawerOpen) {
    ctx.fillStyle = P.parchment; ctx.font = 'bold 13px Georgia, serif'; ctx.textAlign = 'center';
    ctx.fillText('lens + note taken', dx + 87, dy + 70);
  }
}

export function drawAstrolabe(ctx, s, t) {
  const cx = 884, cy = 392;
  shadow(ctx, cx, 540, 100, 15);
  ctx.fillStyle = grad(ctx, cx - 34, 470, cx + 34, 545, [[0, '#6e4a2c'], [1, '#33200f']]);
  ctx.beginPath(); ctx.moveTo(cx - 26, 470); ctx.lineTo(cx + 26, 470);
  ctx.lineTo(cx + 44, 545); ctx.lineTo(cx - 44, 545); ctx.closePath(); ctx.fill();
  const rings = [86, 64, 42];
  const glyphs = ['☾', '≈', '⚓', '★', '☀', '♆'];
  rings.forEach((r, i) => {
    ctx.strokeStyle = i === 1 ? '#9a742f' : P.brass; ctx.lineWidth = 13;
    ctx.beginPath(); ctx.arc(cx, cy, r, 0, Math.PI * 2); ctx.stroke();
    ctx.strokeStyle = 'rgba(255,240,200,0.35)'; ctx.lineWidth = 3;
    ctx.beginPath(); ctx.arc(cx, cy, r - 4, Math.PI * 1.05, Math.PI * 1.55); ctx.stroke();
    for (let k = 0; k < 6; k++) {
      const a = (k / 6) * Math.PI * 2 - Math.PI / 2 + s.dial[i] * (Math.PI / 3);
      const gx = cx + Math.cos(a) * r, gy = cy + Math.sin(a) * r;
      ctx.fillStyle = k === 0 ? '#fff3cf' : 'rgba(20,34,40,0.85)';
      ctx.font = `bold ${i === 2 ? 17 : 20}px Georgia, serif`; ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
      ctx.fillText(glyphs[k], gx, gy);
    }
    ctx.textBaseline = 'alphabetic';
  });
  ctx.fillStyle = grad(ctx, cx - 16, cy - 16, cx + 16, cy + 16, [[0, '#f4d492'], [1, '#9a742f']]);
  ctx.beginPath(); ctx.arc(cx, cy, 17, 0, Math.PI * 2); ctx.fill();
  ctx.fillStyle = '#2a1d08'; ctx.font = 'bold 17px Georgia, serif'; ctx.textAlign = 'center';
  ctx.fillText('✦', cx, cy + 6);
  // Pointer at top + crank handle when fitted.
  ctx.fillStyle = P.coral;
  ctx.beginPath(); ctx.moveTo(cx - 9, cy - 112); ctx.lineTo(cx + 9, cy - 112); ctx.lineTo(cx, cy - 94); ctx.closePath(); ctx.fill();
  if (s.flags.crankFitted) {
    const a = t / 1400;
    ctx.strokeStyle = P.brassBright; ctx.lineWidth = 7; ctx.lineCap = 'round';
    ctx.beginPath(); ctx.moveTo(cx + 96, cy + 60);
    ctx.lineTo(cx + 96 + Math.cos(a) * 26, cy + 60 + Math.sin(a) * 26); ctx.stroke();
    ctx.fillStyle = P.wood; ctx.beginPath();
    ctx.arc(cx + 96 + Math.cos(a) * 26, cy + 60 + Math.sin(a) * 26, 9, 0, Math.PI * 2); ctx.fill();
    ctx.lineCap = 'butt';
  }
  ctx.fillStyle = P.parchment; ctx.font = 'bold 14px Georgia, serif';
  ctx.fillText(s.flags.dialSolved ? 'ASTROLABE DIAL ✓' : 'ASTROLABE DIAL', cx, 566);
}

export function drawShelfAndClock(ctx, s, t) {
  const x = 1000, y = 104;
  shadow(ctx, x + 100, y + 238, 115, 13, 0.3);
  ctx.fillStyle = grad(ctx, x, y, x, y + 230, [[0, '#54381e'], [1, '#2e1c0c']]);
  rr(ctx, x, y, 200, 230, 8); ctx.fill();
  const cols = ['#7a3b2e', '#2e5a52', '#31456e', '#6e5a24', '#4a2e52', '#275263'];
  for (let shelf = 0; shelf < 3; shelf++) {
    const sy = y + 16 + shelf * 72;
    let bx = x + 14;
    for (let i = 0; i < 9 && bx < x + 176; i++) {
      const bw = 13 + ((i * 7 + shelf * 3) % 9), bh = 44 + ((i * 5 + shelf) % 12);
      ctx.fillStyle = cols[(i + shelf * 2) % cols.length];
      rr(ctx, bx, sy + 54 - bh, bw, bh, 2); ctx.fill();
      ctx.fillStyle = 'rgba(238,194,122,0.75)'; ctx.fillRect(bx + 2, sy + 60 - bh, bw - 4, 2);
      bx += bw + 3;
    }
    ctx.fillStyle = '#6e4a2c'; ctx.fillRect(x + 8, sy + 54, 184, 8);
  }
  ctx.fillStyle = P.parchment; ctx.font = 'italic 13px Georgia, serif'; ctx.textAlign = 'center';
  ctx.fillText('chart shelf', x + 100, y + 252);
  // Tide clock left of the shelf.
  const cx = 934, cy = 140;
  ctx.fillStyle = grad(ctx, cx - 46, cy - 46, cx + 46, cy + 46, [[0, '#e8d5a8'], [1, '#c8ab72']]);
  ctx.beginPath(); ctx.arc(cx, cy, 46, 0, Math.PI * 2); ctx.fill();
  ctx.strokeStyle = P.brass; ctx.lineWidth = 6; ctx.stroke();
  ctx.fillStyle = '#2a3a40'; ctx.font = 'bold 13px Georgia, serif';
  ctx.fillText('LOW', cx - 22, cy + 4); ctx.fillText('HIGH', cx + 22, cy + 4); ctx.fillText('TIDE', cx, cy + 34);
  const a = -Math.PI / 2 + (t / 60000) * Math.PI * 2;
  ctx.strokeStyle = P.coral; ctx.lineWidth = 4; ctx.lineCap = 'round';
  ctx.beginPath(); ctx.moveTo(cx, cy); ctx.lineTo(cx + Math.cos(a) * 32, cy + Math.sin(a) * 32); ctx.stroke();
  ctx.lineCap = 'butt';
  ctx.fillStyle = P.brass; ctx.beginPath(); ctx.arc(cx, cy, 6, 0, Math.PI * 2); ctx.fill();
}

export function drawDoor(ctx, s, t) {
  const x = 1024, y = 356, w = 164, h = 268;
  shadow(ctx, x + w / 2, y + h + 12, 105, 14);
  const open = s.flags.doorUnlocked;
  ctx.fillStyle = open
    ? grad(ctx, x, y, x, y + h, [[0, '#ffe9b8'], [0.6, '#f7c873'], [1, '#d98e4a']])
    : grad(ctx, x, y, x + w, y + h, [[0, '#5a4028'], [1, '#2e1c0c']]);
  ctx.beginPath();
  ctx.moveTo(x, y + h); ctx.lineTo(x, y + 64);
  ctx.quadraticCurveTo(x + w / 2, y - 40, x + w, y + 64);
  ctx.lineTo(x + w, y + h); ctx.closePath(); ctx.fill();
  if (!open) {
    ctx.save(); ctx.clip();
    for (let i = 1; i < 5; i++) {
      ctx.strokeStyle = 'rgba(0,0,0,0.4)'; ctx.lineWidth = 3;
      ctx.beginPath(); ctx.moveTo(x + i * (w / 5), y); ctx.lineTo(x + i * (w / 5), y + h); ctx.stroke();
    }
    speckle(ctx, x, y, w, h, 300, '#1a0f06', 0.3, 71);
    ctx.fillStyle = 'rgba(20,34,40,0.85)';
    [70, 150, 230].forEach((dy) => ctx.fillRect(x + 6, y + dy, w - 12, 16));
    ctx.fillStyle = P.brass;
    [70, 150, 230].forEach((dy) => {
      for (let i = 0; i < 6; i++) { ctx.beginPath(); ctx.arc(x + 20 + i * 26, y + dy + 8, 3.4, 0, Math.PI * 2); ctx.fill(); }
    });
    ctx.restore();
  } else {
    ctx.fillStyle = 'rgba(255,250,230,0.9)';
    ctx.beginPath(); ctx.arc(x + w / 2, y + 92, 30, 0, Math.PI * 2); ctx.fill();
    ctx.fillStyle = 'rgba(90,64,40,0.85)';
    ctx.beginPath(); ctx.moveTo(x + 10, y + h); ctx.lineTo(x + 62, y + 170);
    ctx.lineTo(x + 104, y + 170); ctx.lineTo(x + w - 10, y + h); ctx.closePath(); ctx.fill();
  }
  ctx.strokeStyle = '#241708'; ctx.lineWidth = 10;
  ctx.beginPath();
  ctx.moveTo(x, y + h); ctx.lineTo(x, y + 64);
  ctx.quadraticCurveTo(x + w / 2, y - 40, x + w, y + 64);
  ctx.lineTo(x + w, y + h); ctx.stroke();
  // Three symbol wheels + keyhole plate: the final lock, always visible.
  const glyph = { sun: '☀', wave: '≈', moon: '☾', key: '⚿', anchor: '⚓', star: '★' };
  s.doorSymbols.forEach((sym, i) => {
    const wx = x + 34 + i * 48, wy = y + 116;
    ctx.fillStyle = grad(ctx, wx - 20, wy - 20, wx + 20, wy + 20, [[0, '#f4d492'], [1, '#9a742f']]);
    ctx.beginPath(); ctx.arc(wx, wy, 21, 0, Math.PI * 2); ctx.fill();
    ctx.strokeStyle = '#5a4020'; ctx.lineWidth = 3; ctx.stroke();
    ctx.fillStyle = '#2a1d08'; ctx.font = 'bold 21px Georgia, serif'; ctx.textAlign = 'center';
    ctx.fillText(glyph[sym], wx, wy + 7);
  });
  ctx.fillStyle = P.brassBright; ctx.beginPath(); ctx.arc(x + w / 2, y + 178, 13, 0, Math.PI * 2); ctx.fill();
  ctx.fillStyle = '#241708'; ctx.beginPath(); ctx.arc(x + w / 2, y + 175, 4.6, 0, Math.PI * 2); ctx.fill();
  ctx.fillRect(x + w / 2 - 2.2, y + 175, 4.4, 11);
  ctx.fillStyle = P.parchment; ctx.font = 'bold 14px Georgia, serif';
  ctx.fillText(open ? 'GREAT DOOR · OPEN ✓' : 'GREAT DOOR', x + w / 2, y + h - 14);
  if (s.flags.gearSeated && !open) {
    ctx.fillStyle = '#7fe0b2'; ctx.font = 'bold 13px Georgia, serif';
    ctx.fillText('gear seated · oiled', x + w / 2, y + 208);
  }
}

export function drawProps(ctx, s, t) {
  // Rug (lifted corner once searched).
  ctx.save(); ctx.translate(595, 578);
  ctx.fillStyle = grad(ctx, -165, -26, 165, 26, [[0, '#6e2f35'], [0.5, '#8a3b3a'], [1, '#57262c']]);
  ctx.beginPath(); ctx.ellipse(0, 0, 168, 30, 0, 0, Math.PI * 2); ctx.fill();
  ctx.strokeStyle = 'rgba(238,194,122,0.65)'; ctx.lineWidth = 3;
  ctx.beginPath(); ctx.ellipse(0, 0, 140, 21, 0, 0, Math.PI * 2); ctx.stroke();
  ctx.beginPath(); ctx.ellipse(0, 0, 92, 13, 0, 0, Math.PI * 2); ctx.stroke();
  if (s.flags.rugLifted) {
    ctx.fillStyle = '#a34a44';
    ctx.beginPath(); ctx.moveTo(-168, 0); ctx.quadraticCurveTo(-120, -44, -66, -16);
    ctx.quadraticCurveTo(-118, -4, -168, 10); ctx.closePath(); ctx.fill();
  }
  ctx.restore();
  // Barrel with oil can silhouette.
  const bx = 104, by = 486;
  shadow(ctx, bx + 52, by + 140, 66, 12);
  ctx.fillStyle = grad(ctx, bx, by, bx + 104, by, [[0, '#6e4a2c'], [0.5, '#8a5f36'], [1, '#4a3018']]);
  rr(ctx, bx, by, 104, 136, 16); ctx.fill();
  ctx.fillStyle = 'rgba(20,34,40,0.8)';
  [18, 62, 106].forEach((dy) => ctx.fillRect(bx - 3, by + dy, 110, 10));
  ctx.fillStyle = '#a97c46'; ctx.beginPath(); ctx.ellipse(bx + 52, by + 4, 52, 12, 0, 0, Math.PI * 2); ctx.fill();
  // Globe on stand.
  const gx = 754, gy = 238;
  shadow(ctx, gx, gy + 96, 56, 10, 0.3);
  const gg = ctx.createRadialGradient(gx - 16, gy - 18, 6, gx, gy, 52);
  gg.addColorStop(0, '#7fc4b8'); gg.addColorStop(0.6, '#2e6a72'); gg.addColorStop(1, '#173f4c');
  ctx.fillStyle = gg; ctx.beginPath(); ctx.arc(gx, gy, 48, 0, Math.PI * 2); ctx.fill();
  ctx.fillStyle = 'rgba(232,213,168,0.85)';
  ctx.beginPath(); ctx.ellipse(gx - 18, gy - 8, 20, 12, 0.5, 0, Math.PI * 2); ctx.fill();
  ctx.beginPath(); ctx.ellipse(gx + 20, gy + 18, 16, 10, -0.4, 0, Math.PI * 2); ctx.fill();
  ctx.strokeStyle = P.brass; ctx.lineWidth = 4;
  ctx.beginPath(); ctx.arc(gx, gy, 54, Math.PI * 0.15, Math.PI * 0.95); ctx.stroke();
  ctx.fillStyle = P.woodDark; ctx.fillRect(gx - 6, gy + 50, 12, 34);
  ctx.beginPath(); ctx.ellipse(gx, gy + 88, 34, 8, 0, 0, Math.PI * 2); ctx.fill();
  // Floor grate with water worrying through.
  ctx.fillStyle = '#16262e'; rr(ctx, 800, 566, 132, 44, 8); ctx.fill();
  ctx.strokeStyle = '#3c5a63'; ctx.lineWidth = 5;
  for (let i = 0; i < 6; i++) {
    ctx.beginPath(); ctx.moveTo(814 + i * 21, 570); ctx.lineTo(814 + i * 21, 606); ctx.stroke();
  }
  ctx.strokeStyle = 'rgba(140,225,215,0.55)'; ctx.lineWidth = 2;
  ctx.beginPath();
  for (let x = 806; x <= 926; x += 12) {
    const y = 596 + Math.sin(x / 26 + t / 500) * 3;
    if (x === 806) ctx.moveTo(x, y); else ctx.lineTo(x, y);
  }
  ctx.stroke();
  // Hanging lantern with warm cone of light.
  const lx = 654, ly = 118 + Math.sin(t / 1600) * 4;
  ctx.strokeStyle = '#241708'; ctx.lineWidth = 4;
  ctx.beginPath(); ctx.moveTo(lx, 0); ctx.lineTo(lx, ly - 34); ctx.stroke();
  if (s.flags.lanternLit) {
    const cone = ctx.createRadialGradient(lx, ly, 8, lx, ly, 330);
    cone.addColorStop(0, 'rgba(255,205,120,0.34)'); cone.addColorStop(1, 'rgba(255,205,120,0)');
    ctx.fillStyle = cone; ctx.beginPath(); ctx.arc(lx, ly, 330, 0, Math.PI * 2); ctx.fill();
  }
  ctx.fillStyle = '#2a1d08'; rr(ctx, lx - 24, ly - 34, 48, 66, 8); ctx.fill();
  ctx.fillStyle = s.flags.lanternLit ? '#ffd98a' : '#31454e';
  rr(ctx, lx - 16, ly - 24, 32, 46, 6); ctx.fill();
  if (s.flags.lanternLit) {
    ctx.fillStyle = '#fff3cf'; ctx.beginPath(); ctx.ellipse(lx, ly, 6, 13, 0, 0, Math.PI * 2); ctx.fill();
  }
  ctx.strokeStyle = P.brass; ctx.lineWidth = 3; rr(ctx, lx - 24, ly - 34, 48, 66, 8); ctx.stroke();
}

const ICON_DRAW = {
  key(ctx, x, y, c) { ctx.strokeStyle = c; ctx.lineWidth = 5; ctx.beginPath(); ctx.arc(x - 10, y, 9, 0, Math.PI * 2); ctx.stroke(); ctx.beginPath(); ctx.moveTo(x - 2, y); ctx.lineTo(x + 20, y); ctx.moveTo(x + 13, y); ctx.lineTo(x + 13, y + 9); ctx.moveTo(x + 20, y); ctx.lineTo(x + 20, y + 11); ctx.stroke(); },
  skey(ctx, x, y, c) { ICON_DRAW.key(ctx, x, y, '#e8eef2'); },
  lens(ctx, x, y, c) { ctx.strokeStyle = c; ctx.lineWidth = 5; ctx.beginPath(); ctx.arc(x - 4, y - 4, 13, 0, Math.PI * 2); ctx.stroke(); ctx.beginPath(); ctx.moveTo(x + 6, y + 6); ctx.lineTo(x + 19, y + 19); ctx.stroke(); ctx.fillStyle = 'rgba(160,220,230,0.4)'; ctx.beginPath(); ctx.arc(x - 4, y - 4, 11, 0, Math.PI * 2); ctx.fill(); },
  note(ctx, x, y, c) { ctx.fillStyle = '#f0dfb2'; rr(ctx, x - 14, y - 17, 28, 34, 3); ctx.fill(); ctx.strokeStyle = '#8a6a3a'; ctx.lineWidth = 2; [ -7, 0, 7 ].forEach((dy) => { ctx.beginPath(); ctx.moveTo(x - 9, y + dy); ctx.lineTo(x + 9, y + dy); ctx.stroke(); }); },
  crank(ctx, x, y, c) { ctx.strokeStyle = c; ctx.lineWidth = 6; ctx.lineCap = 'round'; ctx.beginPath(); ctx.moveTo(x - 16, y + 12); ctx.lineTo(x + 2, y + 12); ctx.lineTo(x + 2, y - 10); ctx.lineTo(x + 18, y - 10); ctx.stroke(); ctx.lineCap = 'butt'; ctx.fillStyle = '#8a5f36'; ctx.beginPath(); ctx.arc(x + 18, y - 10, 6, 0, Math.PI * 2); ctx.fill(); },
  pearl(ctx, x, y) { const g = ctx.createRadialGradient(x - 6, y - 7, 2, x, y, 17); g.addColorStop(0, '#ffffff'); g.addColorStop(0.6, '#d8e4ea'); g.addColorStop(1, '#8fa8b5'); ctx.fillStyle = g; ctx.beginPath(); ctx.arc(x, y, 15, 0, Math.PI * 2); ctx.fill(); },
  gear(ctx, x, y, c) { ctx.fillStyle = c; for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4; ctx.save(); ctx.translate(x, y); ctx.rotate(a); ctx.fillRect(11, -4, 9, 8); ctx.restore(); } ctx.beginPath(); ctx.arc(x, y, 14, 0, Math.PI * 2); ctx.fill(); ctx.fillStyle = '#16262e'; ctx.beginPath(); ctx.arc(x, y, 6, 0, Math.PI * 2); ctx.fill(); },
  oil(ctx, x, y, c) { ctx.fillStyle = '#7a4a2e'; rr(ctx, x - 12, y - 6, 24, 24, 4); ctx.fill(); ctx.strokeStyle = c; ctx.lineWidth = 5; ctx.beginPath(); ctx.moveTo(x, y - 6); ctx.lineTo(x + 14, y - 19); ctx.stroke(); ctx.fillStyle = '#ffd98a'; ctx.beginPath(); ctx.arc(x + 16, y - 14, 3.4, 0, Math.PI * 2); ctx.fill(); },
  match(ctx, x, y) { ctx.strokeStyle = '#d9bf87'; ctx.lineWidth = 4; ctx.beginPath(); ctx.moveTo(x - 12, y + 16); ctx.lineTo(x + 8, y - 8); ctx.stroke(); ctx.fillStyle = '#e0654a'; ctx.beginPath(); ctx.arc(x + 10, y - 11, 6, 0, Math.PI * 2); ctx.fill(); },
};

export function drawInventory(ctx, s, hover) {
  const y = 640;
  ctx.fillStyle = 'rgba(6,22,28,0.88)'; rr(ctx, 18, y - 8, VIEW.width - 36, 72, 14); ctx.fill();
  ctx.strokeStyle = 'rgba(201,151,63,0.65)'; ctx.lineWidth = 2; rr(ctx, 18, y - 8, VIEW.width - 36, 72, 14); ctx.stroke();
  ctx.fillStyle = P.parchment; ctx.font = 'bold 15px Georgia, serif'; ctx.textAlign = 'left';
  ctx.fillText('INVENTORY', 36, y + 26);
  ctx.font = 'italic 13px Georgia, serif'; ctx.fillStyle = 'rgba(232,213,168,0.75)';
  ctx.fillText(s.inventory.length ? 'click an item, then use it' : 'nothing yet — search the room', 36, y + 48);
  s.inventory.forEach((item, i) => {
    const x = 216 + i * 84;
    const sel = s.selected === item;
    ctx.fillStyle = sel ? 'rgba(238,194,122,0.28)' : 'rgba(255,255,255,0.06)';
    rr(ctx, x, y, 74, 56, 10); ctx.fill();
    ctx.strokeStyle = sel ? P.brassBright : 'rgba(201,151,63,0.45)'; ctx.lineWidth = sel ? 3 : 2;
    rr(ctx, x, y, 74, 56, 10); ctx.stroke();
    const spent = (item === 'oilCan' && s.flags.oiled) || (item === 'gear' && s.flags.gearSeated);
    ctx.save(); if (spent) ctx.globalAlpha = 0.42;
    ICON_DRAW[ITEMS[item].icon](ctx, x + 37, y + 24, P.brassBright);
    ctx.restore();
    if (spent) { ctx.fillStyle = '#7fe0b2'; ctx.font = 'bold 15px Georgia, serif'; ctx.textAlign = 'center'; ctx.fillText('✓ used', x + 37, y + 16); }
    ctx.fillStyle = P.parchment; ctx.font = 'bold 11px Georgia, serif'; ctx.textAlign = 'center';
    ctx.fillText(ITEMS[item].name, x + 37, y + 50);
  });
  if (hover && ITEMS[hover]) {
    ctx.fillStyle = 'rgba(6,22,28,0.94)'; rr(ctx, VIEW.width - 360, y - 52, 342, 38, 9); ctx.fill();
    ctx.fillStyle = P.parchment; ctx.font = 'italic 14px Georgia, serif'; ctx.textAlign = 'center';
    ctx.fillText(ITEMS[hover].blurb, VIEW.width - 189, y - 28);
  }
}

export function drawHud(ctx, s, t, tideFrac) {
  // Objective ribbon + tide gauge + hint button.
  ctx.fillStyle = 'rgba(6,22,28,0.82)'; rr(ctx, 18, 14, 760, 46, 12); ctx.fill();
  ctx.strokeStyle = 'rgba(201,151,63,0.6)'; ctx.lineWidth = 2; rr(ctx, 18, 14, 760, 46, 12); ctx.stroke();
  ctx.fillStyle = P.brassBright; ctx.font = 'bold 19px Georgia, serif'; ctx.textAlign = 'left';
  ctx.fillText('⚓ TIDEBOUND VAULT', 36, 44);
  ctx.fillStyle = P.parchment; ctx.font = '16px Georgia, serif';
  ctx.fillText(objective(s), 300, 44);
  const gx = 806, gw = 300;
  ctx.fillStyle = 'rgba(6,22,28,0.82)'; rr(ctx, gx, 14, gw, 46, 12); ctx.fill();
  ctx.strokeStyle = 'rgba(63,167,160,0.7)'; rr(ctx, gx, 14, gw, 46, 12); ctx.stroke();
  ctx.fillStyle = P.parchment; ctx.font = 'bold 13px Georgia, serif';
  ctx.fillText('TIDE', gx + 16, 32);
  ctx.fillStyle = 'rgba(255,255,255,0.14)'; rr(ctx, gx + 16, 38, gw - 32, 12, 6); ctx.fill();
  ctx.fillStyle = tideFrac > 0.75 ? P.coral : P.seaGlow;
  rr(ctx, gx + 16, 38, Math.max(10, (gw - 32) * tideFrac), 12, 6); ctx.fill();
  ctx.fillStyle = 'rgba(6,22,28,0.82)'; rr(ctx, 1122, 14, 140, 46, 12); ctx.fill();
  ctx.strokeStyle = 'rgba(201,151,63,0.6)'; rr(ctx, 1122, 14, 140, 46, 12); ctx.stroke();
  ctx.fillStyle = P.parchment; ctx.font = 'bold 16px Georgia, serif'; ctx.textAlign = 'center';
  ctx.fillText('💡 HINT (H)', 1192, 44);
  // Message toast.
  if (s.message && !s.panel) {
    ctx.font = 'italic 19px Georgia, serif';
    const w = Math.min(1080, ctx.measureText(s.message).width + 56);
    const x = (VIEW.width - w) / 2;
    ctx.fillStyle = 'rgba(10,26,32,0.9)'; rr(ctx, x, 584, w, 42, 12); ctx.fill();
    ctx.strokeStyle = 'rgba(238,194,122,0.55)'; ctx.lineWidth = 2; rr(ctx, x, 584, w, 42, 12); ctx.stroke();
    ctx.fillStyle = '#f4e6c4'; ctx.textAlign = 'center';
    ctx.fillText(s.message, VIEW.width / 2, 612);
  }
  // Vignette for unease.
  const v = ctx.createRadialGradient(640, 350, 380, 640, 360, 860);
  v.addColorStop(0, 'rgba(0,0,0,0)'); v.addColorStop(1, 'rgba(2,10,14,0.52)');
  ctx.fillStyle = v; ctx.fillRect(0, 0, VIEW.width, VIEW.height);
}

export function drawTitle(ctx, t) {
  ctx.fillStyle = grad(ctx, 0, 0, 0, VIEW.height, [[0, '#081c26'], [0.6, '#12333d'], [1, '#0a2a30']]);
  ctx.fillRect(0, 0, VIEW.width, VIEW.height);
  speckle(ctx, 0, 0, VIEW.width, 420, 260, '#ffffff', 0.7, 97);
  const mg = ctx.createRadialGradient(1020, 130, 6, 1020, 130, 190);
  mg.addColorStop(0, 'rgba(240,246,230,0.9)'); mg.addColorStop(1, 'rgba(240,246,230,0)');
  ctx.fillStyle = mg; ctx.fillRect(800, 0, 440, 340);
  ctx.fillStyle = '#eef3e4'; ctx.beginPath(); ctx.arc(1020, 130, 44, 0, Math.PI * 2); ctx.fill();
  ctx.fillStyle = 'rgba(8,44,58,0.9)';
  ctx.beginPath(); ctx.moveTo(0, 520);
  for (let x = 0; x <= VIEW.width; x += 40) ctx.lineTo(x, 520 + Math.sin(x / 130 + t / 900) * 14);
  ctx.lineTo(VIEW.width, VIEW.height); ctx.lineTo(0, VIEW.height); ctx.closePath(); ctx.fill();
  ctx.strokeStyle = 'rgba(140,225,215,0.5)'; ctx.lineWidth = 2;
  ctx.beginPath();
  for (let x = 0; x <= VIEW.width; x += 40) {
    const y = 520 + Math.sin(x / 130 + t / 900) * 14;
    if (x === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
  }
  ctx.stroke();
  ctx.textAlign = 'center';
  ctx.fillStyle = P.brassBright; ctx.font = 'bold 84px Georgia, serif';
  ctx.fillText('TIDEBOUND VAULT', 640, 250);
  ctx.fillStyle = P.parchment; ctx.font = 'italic 25px Georgia, serif';
  ctx.fillText('One room. Three chained locks. The tide is coming in.', 640, 302);
  ctx.font = '19px Georgia, serif'; ctx.fillStyle = 'rgba(232,213,168,0.85)';
  ctx.fillText('14 hotspots · 9 inventory items · keypad + astrolabe dial · a clue hidden in plain sight', 640, 342);
  const pulse = 0.75 + Math.sin(t / 500) * 0.25;
  ctx.fillStyle = `rgba(238,194,122,${pulse})`; ctx.font = 'bold 27px Georgia, serif';
  ctx.fillText('Click anywhere to enter the vault', 640, 440);
  ctx.font = '16px Georgia, serif'; ctx.fillStyle = 'rgba(232,213,168,0.7)';
  ctx.fillText('Mouse to search and turn · number keys for the keypad · H for a hint · Esc closes a panel', 640, 478);
}

export function drawEscaped(ctx, s, t) {
  ctx.fillStyle = grad(ctx, 0, 0, 0, VIEW.height, [[0, '#2a4a6e'], [0.45, '#d98e4a'], [0.72, '#f7c873'], [1, '#1d6a72']]);
  ctx.fillRect(0, 0, VIEW.width, VIEW.height);
  const sg = ctx.createRadialGradient(640, 430, 10, 640, 430, 320);
  sg.addColorStop(0, 'rgba(255,244,200,0.95)'); sg.addColorStop(1, 'rgba(255,244,200,0)');
  ctx.fillStyle = sg; ctx.fillRect(280, 90, 720, 560);
  ctx.fillStyle = '#fff3cf'; ctx.beginPath(); ctx.arc(640, 430, 58, 0, Math.PI * 2); ctx.fill();
  ctx.fillStyle = 'rgba(10,50,66,0.92)';
  ctx.beginPath(); ctx.moveTo(0, 520);
  for (let x = 0; x <= VIEW.width; x += 40) ctx.lineTo(x, 520 + Math.sin(x / 120 + t / 1000) * 10);
  ctx.lineTo(VIEW.width, VIEW.height); ctx.lineTo(0, VIEW.height); ctx.closePath(); ctx.fill();
  ctx.strokeStyle = 'rgba(255,240,200,0.7)'; ctx.lineWidth = 3;
  for (let i = 0; i < 12; i++) {
    const y = 540 + i * 14, len = 30 + i * 16;
    ctx.beginPath(); ctx.moveTo(640 - len / 2 + Math.sin(t / 700 + i) * 10, y);
    ctx.lineTo(640 + len / 2 + Math.sin(t / 700 + i) * 10, y); ctx.stroke();
  }
  // Gulls.
  ctx.strokeStyle = 'rgba(20,34,44,0.85)'; ctx.lineWidth = 3; ctx.lineCap = 'round';
  [[300, 180], [420, 140], [880, 160], [980, 210]].forEach(([x, y], i) => {
    const flap = Math.sin(t / 300 + i * 2) * 7;
    ctx.beginPath(); ctx.moveTo(x - 20, y + flap); ctx.quadraticCurveTo(x - 6, y - 8, x, y);
    ctx.quadraticCurveTo(x + 6, y - 8, x + 20, y + flap); ctx.stroke();
  });
  ctx.lineCap = 'butt';
  ctx.textAlign = 'center';
  ctx.fillStyle = '#fff8e6'; ctx.font = 'bold 72px Georgia, serif';
  ctx.fillText('YOU ESCAPED', 640, 210);
  ctx.font = 'italic 24px Georgia, serif'; ctx.fillStyle = 'rgba(255,248,230,0.92)';
  ctx.fillText('Wave, moon, key — the vault lets go, and the dawn takes you.', 640, 258);
  ctx.font = '19px Georgia, serif';
  ctx.fillText(`Hints used: ${s.hintsUsed} · Actions: ${s.actions} · Click to play again`, 640, 640);
}
