// صحنه گرافیکی شهر: ساختمان‌ها، آسمان و حال‌وهوای اقتصاد، مردم، سکه‌ها و انیمیشن‌های پایان سال
(function () {
  'use strict';
  const NS = 'http://www.w3.org/2000/svg';
  const W = 1000, HGT = 380, BY = 250; // BY = خط پایه ساختمان‌ها

  // حال‌وهوای اقتصاد ← رنگ آسمان، ابر، باران، رعد و چهره مردم
  const MOODS = {
    good:      { sky: ['#5fb0e8', '#d6effb'], hill: ['#7fb877', '#9fd08f'], grass: '#b9dca6', cloud: '#ffffff', clouds: 3, sun: 1,  rain: 0, lightning: 0, face: '😊', label: 'مردم راضی‌اند' },
    meh:       { sky: ['#8fb9d6', '#e4edf2'], hill: ['#8bb27f', '#a6c997'], grass: '#c3d9b0', cloud: '#f4f6f8', clouds: 5, sun: .6, rain: 0, lightning: 0, face: '😐', label: 'مردم کمی نگرانند' },
    recession: { sky: ['#6f7c88', '#bfc7cf'], hill: ['#7f8f76', '#97a68c'], grass: '#b3bfa6', cloud: '#8e98a3', clouds: 9, sun: 0,  rain: 1, lightning: 0, face: '😟', label: 'بیکاری مردم را غمگین کرده' },
    inflation: { sky: ['#e58a4e', '#fbe1bf'], hill: ['#b3a065', '#c9b97c'], grass: '#d8cf9c', cloud: '#f3cfa8', clouds: 4, sun: .9, rain: 0, lightning: 0, face: '😠', label: 'گرانی مردم را عصبانی کرده' },
    hyper:     { sky: ['#4a1619', '#b5452f'], hill: ['#5e3f33', '#76533f'], grass: '#8f7a5c', cloud: '#2f2125', clouds: 10, sun: 0, rain: 0, lightning: 1, face: '😱', label: 'ابرتورم! پول بی‌ارزش شده' },
  };
  function moodOf(s) {
    if (s.inflation > 0.4) return 'hyper';
    if (s.inflation > 0.08) return 'inflation';
    if (s.unemployment > 0.06) return 'recession';
    if (s.inflation > 0.045 || s.unemployment > 0.03 || s.inflation < -0.02) return 'meh';
    return 'good';
  }

  window.createScene = function (svg, H) {
    const { fa, big, breadPrice, sound } = H;
    svg.setAttribute('viewBox', `0 0 ${W} ${HGT}`);
    svg.innerHTML = '';

    const el = (tag, attrs, parent) => {
      const e = document.createElementNS(NS, tag);
      for (const k in attrs) e.setAttribute(k, attrs[k]);
      (parent || svg).appendChild(e);
      return e;
    };
    const txt = (x, y, s, attrs, parent) => {
      const t = el('text', Object.assign({ x, y, 'text-anchor': 'middle' }, attrs || {}), parent);
      t.textContent = s;
      return t;
    };
    const rnd = (a, b) => a + Math.random() * (b - a);
    const bez = (p0, c, p1, n = 24) => {
      const out = [];
      for (let i = 0; i <= n; i++) {
        const t = i / n, u = 1 - t;
        out.push({ x: u * u * p0.x + 2 * u * t * c.x + t * t * p1.x, y: u * u * p0.y + 2 * u * t * c.y + t * t * p1.y });
      }
      return out;
    };
    const along = (pts, u) => {
      u = Math.max(0, Math.min(0.9999, u));
      const f = u * (pts.length - 1), i = Math.floor(f), k = f - i;
      return { x: pts[i].x + (pts[i + 1].x - pts[i].x) * k, y: pts[i].y + (pts[i + 1].y - pts[i].y) * k };
    };

    const X = { shop: 95, homes: 290, factory: 500, bank: 680, press: 785, cb: 895 };

    // ---------- تعریف‌ها ----------
    const defs = el('defs', {});
    const skyGrad = el('linearGradient', { id: 'sky', x1: 0, y1: 0, x2: 0, y2: 1 }, defs);
    const skyTop = el('stop', { offset: '0%', class: 'trans' }, skyGrad);
    const skyBot = el('stop', { offset: '100%', class: 'trans' }, skyGrad);
    const gold = el('radialGradient', { id: 'gold' }, defs);
    el('stop', { offset: '0%', 'stop-color': '#fff6c2' }, gold);
    el('stop', { offset: '100%', 'stop-color': '#e0a526' }, gold);
    const glass = el('linearGradient', { id: 'glass', x1: 0, y1: 0, x2: 0, y2: 1 }, defs);
    el('stop', { offset: '0%', 'stop-color': '#bfe3f5' }, glass);
    el('stop', { offset: '100%', 'stop-color': '#7fb6d6' }, glass);
    const arr = el('marker', { id: 'arr', viewBox: '0 0 10 10', refX: 8, refY: 5, markerWidth: 5, markerHeight: 5, orient: 'auto' }, defs);
    el('path', { d: 'M0,0 L10,5 L0,10 z', fill: 'rgba(255,255,255,.85)' }, arr);

    // ---------- آسمان ----------
    el('rect', { x: 0, y: 0, width: W, height: BY + 10, fill: 'url(#sky)' });
    const sun = el('g', { class: 'trans', transform: 'translate(70,62)' });
    const rays = el('g', {}, sun);
    for (let i = 0; i < 10; i++) {
      el('rect', { x: -2.5, y: -46, width: 5, height: 14, rx: 2.5, fill: '#ffd85c', transform: `rotate(${i * 36})` }, rays);
    }
    el('circle', { r: 26, fill: '#ffd23f', stroke: '#ffb300', 'stroke-width': 3 }, sun);

    const cloudLayer = el('g', {});
    const clouds = [];
    for (let i = 0; i < 10; i++) {
      const g = el('g', { class: 'trans' }, cloudLayer);
      const s = rnd(0.7, 1.3);
      [[0, 0, 26], [24, -10, 22], [46, 2, 24], [22, 8, 22]].forEach(([dx, dy, r]) =>
        el('ellipse', { cx: dx * s, cy: dy * s, rx: r * s, ry: r * s * 0.75, class: 'cloud trans' }, g));
      clouds.push({ g, x: rnd(-80, W), y: rnd(20, 120), v: rnd(6, 16) });
    }

    const rainLayer = el('g', { class: 'trans', opacity: 0 });
    const drops = [];
    for (let i = 0; i < 70; i++) {
      drops.push({ el: el('line', { stroke: '#dfe8ef', 'stroke-width': 1.5, 'stroke-linecap': 'round' }, rainLayer), x: rnd(0, W), y: rnd(0, BY), v: rnd(260, 360) });
    }
    const flash = el('rect', { x: 0, y: 0, width: W, height: BY + 10, fill: '#fff', opacity: 0, 'pointer-events': 'none' });

    // تپه‌ها
    const hillFar = el('path', { class: 'trans', d: `M0,${BY} L0,205 Q120,165 250,200 T520,190 T780,180 T1000,200 L1000,${BY} Z` });
    const hillNear = el('path', { class: 'trans', d: `M0,${BY} L0,228 Q160,200 330,226 T690,218 T1000,226 L1000,${BY} Z` });

    // زمین، پیاده‌رو و خیابان
    const grass = el('rect', { class: 'trans', x: 0, y: BY, width: W, height: HGT - BY });
    el('rect', { x: 0, y: BY, width: W, height: 14, fill: '#d9cfbd' });
    el('rect', { x: 0, y: 268, width: W, height: 62, fill: '#5b5f66' });
    for (let x = 10; x < W; x += 40) el('rect', { x, y: 298, width: 20, height: 3, fill: '#e8d36a', opacity: .8 });
    const roadLabel = { fill: '#e9e4d8', 'font-size': 12, 'font-weight': 600 };
    txt(390, 280, '← دستمزد', roadLabel);
    txt(190, 280, '← خرید', roadLabel);
    txt(300, 326, 'درآمد فروش →', roadLabel);

    // مسیرهای هوایی پول تازه
    const P_press = { x: X.press, y: BY - 62 }, P_bank = { x: X.bank, y: BY - 112 };
    const P_fac = { x: X.factory - 20, y: BY - 100 }, P_homes = { x: X.homes, y: BY - 80 };
    const arc1 = bez(P_press, { x: 740, y: 70 }, P_bank);
    const arc2 = bez(P_bank, { x: 590, y: 60 }, P_fac);
    const arc3 = bez(P_fac, { x: 395, y: 70 }, P_homes);
    const pathD = (pts) => 'M' + pts.map((p) => p.x.toFixed(1) + ',' + p.y.toFixed(1)).join(' L');
    const skyLabel = { fill: '#fff', 'font-size': 12, 'font-weight': 600, stroke: 'rgba(0,0,0,.25)', 'stroke-width': 3, 'paint-order': 'stroke' };
    el('path', { d: pathD(arc1), fill: 'none', stroke: 'rgba(255,255,255,.75)', 'stroke-width': 2.5, 'stroke-dasharray': '7 6', 'marker-end': 'url(#arr)' });
    el('path', { d: pathD(arc2), fill: 'none', stroke: 'rgba(255,255,255,.75)', 'stroke-width': 2.5, 'stroke-dasharray': '7 6', 'marker-end': 'url(#arr)' });
    txt(740, 96, 'پول تازه', skyLabel);
    txt(590, 86, 'وام', skyLabel);

    // ---------- ساختمان‌ها ----------
    const B = {};

    // بانک مرکزی: ستون‌ها، سنتوری و پرچم
    (function () {
      const cx = X.cb, g = el('g', {});
      el('rect', { x: cx - 76, y: BY - 10, width: 152, height: 10, fill: '#d8d0bf' }, g);
      el('rect', { x: cx - 68, y: BY - 18, width: 136, height: 8, fill: '#e4dccb' }, g);
      el('rect', { x: cx - 62, y: BY - 92, width: 124, height: 74, fill: '#f6f1e6' }, g);
      for (let i = 0; i < 5; i++) {
        const x = cx - 54 + i * 25;
        el('rect', { x, y: BY - 88, width: 11, height: 70, fill: '#fffdf7', stroke: '#d5cbb6' }, g);
        el('rect', { x: x - 2, y: BY - 90, width: 15, height: 5, fill: '#e4dccb' }, g);
      }
      el('rect', { x: cx - 68, y: BY - 104, width: 136, height: 14, fill: '#e8e0cf', stroke: '#d5cbb6' }, g);
      txt(cx, BY - 93, 'بانک مرکزی', { 'font-size': 10, 'font-weight': 800, fill: '#5c5242' }, g);
      el('polygon', { points: `${cx - 74},${BY - 104} ${cx + 74},${BY - 104} ${cx},${BY - 140}`, fill: '#efe7d6', stroke: '#d5cbb6', 'stroke-width': 2 }, g);
      el('circle', { cx, cy: BY - 118, r: 9, fill: '#e0b84a', stroke: '#b9902a', 'stroke-width': 2 }, g);
      el('line', { x1: cx, y1: BY - 140, x2: cx, y2: BY - 172, stroke: '#6b6255', 'stroke-width': 2 }, g);
      B.flag = el('path', { fill: '#1f6f5c' }, g);
      B.flagX = cx; B.flagY = BY - 172;
    })();

    // چاپخانه پول
    (function () {
      const cx = X.press, g = el('g', {});
      el('rect', { x: cx - 21, y: BY - 52, width: 42, height: 52, rx: 5, fill: '#3e5f5a', stroke: '#2b4440', 'stroke-width': 2 }, g);
      el('rect', { x: cx - 15, y: BY - 12, width: 30, height: 6, fill: '#86a59f' }, g);
      B.rollers = [];
      [-8, 8].forEach((dx) => {
        const r = el('g', { transform: `translate(${cx + dx},${BY - 36})` }, g);
        el('circle', { r: 7, fill: '#cfd8d6', stroke: '#2b4440', 'stroke-width': 1.5 }, r);
        el('line', { x1: -6, y1: 0, x2: 6, y2: 0, stroke: '#2b4440', 'stroke-width': 2 }, r);
        B.rollers.push(r);
      });
      el('rect', { x: cx - 6, y: BY - 62, width: 12, height: 10, fill: '#2b4440' }, g);
      txt(cx, BY - 66, 'چاپخانه', { 'font-size': 10, fill: '#2b4440', 'font-weight': 700 }, g);
    })();

    // بانک تجاری
    (function () {
      const cx = X.bank, g = el('g', {});
      el('rect', { x: cx - 56, y: BY - 100, width: 112, height: 100, fill: '#dde8f2', stroke: '#9fb7cc', 'stroke-width': 2 }, g);
      el('rect', { x: cx - 60, y: BY - 108, width: 120, height: 12, fill: '#2471a3' }, g);
      el('rect', { x: cx - 36, y: BY - 92, width: 72, height: 20, rx: 4, fill: '#fff', stroke: '#2471a3', 'stroke-width': 2 }, g);
      txt(cx, BY - 77, '🏦 بانک', { 'font-size': 13, 'font-weight': 800, fill: '#2471a3' }, g);
      [-36, 20].forEach((dx) => el('rect', { x: cx + dx, y: BY - 64, width: 16, height: 22, fill: 'url(#glass)', stroke: '#9fb7cc' }, g));
      el('rect', { x: cx - 12, y: BY - 40, width: 24, height: 40, fill: '#5d7d99' }, g);
      // گاوصندوق: ارتفاع سکه‌ها = سپرده‌ها
      B.vault = el('g', {}, g);
    })();

    // کارخانه: سقف دندانه‌ای، دودکش، چرخ‌دنده، پنجره‌ها و جعبه کالا
    (function () {
      const cx = X.factory, g = el('g', {});
      B.chimneys = [{ x: cx + 36, y: BY - 134 }, { x: cx + 60, y: BY - 122 }];
      B.chimneys.forEach((c, i) => {
        el('rect', { x: c.x - 8, y: c.y, width: 16, height: BY - c.y, fill: '#9c5b4a' }, g);
        el('rect', { x: c.x - 9, y: c.y + 10, width: 18, height: 5, fill: '#e9e2d6' }, g);
        el('rect', { x: c.x - 10, y: c.y - 4, width: 20, height: 6, fill: '#7d4536' }, g);
      });
      let teeth = `${cx - 82},${BY - 70} `;
      for (let i = 0; i < 4; i++) {
        const x = cx - 82 + i * 41;
        teeth += `${x},${BY - 98} ${x + 41},${BY - 70} `;
      }
      el('polygon', { points: teeth + `${cx + 82},${BY - 70}`, fill: '#8a8f98', stroke: '#6b7079', 'stroke-width': 2 }, g);
      el('rect', { x: cx - 82, y: BY - 70, width: 164, height: 70, fill: '#c2bcb1', stroke: '#9d968a', 'stroke-width': 2 }, g);
      B.facWindows = [];
      for (let i = 0; i < 5; i++) B.facWindows.push(el('rect', { x: cx - 30 + i * 21, y: BY - 58, width: 15, height: 18, rx: 2, class: 'trans' }, g));
      el('rect', { x: cx + 40, y: BY - 32, width: 28, height: 32, fill: '#6f6a62' }, g);
      txt(cx + 8, BY - 14, 'کارخانه', { 'font-size': 12, 'font-weight': 800, fill: '#4a463f' }, g);
      // چرخ‌دنده
      B.gear = el('g', { transform: `translate(${cx - 56},${BY - 36})` }, g);
      for (let i = 0; i < 8; i++) el('rect', { x: -3.5, y: -19, width: 7, height: 8, fill: '#e0a526', transform: `rotate(${i * 45})` }, B.gear);
      el('circle', { r: 14, fill: '#e0a526', stroke: '#b9770e', 'stroke-width': 2 }, B.gear);
      el('circle', { r: 5, fill: '#c2bcb1' }, B.gear);
      B.boxes = el('g', {}, g);
    })();

    // خانه‌ها با پنجره‌های روشن/خاموش (اشتغال)
    (function () {
      const g = el('g', {});
      B.homeWindows = [];
      const colors = ['#e9a17c', '#9cc5a1', '#e7c86e'];
      [-76, 0, 76].forEach((dx, i) => {
        const cx = X.homes + dx, h = i === 1 ? 62 : 52;
        el('rect', { x: cx - 30, y: BY - h, width: 60, height: h, fill: colors[i], stroke: 'rgba(0,0,0,.15)', 'stroke-width': 2 }, g);
        el('polygon', { points: `${cx - 36},${BY - h} ${cx + 36},${BY - h} ${cx},${BY - h - 30}`, fill: '#b5533c', stroke: '#8e3d2b', 'stroke-width': 2 }, g);
        [-18, 6].forEach((wx) => B.homeWindows.push(el('rect', { x: cx + wx, y: BY - h + 12, width: 12, height: 14, rx: 2, class: 'trans', stroke: '#6b5a48', 'stroke-width': 1.5 }, g)));
        el('rect', { x: cx - 6, y: BY - 22, width: 12, height: 22, fill: '#6b4c3b' }, g);
      });
      // نیمکت بیکارها
      el('rect', { x: X.homes - 70, y: BY + 3, width: 140, height: 4, fill: '#8b6b4a' }, g);
      B.idle = [];
      for (let i = 0; i < 10; i++) {
        const p = person(X.homes - 63 + i * 14, BY + 4, '#9a9488', g, 0.75);
        p.setAttribute('opacity', 0);
        B.idle.push(p);
      }
      // حباب حال مردم
      B.bubble = el('g', { transform: `translate(${X.homes},${BY - 128})` }, g);
      el('rect', { x: -24, y: -22, width: 48, height: 40, rx: 14, fill: '#fff', stroke: '#cfc6b3', 'stroke-width': 2 }, B.bubble);
      el('polygon', { points: '-6,17 6,17 0,27', fill: '#fff' }, B.bubble);
      B.face = txt(0, 9, '😊', { 'font-size': 26 }, B.bubble);
    })();

    // نانوایی با سایبان راه‌راه و تابلوی قیمت
    (function () {
      const cx = X.shop, g = el('g', {});
      el('rect', { x: cx - 62, y: BY - 82, width: 124, height: 82, fill: '#fbf3e3', stroke: '#d9c9a8', 'stroke-width': 2 }, g);
      el('rect', { x: cx - 66, y: BY - 104, width: 132, height: 22, rx: 4, fill: '#7a4b2a' }, g);
      txt(cx, BY - 88, 'نانوایی 🍞', { 'font-size': 14, 'font-weight': 800, fill: '#ffe9c4' }, g);
      for (let i = 0; i < 8; i++) {
        const x = cx - 66 + i * 16.5;
        el('path', { d: `M${x},${BY - 82} h16.5 v12 a8.25,6 0 0 1 -16.5,0 z`, fill: i % 2 ? '#fff' : '#d8473a' }, g);
      }
      el('rect', { x: cx - 50, y: BY - 62, width: 64, height: 34, rx: 4, fill: '#2f4b3c', stroke: '#7a4b2a', 'stroke-width': 3 }, g);
      txt(cx - 18, BY - 50, 'قیمت نان', { 'font-size': 9, fill: '#cfe3d4' }, g);
      B.price = txt(cx - 18, BY - 34, '', { 'font-size': 14, 'font-weight': 800, fill: '#fff', class: 'price-board' }, g);
      el('rect', { x: cx + 24, y: BY - 46, width: 26, height: 46, fill: '#8d5a36' }, g);
      for (let i = 0; i < 3; i++) el('ellipse', { cx: cx - 38 + i * 20, cy: BY - 14, rx: 9, ry: 5, fill: '#d99a4e', stroke: '#a86b2a' }, g);
    })();

    // ---------- اطلاعات پایین صحنه ----------
    const info = {};
    const names = { shop: 'بازار', homes: 'خانوارها', factory: 'کارخانه', bank: 'بانک تجاری', cb: 'بانک مرکزی' };
    for (const k in names) {
      const cx = k === 'cb' ? (X.cb + X.press) / 2 : X[k];
      txt(cx, 350, names[k], { 'font-size': 14, 'font-weight': 800, fill: '#2b2a33' });
      info[k] = txt(cx, 370, '', { 'font-size': 12, fill: '#4b4639' });
    }

    // ---------- آدم‌ها ----------
    function person(x, y, color, parent, s) {
      s = s || 1;
      const g = el('g', { transform: `translate(${x},${y}) scale(${s})` }, parent);
      el('circle', { cx: 0, cy: -22, r: 5, fill: '#f1c9a5' }, g);
      el('rect', { x: -5, y: -16, width: 10, height: 13, rx: 4, fill: color }, g);
      el('rect', { x: -4, y: -4, width: 3, height: 8, fill: '#3d3d46', class: 'leg' }, g);
      el('rect', { x: 1, y: -4, width: 3, height: 8, fill: '#3d3d46', class: 'leg' }, g);
      return g;
    }
    const walkerLayer = el('g', {});
    const walkers = [];
    const shirt = ['#2471a3', '#c0392b', '#27ae60', '#8e44ad', '#d35400', '#16a085', '#2c3e50', '#e67e22', '#7f8c8d', '#c2185b'];
    for (let i = 0; i < 10; i++) {
      const g = person(0, 0, shirt[i], walkerLayer);
      const bag = el('rect', { x: 5, y: -10, width: 7, height: 8, rx: 1.5, fill: '#e9c48f', stroke: '#a7793d', opacity: 0 }, g);
      const toFactory = i % 3 === 2;
      walkers.push({ g, bag, x: rnd(X.shop + 40, X.factory - 60), dir: Math.random() < .5 ? -1 : 1, phase: rnd(0, 6), toFactory, active: true, y: BY + 11 + (i % 3) * 1.5 });
    }

    // ---------- سکه‌های در گردش (روی خیابان) ----------
    const coinLayer = el('g', {});
    const loopPts = [{ x: 470, y: 284 }, { x: 120, y: 284 }, { x: 120, y: 314 }, { x: 470, y: 314 }, { x: 470, y: 284 }];
    const loopLen = [];
    let tot = 0;
    for (let i = 0; i < loopPts.length - 1; i++) {
      const L = Math.hypot(loopPts[i + 1].x - loopPts[i].x, loopPts[i + 1].y - loopPts[i].y);
      loopLen.push({ a: loopPts[i], b: loopPts[i + 1], s: tot, L });
      tot += L;
    }
    function loopPos(t) {
      const d = t * tot;
      const seg = loopLen.find((g) => d >= g.s && d < g.s + g.L) || loopLen[loopLen.length - 1];
      const u = (d - seg.s) / seg.L;
      return { x: seg.a.x + (seg.b.x - seg.a.x) * u, y: seg.a.y + (seg.b.y - seg.a.y) * u };
    }
    let coins = [];

    // ---------- لایه افکت‌ها ----------
    const fxLayer = el('g', {});
    let fx = []; // {update(dt) → false یعنی تمام}

    // ---------- وضعیت ----------
    const st = { mood: null, speed: 1, out: 1, emp: 1, coinTarget: 12, printing: 0, lightningT: 3, smokeAcc: 0, gearA: 0, t: 0 };

    function setMood(m) {
      if (st.mood === m) return;
      st.mood = m;
      const M = MOODS[m];
      skyTop.style.stopColor = M.sky[0];
      skyBot.style.stopColor = M.sky[1];
      hillFar.style.fill = M.hill[0];
      hillNear.style.fill = M.hill[1];
      grass.style.fill = M.grass;
      sun.style.opacity = M.sun;
      rainLayer.style.opacity = M.rain;
      clouds.forEach((c, i) => {
        c.g.style.opacity = i < M.clouds ? 0.92 : 0;
        c.g.querySelectorAll('ellipse').forEach((e) => (e.style.fill = M.cloud));
      });
      B.face.textContent = M.face;
      document.body.dataset.mood = m;
    }

    // ---------- به‌روزرسانی با وضعیت اقتصاد ----------
    function update(s) {
      const f = s.history[0];
      setMood(s.year === 0 && s.unemployment < 0.03 ? 'good' : moodOf(s));
      st.speed = Math.min(3, s.V / f.V);
      st.out = s.T / s.Tcap;
      st.emp = 1 - s.unemployment;
      const ratio = (s.M + s.M2) / (f.M + f.M2);
      st.coinTarget = Math.round(Math.min(40, Math.max(4, 12 + 7 * Math.log2(ratio))));
      syncCoins();

      const lit = Math.round(st.out * 5);
      B.facWindows.forEach((w, i) => (w.style.fill = i < lit ? '#ffe08a' : '#5e5a54'));
      const litH = Math.round(st.emp * 6);
      B.homeWindows.forEach((w, i) => (w.style.fill = i < litH ? '#ffe08a' : '#4d4a46'));
      const idle = Math.min(10, Math.round(s.unemployment * 10 + 0.2));
      B.idle.forEach((p, i) => p.setAttribute('opacity', i < idle ? 1 : 0));
      const activeW = Math.max(2, Math.round(10 - idle));
      walkers.forEach((w, i) => { w.active = i < activeW; w.g.style.display = w.active ? '' : 'none'; });

      // جعبه‌های کالا = تولید
      B.boxes.innerHTML = '';
      const nb = Math.max(1, Math.min(10, Math.round(4 * s.T / f.T)));
      for (let i = 0; i < nb; i++) {
        const row = i < 4 ? 0 : i < 7 ? 1 : i < 9 ? 2 : 3;
        const idx = [0, 4, 7, 9][row];
        const x = X.factory + 88 + (i - idx) * 15 + row * 7.5, y = BY - 14 - row * 14;
        el('rect', { x, y, width: 14, height: 14, fill: '#c89b62', stroke: '#8a6638', 'stroke-width': 1.5 }, B.boxes);
      }
      // سکه‌های گاوصندوق = سپرده‌ها
      B.vault.innerHTML = '';
      const nv = Math.max(1, Math.min(9, Math.round(4 + 2.5 * Math.log2(s.M2 / f.M2))));
      for (let i = 0; i < nv; i++) el('ellipse', { cx: X.bank + 44 + 6, cy: BY - 4 - i * 5, rx: 9, ry: 3.5, fill: '#5dade2', stroke: '#2471a3' }, B.vault);

      B.price.textContent = big(breadPrice(s.P)) + ' ت';
      info.cb.textContent = 'پول نقد M: ' + big(s.M);
      info.bank.textContent = 'سپرده M′: ' + big(s.M2) + ' · ذخیره ' + fa(s.r * 100) + '٪';
      info.factory.textContent = 'تولید T: ' + fa(s.T, 1) + ' از ظرفیت ' + fa(s.Tcap, 1);
      info.homes.textContent = MOODS[st.mood].label + ' · V=' + fa(s.V, 1);
      info.shop.textContent = 'شاخص قیمت P: ' + fa(s.P, s.P < 1000 ? 1 : 0);
    }

    function syncCoins() {
      while (coins.length < st.coinTarget) {
        const dep = coins.length % 2 === 1;
        coins.push({ el: el('circle', { r: 6.5, fill: dep ? '#5dade2' : 'url(#gold)', stroke: dep ? '#1f5f8b' : '#a76d0b', 'stroke-width': 1.5 }, coinLayer), t: Math.random() });
      }
      while (coins.length > st.coinTarget) coins.pop().el.remove();
    }

    // ---------- افکت‌ها ----------
    function floater(x, y, text, color, delay) {
      const t = txt(x, y, text, { 'font-size': 22, 'font-weight': 800, fill: color, stroke: '#fff', 'stroke-width': 4, 'paint-order': 'stroke', opacity: 0 }, fxLayer);
      let a = -(delay || 0);
      fx.push({ update(dt) {
        a += dt;
        if (a < 0) return true;
        const k = a / 2.6;
        t.setAttribute('y', y - 46 * Math.min(1, k * 1.3));
        t.setAttribute('opacity', k < .15 ? k / .15 : k > .75 ? Math.max(0, (1 - k) / .25) : 1);
        if (k >= 1) { t.remove(); return false; }
        return true;
      } });
    }

    function banner(text) {
      const t = txt(W / 2, 140, text, { 'font-size': 54, 'font-weight': 800, fill: '#fff', stroke: 'rgba(0,0,0,.35)', 'stroke-width': 6, 'paint-order': 'stroke', opacity: 0 }, fxLayer);
      let a = 0;
      fx.push({ update(dt) {
        a += dt;
        const k = a / 1.6;
        const sc = 0.7 + 0.3 * Math.min(1, k * 3);
        t.setAttribute('transform', `translate(${W / 2},140) scale(${sc}) translate(${-W / 2},-140)`);
        t.setAttribute('opacity', k < .2 ? k / .2 : k > .7 ? Math.max(0, (1 - k) / .3) : 1);
        if (k >= 1) { t.remove(); return false; }
        return true;
      } });
    }

    function money(path, n, kind) {
      for (let i = 0; i < n; i++) {
        const g = el('g', { opacity: 0 }, fxLayer);
        if (kind === 'note') {
          el('rect', { x: -10, y: -6, width: 20, height: 12, rx: 2, fill: '#7cc47f', stroke: '#2e7d32', 'stroke-width': 1.5 }, g);
          el('circle', { r: 3.5, fill: '#2e7d32' }, g);
        } else {
          el('rect', { x: -10, y: -6, width: 20, height: 12, rx: 2, fill: '#b9b9b9', stroke: '#666', 'stroke-width': 1.5 }, g);
        }
        let a = -i * 0.09;
        const jx = rnd(-14, 14), jy = rnd(-12, 12), spin = rnd(-200, 200);
        fx.push({ update(dt) {
          a += dt;
          if (a < 0) return true;
          const u = a / 2.4;
          if (u >= 1) { g.remove(); return false; }
          const p = along(path, u);
          g.setAttribute('opacity', u > .9 ? (1 - u) * 10 : 1);
          g.setAttribute('transform', `translate(${p.x + jx * Math.sin(u * 3)},${p.y + jy * Math.sin(u * 3)}) rotate(${spin * a})`);
          return true;
        } });
      }
    }

    function popPrice() {
      B.price.classList.remove('pop');
      void B.price.getBBox();
      B.price.classList.add('pop');
    }

    // ---------- پایان سال ----------
    function yearEnd(prev, s, g) {
      banner('سال ' + fa(s.year));
      if (g > 0.005) {
        st.printing = 1.8;
        money(arc1.concat(arc2, arc3), Math.min(26, Math.round(g * 45) + 4), 'note');
        sound.press();
        floater(X.cb - 40, BY - 150, '+' + fa(g * 100) + '٪ پول', '#1f6f5c');
      } else if (g < -0.005) {
        money(arc1.slice().reverse(), Math.min(16, Math.round(-g * 45) + 3), 'gray');
        sound.shred();
        floater(X.cb - 40, BY - 150, '−' + fa(-g * 100) + '٪ پول', '#555');
      }
      const pc = (x) => (x >= 0 ? '+' : '−') + fa(Math.abs(x * 100), 1) + '٪';
      floater(X.shop, BY - 112, 'قیمت ' + pc(s.inflation), s.inflation > 0.05 ? '#c0392b' : s.inflation < -0.005 ? '#2471a3' : '#2f8a4c', 0.5);
      floater(X.factory, BY - 150, 'تولید ' + pc(s.dT), s.dT < 0 ? '#c0392b' : '#2f8a4c', 0.8);
      const du = s.unemployment - prev.unemployment;
      if (Math.abs(du) > 0.005) floater(X.homes, BY - 160, 'بیکاری ' + pc(du), du > 0 ? '#c0392b' : '#2f8a4c', 1.1);
      if (Math.abs(s.inflation) > 0.005) setTimeout(popPrice, 600);

      const m = moodOf(s);
      setTimeout(() => {
        if (m === 'hyper') { sound.alarm(); st.lightningT = 0.2; }
        else if (m === 'inflation') sound.register();
        else if (m === 'recession') sound.sad();
        else sound.good();
      }, 900);
    }

    function reset() {
      fx.forEach(() => {});
      fxLayer.innerHTML = '';
      fx = [];
      st.mood = null;
      st.printing = 0;
    }

    // ---------- حلقه انیمیشن ----------
    let last = 0;
    function frame(ts) {
      const dt = Math.min(0.05, (ts - last) / 1000 || 0);
      last = ts;
      st.t += dt;

      rays.setAttribute('transform', `rotate(${(st.t * 8) % 360})`);
      clouds.forEach((c) => {
        c.x += c.v * dt * (st.mood === 'hyper' ? 3 : 1);
        if (c.x > W + 80) { c.x = -120; c.y = rnd(20, 120); }
        c.g.setAttribute('transform', `translate(${c.x},${c.y})`);
      });
      if (st.mood === 'recession') {
        drops.forEach((d) => {
          d.y += d.v * dt; d.x -= 40 * dt;
          if (d.y > BY) { d.y = rnd(-20, 0); d.x = rnd(0, W + 50); }
          d.el.setAttribute('x1', d.x); d.el.setAttribute('y1', d.y);
          d.el.setAttribute('x2', d.x - 3); d.el.setAttribute('y2', d.y + 10);
        });
      }
      if (st.mood === 'hyper') {
        st.lightningT -= dt;
        if (st.lightningT <= 0) {
          st.lightningT = rnd(2.5, 6);
          let a = 0;
          fx.push({ update(d) { a += d; flash.setAttribute('opacity', a < .08 ? .7 : a < .16 ? .1 : a < .24 ? .5 : Math.max(0, .5 - (a - .24) * 2)); return a < .6; } });
          sound.thunder();
        }
      }

      // پرچم
      let d = `M${B.flagX},${B.flagY}`;
      for (let i = 0; i <= 6; i++) d += ` L${B.flagX + i * 5},${B.flagY + Math.sin(st.t * 5 - i * .8) * 2}`;
      for (let i = 6; i >= 0; i--) d += ` L${B.flagX + i * 5},${B.flagY + 16 + Math.sin(st.t * 5 - i * .8) * 2}`;
      B.flag.setAttribute('d', d + ' Z');

      // چاپخانه
      if (st.printing > 0) {
        st.printing -= dt;
        B.rollers.forEach((r, i) => {
          const [, x, y] = r.getAttribute('transform').match(/translate\(([^,]+),([^)]+)\)/);
          r.setAttribute('transform', `translate(${x},${y}) rotate(${(st.t * 720 * (i ? -1 : 1)) % 360})`);
        });
      }

      // کارخانه: چرخ‌دنده و دود
      st.gearA += dt * 90 * st.out * st.out;
      B.gear.setAttribute('transform', `translate(${X.factory - 56},${BY - 36}) rotate(${st.gearA % 360})`);
      st.smokeAcc += dt * 5 * Math.pow(st.out, 3);
      while (st.smokeAcc > 1) {
        st.smokeAcc -= 1;
        const c = B.chimneys[Math.random() < .5 ? 0 : 1];
        const dark = st.mood === 'hyper' || st.mood === 'recession';
        const p = el('circle', { cx: c.x, cy: c.y - 4, r: 5, fill: dark ? '#6d6a6a' : '#e8e8e8' }, fxLayer);
        let a = 0;
        const drift = rnd(10, 28);
        fx.push({ update(dt2) {
          a += dt2;
          const k = a / 3;
          p.setAttribute('cy', c.y - 4 - 70 * k);
          p.setAttribute('cx', c.x + drift * k * 2);
          p.setAttribute('r', 5 + 16 * k);
          p.setAttribute('opacity', 0.75 * (1 - k));
          if (k >= 1) { p.remove(); return false; }
          return true;
        } });
      }

      // آدم‌ها
      walkers.forEach((w) => {
        if (!w.active) return;
        const left = X.shop + 50, right = w.toFactory ? X.factory - 40 : X.homes + 20;
        w.x += w.dir * 28 * Math.min(2.2, st.speed) * dt;
        if (w.x < left) { w.x = left; w.dir = 1; w.bag.setAttribute('opacity', 1); }
        if (w.x > right) { w.x = right; w.dir = -1; w.bag.setAttribute('opacity', 0); }
        w.phase += dt * 10 * Math.min(2.2, st.speed);
        const bob = Math.abs(Math.sin(w.phase)) * 1.6;
        w.g.setAttribute('transform', `translate(${w.x.toFixed(1)},${(w.y - bob).toFixed(1)}) scale(${w.dir < 0 ? -0.85 : 0.85},0.85)`);
      });

      // سکه‌ها
      coins.forEach((c) => {
        c.t = (c.t + dt * 0.07 * st.speed) % 1;
        const p = loopPos(c.t);
        c.el.setAttribute('cx', p.x.toFixed(1));
        c.el.setAttribute('cy', p.y.toFixed(1));
      });

      fx = fx.filter((f) => f.update(dt));
      requestAnimationFrame(frame);
    }
    // رنگ‌های اولیه بدون انیمیشن (وگرنه از سیاه شروع می‌شود)
    svg.classList.add('no-trans');
    setMood('good');
    requestAnimationFrame(() => requestAnimationFrame(() => svg.classList.remove('no-trans')));
    requestAnimationFrame(frame);

    return { update, yearEnd, reset };
  };
})();
