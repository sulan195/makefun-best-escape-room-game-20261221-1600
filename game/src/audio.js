// Synthesised sound for TIDEBOUND VAULT: clicks with weight, a keypad buzz,
// ring turns, unlock chimes and a low sea wash. WebAudio only, no files.

let ctx = null;
function ensure() {
  if (ctx) { if (ctx.state === 'suspended') ctx.resume(); return ctx; }
  try { ctx = new (window.AudioContext || window.webkitAudioContext)(); } catch { ctx = null; }
  return ctx;
}
function tone(freq, dur, type = 'sine', gain = 0.12, slideTo = null, delay = 0) {
  const ac = ensure(); if (!ac) return;
  const t0 = ac.currentTime + delay;
  const osc = ac.createOscillator(), g = ac.createGain();
  osc.type = type; osc.frequency.setValueAtTime(freq, t0);
  if (slideTo) osc.frequency.exponentialRampToValueAtTime(slideTo, t0 + dur);
  g.gain.setValueAtTime(gain, t0);
  g.gain.exponentialRampToValueAtTime(0.0001, t0 + dur);
  osc.connect(g).connect(ac.destination);
  osc.start(t0); osc.stop(t0 + dur + 0.02);
}
function noise(dur, gain = 0.05, freq = 800, delay = 0) {
  const ac = ensure(); if (!ac) return;
  const t0 = ac.currentTime + delay;
  const buf = ac.createBuffer(1, ac.sampleRate * dur, ac.sampleRate);
  const data = buf.getChannelData(0);
  for (let i = 0; i < data.length; i++) data[i] = (Math.random() * 2 - 1) * (1 - i / data.length);
  const src = ac.createBufferSource(); src.buffer = buf;
  const filter = ac.createBiquadFilter(); filter.type = 'lowpass'; filter.frequency.value = freq;
  const g = ac.createGain(); g.gain.value = gain;
  src.connect(filter).connect(g).connect(ac.destination);
  src.start(t0);
}

export const sfx = {
  click() { tone(660, 0.07, 'triangle', 0.08); noise(0.04, 0.03, 2400); },
  pickup() { tone(880, 0.12, 'sine', 0.1); tone(1318, 0.18, 'sine', 0.08, null, 0.07); },
  deny() { tone(160, 0.22, 'square', 0.05, 110); },
  turn() { noise(0.14, 0.07, 900); tone(220, 0.12, 'triangle', 0.06, 180); },
  unlock() {
    noise(0.2, 0.08, 1400);
    [523, 659, 784].forEach((f, i) => tone(f, 0.28, 'sine', 0.1, null, i * 0.09));
  },
  clue() { tone(1046, 0.2, 'sine', 0.07); tone(1568, 0.3, 'sine', 0.05, null, 0.1); },
  escaped() {
    [392, 523, 659, 784, 1046].forEach((f, i) => tone(f, 0.5, 'sine', 0.11, null, i * 0.13));
    noise(1.4, 0.04, 600, 0.2);
  },
  sea() { noise(2.4, 0.025, 420); },
};
