// افکت‌های صوتی ساخته‌شده با Web Audio (بدون فایل صوتی)
(function () {
  'use strict';
  window.createSound = function () {
    let ctx = null;
    let muted = false;
    try { muted = localStorage.getItem('qtm-muted') === '1'; } catch (e) { /* ignore */ }

    function ac() {
      if (!ctx) ctx = new (window.AudioContext || window.webkitAudioContext)();
      if (ctx.state === 'suspended') ctx.resume();
      return ctx;
    }

    function tone(freq, dur, type, vol, when, slideTo) {
      const c = ac(), t = c.currentTime + (when || 0);
      const o = c.createOscillator(), g = c.createGain();
      o.type = type || 'sine';
      o.frequency.setValueAtTime(freq, t);
      if (slideTo) o.frequency.exponentialRampToValueAtTime(slideTo, t + dur);
      g.gain.setValueAtTime(0.0001, t);
      g.gain.exponentialRampToValueAtTime(vol || 0.1, t + 0.01);
      g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
      o.connect(g).connect(c.destination);
      o.start(t);
      o.stop(t + dur + 0.05);
    }

    function noise(dur, vol, when, freq, q) {
      const c = ac(), t = c.currentTime + (when || 0);
      const buf = c.createBuffer(1, Math.ceil(c.sampleRate * dur), c.sampleRate);
      const d = buf.getChannelData(0);
      for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
      const src = c.createBufferSource();
      src.buffer = buf;
      const f = c.createBiquadFilter();
      f.type = 'bandpass';
      f.frequency.value = freq || 1000;
      f.Q.value = q || 1;
      const g = c.createGain();
      g.gain.setValueAtTime(vol || 0.2, t);
      g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
      src.connect(f).connect(g).connect(c.destination);
      src.start(t);
    }

    const play = (fn) => () => { if (muted) return; try { fn(); } catch (e) { /* صدا اختیاری است */ } };

    const api = {
      coin: play(() => { tone(1760, 0.07, 'square', 0.04); tone(2350, 0.14, 'square', 0.04, 0.06); }),
      click: play(() => tone(700, 0.03, 'triangle', 0.04)),
      press: play(() => {
        for (let i = 0; i < 5; i++) { noise(0.06, 0.25, i * 0.2, 500, 2); tone(80, 0.09, 'square', 0.06, i * 0.2); }
        for (let i = 0; i < 4; i++) noise(0.12, 0.08, 0.1 + i * 0.2, 3500, 0.8);
      }),
      shred: play(() => { noise(0.6, 0.15, 0, 2500, 0.6); tone(120, 0.5, 'sawtooth', 0.04, 0, 70); }),
      register: play(() => {
        noise(0.05, 0.25, 0, 2500, 3);
        noise(0.05, 0.25, 0.07, 2000, 3);
        tone(2093, 0.6, 'sine', 0.09, 0.12);
        tone(2637, 0.7, 'sine', 0.07, 0.16);
      }),
      good: play(() => { [523, 659, 784].forEach((f, i) => tone(f, 0.35, 'triangle', 0.07, i * 0.09)); }),
      sad: play(() => { tone(392, 0.4, 'triangle', 0.07); tone(330, 0.6, 'triangle', 0.07, 0.25); }),
      alarm: play(() => { for (let i = 0; i < 3; i++) { tone(880, 0.15, 'sawtooth', 0.04, i * 0.3); tone(660, 0.15, 'sawtooth', 0.04, i * 0.3 + 0.15); } }),
      thunder: play(() => { noise(1.6, 0.35, 0, 120, 0.7); noise(0.3, 0.15, 0, 900, 0.5); }),
      unlock: play(() => { [784, 988, 1175, 1568].forEach((f, i) => tone(f, 0.3, 'sine', 0.06, i * 0.07)); }),
      isMuted: () => muted,
      toggle() {
        muted = !muted;
        try { localStorage.setItem('qtm-muted', muted ? '1' : '0'); } catch (e) { /* ignore */ }
        if (!muted) api.coin();
        return muted;
      },
    };
    return api;
  };
})();
