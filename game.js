// رابط کاربری بازی بانک مرکزی
(function () {
  'use strict';

  const { createEconomy, step } = window.QTM;
  const { CARDS, EVENTS, SCENARIOS, TUTORIAL } = window.CONTENT;

  const $ = (sel) => document.querySelector(sel);
  const SVGNS = 'http://www.w3.org/2000/svg';

  // ---------- قالب‌بندی اعداد فارسی ----------
  const fa = (n, d = 0) => Number(n).toLocaleString('fa-IR', { maximumFractionDigits: d, minimumFractionDigits: d });
  const pct = (x, d = 1, sign = true) => {
    const v = x * 100;
    const s = fa(Math.abs(v), d) + '٪';
    if (!sign || Math.abs(v) < 0.05) return s;
    return (v > 0 ? '+' : '−') + s;
  };
  const big = (n) => n >= 1e6 ? fa(n / 1e6, 1) + ' میلیون' : n >= 1e4 ? fa(n / 1e3, 0) + ' هزار' : fa(n, 0);
  const breadPrice = (P) => P * 50;

  // ---------- وضعیت بازی ----------
  const game = {
    key: null, sc: null, econ: null,
    policy: { moneyChange: 0, r: 0.10 },
    pendingShock: null,
    unlocked: new Set(loadCards()),
    fresh: new Set(),
    tut: -1,
    over: false,
    goodYears: 0,
    maxInflation: 0,
  };

  function loadCards() {
    try { return JSON.parse(localStorage.getItem('qtm-cards') || '[]'); } catch (e) { return []; }
  }
  function saveCards() {
    try { localStorage.setItem('qtm-cards', JSON.stringify([...game.unlocked])); } catch (e) { /* ignore */ }
  }

  // ---------- شروع سناریو ----------
  function startScenario(key) {
    game.key = key;
    game.started = true;
    game.sc = SCENARIOS[key];
    game.econ = createEconomy(game.sc.init);
    game.policy = { moneyChange: 0, r: game.econ.r };
    game.pendingShock = null;
    game.over = false;
    game.goodYears = 0;
    game.maxInflation = 0;
    $('#money').value = 0;
    $('#reserve').value = Math.round(game.econ.r * 100);
    $('#news-list').innerHTML = '';
    $('#scenario-name').textContent = game.sc.title;
    $('#goal').innerHTML = game.sc.goal;
    $('#btn-next').disabled = false;
    scene.reset();
    closeModal();

    addNews({
      title: key === 'recession' ? 'رکود! ۲۰٪ کارگران بیکارند' : 'سال اول ریاست تو بر بانک مرکزی',
      body: key === 'recession'
        ? 'قیمت‌ها بالا مانده‌اند و مردم پول کافی برای خرید همه تولیدات کارخانه‌ها ندارند؛ کارخانه‌ها کارگر اخراج کرده‌اند.'
        : 'اقتصاد در اشتغال کامل است: کارخانه‌ها با تمام ظرفیت کار می‌کنند. قیمت هر نان ' + fa(breadPrice(game.econ.P)) + ' تومان است.',
      lesson: key === 'recession' ? 'سؤال: اگر پول بیشتری چاپ کنی، قیمت بالا می‌رود یا تولید؟' : '',
    });
    unlock('say');
    rollEvent();
    applyForced();
    if (key === 'tutorial') { game.tut = 0; showTutorial(); } else { game.tut = -1; hideTutorial(); }
    render();
  }

  // ---------- یک سال ----------
  function nextYear() {
    if (game.over) return;
    const tstep = game.tut >= 0 ? TUTORIAL[game.tut] : null;
    if (tstep && !tstep.wait) { toast('اول راهنما را بخوان و «بعدی» را بزن 👇'); return; }
    if (tstep && tstep.require && !tstep.require(game)) { toast('طبق راهنما اسلایدر را تنظیم کن 👇'); return; }

    const prev = game.econ;
    const shock = game.pendingShock ? EVENTS[game.pendingShock] : null;
    const prevR = prev.r;
    game.econ = step(prev, game.policy, shock);
    const s = game.econ;

    game.maxInflation = Math.max(game.maxInflation, s.inflation);
    if (s.inflation >= -0.001 && s.inflation <= 0.05 && s.unemployment < 0.05) game.goodYears++;

    checkUnlocks(prev, s, prevR, shock);
    addNews(makeNews(prev, s, shock));
    scene.inject(game.policy.moneyChange);
    render(prev);

    if (tstep) { game.tut++; showTutorial(); }
    if (!checkEnd()) { rollEvent(); applyForced(); }
  }

  function rollEvent() {
    game.pendingShock = null;
    const sc = game.sc;
    if (sc.events && Math.random() < sc.eventChance && game.econ.year > 0) {
      game.pendingShock = sc.events[Math.floor(Math.random() * sc.events.length)];
    }
    const flash = $('#news-flash');
    if (game.pendingShock) {
      const e = EVENTS[game.pendingShock];
      flash.innerHTML = '<b>خبر فوری:</b> ' + e.title + ' — ' + e.text;
      flash.classList.remove('hidden');
    } else {
      flash.classList.add('hidden');
    }
  }

  function applyForced() {
    const f = game.sc.forced;
    const note = $('#forced-note');
    const slider = $('#money');
    if (!f) { note.classList.add('hidden'); slider.min = -20; return; }
    const min = f[Math.min(game.econ.year, f.length - 1)];
    slider.min = min;
    if (+slider.value < min) slider.value = min;
    note.innerHTML = '🏛️ دستور دولت: امسال دست‌کم <b>' + fa(min) + '٪</b> پول چاپ کن تا کسری بودجه پوشش داده شود.';
    note.classList.remove('hidden');
    readControls();
  }

  // ---------- باز شدن کارت‌ها ----------
  function unlock(id) {
    if (game.unlocked.has(id)) return;
    game.unlocked.add(id);
    game.fresh.add(id);
    saveCards();
    toast('📚 کارت تازه: <b>' + CARDS[id].title + '</b> — برای خواندن کلیک کن', () => showCards());
    updateCardCount();
  }

  function checkUnlocks(prev, s, prevR, shock) {
    const g = game.policy.moneyChange;
    if (g >= 0.15) unlock('cantillon');
    if (prev.unemployment > 0.03 && s.unemployment < prev.unemployment - 0.03 && g > 0) { unlock('locke'); unlock('hume'); }
    if (prev.unemployment < 0.01 && g >= 0.1 && s.inflation > 0.05) unlock('ricardo');
    const dv = s.V / prev.V - 1;
    if (Math.abs(dv) > 0.03) unlock('mill');
    if (dv > 0.03) unlock('petty');
    if (dv < -0.03) unlock('cambridge');
    if (Math.abs(s.r - prevR) > 0.001) unlock('fisher');
    if (shock && shock.unlock) shock.unlock.forEach(unlock);
  }

  // ---------- روزنامه ----------
  function makeNews(prev, s, shock) {
    const g = game.policy.moneyChange;
    const total = 'حجم کل پول ' + pct(s.dM) + '، تولید ' + pct(s.dT) + ' و قیمت‌ها ' + pct(s.inflation) + ' تغییر کرد. نان: ' + fa(breadPrice(s.P)) + ' تومان.';
    let title, lesson = '';
    const action = g > 0 ? 'بانک مرکزی ' + fa(g * 100) + '٪ پول چاپ کرد' : g < 0 ? 'بانک مرکزی ' + fa(-g * 100) + '٪ پول را جمع کرد' : 'بانک مرکزی حجم پول نقد را ثابت نگه داشت';

    if (s.inflation > 0.5) {
      title = '🔥 ابرتورم! قیمت‌ها ' + pct(s.inflation, 0) + ' بالا رفت';
      lesson = s.V > prev.V * 1.02
        ? 'مردم از پول فرار می‌کنند: چون فردا همه‌چیز گران‌تر است، پول را سریع خرج می‌کنند؛ پس V هم بالا رفت (' + fa(prev.V, 1) + ' ← ' + fa(s.V, 1) + ') و قیمت‌ها حتی سریع‌تر از پول بالا رفتند.'
        : 'تولید ثابت است و پول چند برابر شده؛ طبق MV = PT قیمت باید به همان نسبت بالا برود.';
    } else if (prev.unemployment > 0.02 && s.unemployment < prev.unemployment - 0.02) {
      title = '🏭 کارخانه‌ها دوباره استخدام می‌کنند';
      lesson = 'اثر هیوم و لاک: چون ظرفیت خالی و کارگر بیکار وجود داشت، پول اضافه اول به خرید و تولید بیشتر (T) تبدیل شد، نه قیمت بالاتر.';
    } else if (s.inflation > 0.05 && prev.unemployment < 0.02) {
      title = '📈 تورم ' + pct(s.inflation, 0, false) + '؛ تولید تغییری نکرد';
      lesson = 'خنثایی پول (ریکاردو): کارخانه‌ها با تمام ظرفیت کار می‌کردند، پس T نمی‌توانست بالا برود و پول اضافه فقط P را بالا برد.';
    } else if (s.unemployment > 0.05 && s.unemployment > prev.unemployment + 0.01) {
      title = '📉 رکود: بیکاری به ' + pct(s.unemployment, 0, false) + ' رسید';
      lesson = 'مخارج پولی (MV + M′V′) کمتر از ارزش تولید در قیمت‌های فعلی است. قیمت‌ها کند پایین می‌آیند، پس کارخانه‌ها تولید را کم کردند.';
    } else if (s.unemployment > 0.03) {
      title = '😟 هنوز ' + pct(s.unemployment, 0, false) + ' کارگران بیکارند';
      lesson = 'قیمت‌ها آرام پایین می‌آیند و اقتصاد کم‌کم خودش درست می‌شود (کلاسیک‌ها)، اما پول بیشتر می‌تواند سریع‌تر کمک کند.';
    } else if (s.inflation < -0.005) {
      title = '🔻 قیمت‌ها ' + pct(-s.inflation, 1, false) + ' ارزان شد';
      lesson = 'کارخانه‌ها هر سال کمی بیشتر تولید می‌کنند (T↑). اگر پول ثابت بماند، طبق MV = PT قیمت باید پایین بیاید.';
    } else if (s.inflation > 0.05) {
      title = '📈 تورم ' + pct(s.inflation, 0, false);
      lesson = 'رشد پول از رشد تولید بیشتر بوده؛ تفاوت آن‌ها به تورم تبدیل می‌شود.';
    } else {
      title = '✅ سال آرام: تورم ' + pct(s.inflation, 1, false);
      lesson = 'رشد پول تقریباً هم‌اندازه رشد تولید بود؛ پس قیمت‌ها تقریباً ثابت ماندند.';
    }

    let body = action + '. ' + total;
    if (shock) body = shock.title + ' ' + body;
    return { title: 'سال ' + fa(s.year) + ' — ' + title, body, lesson };
  }

  function addNews(n) {
    const el = document.createElement('div');
    el.className = 'news-item';
    el.innerHTML = '<h3>' + n.title + '</h3><p>' + n.body + '</p>' + (n.lesson ? '<p class="lesson">💡 ' + n.lesson + '</p>' : '');
    $('#news-list').prepend(el);
  }

  // ---------- پایان سناریو ----------
  function checkEnd() {
    const s = game.econ, sc = game.sc;
    let done = s.year >= sc.years;
    if (game.key === 'recession' && s.unemployment < 0.03) done = true;
    if (!done) return false;
    game.over = true;
    $('#btn-next').disabled = true;
    $('#news-flash').classList.add('hidden');
    setTimeout(showEnd, 900);
    return true;
  }

  function showEnd() {
    const s = game.econ, h = s.history, first = h[0];
    let title, score = '', lines = [];
    if (game.key === 'stability') {
      const win = game.goodYears >= 8;
      title = win ? '🏆 آفرین! قیمت‌ها را ثابت نگه داشتی' : '😕 ثبات قیمت به دست نیامد';
      score = fa(game.goodYears) + ' / ' + fa(sc().years);
      lines.push('سال‌های خوب (تورم ۰ تا ۵٪ و بیکاری زیر ۵٪): ' + fa(game.goodYears));
      lines.push('درس: برای ثبات قیمت، حجم پول باید تقریباً هم‌اندازه تولید رشد کند (MV = PT) و تغییرات V را هم جبران کرد.');
    } else if (game.key === 'recession') {
      const win = s.unemployment < 0.03 && game.maxInflation <= 0.10;
      title = win ? '🏆 اقتصاد از رکود خارج شد!' : s.unemployment < 0.03 ? '⚠️ از رکود خارج شدی، اما با تورم زیاد' : '😕 رکود ادامه دارد';
      score = 'بیکاری: ' + pct(s.unemployment, 1, false);
      lines.push('بیشترین تورم سالانه: ' + pct(game.maxInflation, 1, false));
      lines.push('درس (هیوم و لاک): وقتی کارگر بیکار و ظرفیت خالی هست، پول بیشتر اول تولید و اشتغال را بالا می‌برد. بعد از رسیدن به اشتغال کامل، فقط قیمت بالا می‌رود.');
    } else if (game.key === 'hyper') {
      title = '🔥 پایان ابرتورم';
      score = 'نان: ' + fa(breadPrice(first.P)) + ' ← ' + big(breadPrice(s.P)) + ' تومان';
      lines.push('کل پول ' + fa((s.M + s.M2) / (first.M + first.M2), 1) + ' برابر شد.');
      lines.push('قیمت‌ها ' + fa(s.P / first.P, 1) + ' برابر شد.');
      lines.push('سرعت گردش پول ' + fa(first.V, 1) + ' ← ' + fa(s.V, 1));
      lines.push(s.P / first.P > (s.M + s.M2) / (first.M + first.M2)
        ? 'درس: قیمت‌ها حتی بیشتر از پول بالا رفتند، چون در تورم شدید مردم پول را نگه نمی‌دارند (k پایین، V بالا). فرض «V ثابت» فیشر در ابرتورم برقرار نیست!'
        : 'درس: قیمت‌ها تقریباً هم‌پای پول بالا رفتند؛ چون تولید (T) نمی‌تواند پا به پای چاپ پول رشد کند، پول اضافه فقط قیمت را بالا می‌برد.');
      unlock('fisher'); unlock('mill');
    } else {
      title = '🎓 پایان';
      lines.push('قیمت نان: ' + fa(breadPrice(first.P)) + ' ← ' + fa(breadPrice(s.P)) + ' تومان');
      lines.push('حالا سناریوهای «ثبات قیمت» و «خروج از رکود» را امتحان کن.');
    }
    hideTutorial();
    openModal(
      '<h1>' + title + '</h1>' + (score ? '<div class="score">' + score + '</div>' : '') +
      '<ul class="result-list">' + lines.map((l) => '<li>' + l + '</li>').join('') + '</ul>' +
      '<div class="modal-actions"><button class="primary" data-act="menu">منوی سناریوها</button>' +
      '<button class="secondary" data-act="retry">دوباره</button>' +
      '<button class="secondary" data-act="close">دیدن نمودارها</button></div>'
    );
  }
  const sc = () => game.sc;

  // ---------- نمایش ----------
  function render(prev) {
    const s = game.econ;
    $('#year').textContent = fa(s.year);
    $('#year-limit').textContent = isFinite(game.sc.years) ? ' از ' + fa(game.sc.years) : '';

    setTerm('#eq-M', big(s.M), prev && s.M / prev.M - 1);
    setTerm('#eq-V', fa(s.V, 2), prev && s.V / prev.V - 1);
    setTerm('#eq-M2', big(s.M2), prev && s.M2 / prev.M2 - 1);
    setTerm('#eq-V2', fa(s.V2, 2), prev && s.V2 / prev.V2 - 1);
    setTerm('#eq-P', fa(s.P, s.P < 1000 ? 1 : 0), prev && s.P / prev.P - 1);
    setTerm('#eq-T', fa(s.T, 1), prev && s.T / prev.T - 1);
    $('#eq-k').textContent = fa(1 / s.V, 3);
    $('#eq-total').textContent = 'کل مخارج سال: ' + big(s.M * s.V + s.M2 * s.V2) + ' = ' + fa(s.P, 1) + ' × ' + fa(s.T, 1);

    setStat('#st-infl', pct(s.inflation), s.inflation > 0.05 ? 'up' : s.inflation < -0.005 ? 'down' : 'ok');
    setStat('#st-unemp', pct(s.unemployment, 1, false), s.unemployment > 0.05 ? 'up' : 'ok');
    setStat('#st-growth', pct(s.year ? s.dT : 0), s.dT < 0 ? 'up' : 'ok');
    setStat('#st-bread', big(breadPrice(s.P)) + ' ت', s.inflation > 0.05 ? 'up' : '');

    drawChart();
    scene.update(s);
    updateCardCount();
  }

  function setTerm(sel, text, change) {
    const el = $(sel);
    el.textContent = text;
    const term = el.parentElement;
    term.classList.remove('flash-up', 'flash-down');
    if (change && Math.abs(change) > 0.005) {
      void term.offsetWidth;
      term.classList.add(change > 0 ? 'flash-up' : 'flash-down');
      setTimeout(() => term.classList.remove('flash-up', 'flash-down'), 1800);
    }
  }
  function setStat(sel, text, cls) {
    const el = $(sel);
    el.textContent = text;
    el.className = cls || '';
  }

  // ---------- نمودار ----------
  function drawChart() {
    const cv = $('#chart');
    const dpr = window.devicePixelRatio || 1;
    const W = cv.clientWidth || 560, H = Math.round(W * 0.36);
    cv.width = W * dpr; cv.height = H * dpr;
    cv.style.height = H + 'px';
    const ctx = cv.getContext('2d');
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, W, H);

    const h = game.econ.history, f = h[0];
    const series = [
      { color: '#c0392b', v: h.map((x) => x.P / f.P) },
      { color: '#c9842b', v: h.map((x) => (x.M + x.M2) / (f.M + f.M2)) },
      { color: '#1f6f5c', v: h.map((x) => x.T / f.T) },
      { color: '#6c5ce7', v: h.map((x) => x.V / f.V) },
    ];
    const all = series.flatMap((s) => s.v);
    let lo = Math.min(0.8, ...all), hi = Math.max(1.3, ...all);
    const log = hi / lo > 5;
    const tf = log ? Math.log10 : (x) => x;
    if (!log) { lo = Math.max(0, lo - 0.05); hi += 0.05; }
    const pad = { l: 44, r: 12, t: 14, b: 22 };
    const n = Math.max(10, h.length - 1);
    const X = (i) => W - pad.r - (i / n) * (W - pad.l - pad.r); // راست به چپ: سال ۰ در راست
    const Y = (v) => pad.t + (1 - (tf(v) - tf(lo)) / (tf(hi) - tf(lo))) * (H - pad.t - pad.b);

    ctx.font = '11px Vazirmatn, Tahoma, sans-serif';
    ctx.fillStyle = '#7a7466';
    ctx.strokeStyle = '#eee5d3';
    ctx.lineWidth = 1;
    const ticks = log ? niceLogTicks(lo, hi) : niceTicks(lo, hi);
    ticks.forEach((t) => {
      const y = Y(t);
      ctx.beginPath(); ctx.moveTo(pad.l, y); ctx.lineTo(W - pad.r, y); ctx.stroke();
      ctx.textAlign = 'right';
      ctx.fillText('×' + fa(t, t < 10 ? 1 : 0), pad.l - 4, y + 4);
    });
    ctx.textAlign = 'center';
    for (let i = 0; i <= n; i += n > 20 ? 5 : 2) ctx.fillText(fa(i), X(i), H - 6);
    if (log) { ctx.textAlign = 'left'; ctx.fillText('مقیاس لگاریتمی', pad.l + 4, pad.t + 2); }
    // خط پایه ۱
    ctx.strokeStyle = '#cbbfa6'; ctx.setLineDash([4, 4]);
    ctx.beginPath(); ctx.moveTo(pad.l, Y(1)); ctx.lineTo(W - pad.r, Y(1)); ctx.stroke();
    ctx.setLineDash([]);

    series.forEach((s) => {
      ctx.strokeStyle = s.color; ctx.lineWidth = 2.5; ctx.beginPath();
      s.v.forEach((v, i) => (i ? ctx.lineTo(X(i), Y(v)) : ctx.moveTo(X(i), Y(v))));
      ctx.stroke();
      const last = s.v.length - 1;
      ctx.fillStyle = s.color; ctx.beginPath(); ctx.arc(X(last), Y(s.v[last]), 3.5, 0, 7); ctx.fill();
    });
  }
  function niceTicks(lo, hi) {
    const span = hi - lo, raw = span / 4;
    const mag = Math.pow(10, Math.floor(Math.log10(raw)));
    const stepv = [1, 2, 2.5, 5, 10].map((m) => m * mag).find((m) => span / m <= 5);
    const out = [];
    for (let t = Math.ceil(lo / stepv) * stepv; t <= hi + 1e-9; t += stepv) out.push(+t.toFixed(6));
    return out;
  }
  function niceLogTicks(lo, hi) {
    const out = [];
    for (let e = Math.floor(Math.log10(lo)); e <= Math.ceil(Math.log10(hi)); e++) {
      [1, 3].forEach((m) => { const t = m * Math.pow(10, e); if (t >= lo && t <= hi) out.push(t); });
    }
    return out;
  }

  // ---------- صحنه شهر ----------
  const scene = (function () {
    const svg = $('#scene');
    const B = {
      cb: { x: 880, y: 95, icon: '🏛️', name: 'بانک مرکزی', color: '#1f6f5c' },
      bank: { x: 690, y: 95, icon: '🏦', name: 'بانک تجاری', color: '#2471a3' },
      factory: { x: 500, y: 215, icon: '🏭', name: 'کارخانه', color: '#7f8c8d' },
      homes: { x: 300, y: 95, icon: '🏘️', name: 'خانوارها', color: '#c9842b' },
      shop: { x: 110, y: 215, icon: '🏪', name: 'بازار', color: '#c0392b' },
    };
    // مسیر چرخش پول: کارخانه ← خانوارها ← بازار ← کارخانه
    const loop = [B.factory, B.homes, B.shop, { x: 300, y: 300 }, B.factory];
    const info = {};
    let workers = [];
    let coins = [];
    let bursts = [];
    let speed = 1;
    let target = 12;
    let last = 0;

    const el = (tag, attrs, parent) => {
      const e = document.createElementNS(SVGNS, tag);
      for (const k in attrs) e.setAttribute(k, attrs[k]);
      (parent || svg).appendChild(e);
      return e;
    };
    const text = (x, y, str, cls, parent) => { const t = el('text', { x, y, 'text-anchor': 'middle', class: cls }, parent); t.textContent = str; return t; };

    function arrow(a, b, label, dashed, color) {
      const dx = b.x - a.x, dy = b.y - a.y, L = Math.hypot(dx, dy);
      const ux = dx / L, uy = dy / L, off = 62;
      const x1 = a.x + ux * off, y1 = a.y + uy * off, x2 = b.x - ux * off, y2 = b.y - uy * off;
      el('line', { x1, y1, x2, y2, stroke: color || '#cbbfa6', 'stroke-width': 3, 'stroke-dasharray': dashed ? '8 6' : '', 'marker-end': 'url(#arr)' });
      if (label) text((x1 + x2) / 2, (y1 + y2) / 2 - 8, label, 'building-info');
    }

    function build() {
      svg.innerHTML = '';
      const defs = el('defs', {});
      const m = el('marker', { id: 'arr', viewBox: '0 0 10 10', refX: 8, refY: 5, markerWidth: 6, markerHeight: 6, orient: 'auto' }, defs);
      el('path', { d: 'M0,0 L10,5 L0,10 z', fill: '#b5a98f' }, m);
      const glow = el('radialGradient', { id: 'gold' }, defs);
      el('stop', { offset: '0%', 'stop-color': '#fff6c2' }, glow);
      el('stop', { offset: '100%', 'stop-color': '#e0a526' }, glow);

      // زمین
      el('rect', { x: 0, y: 0, width: 1000, height: 320, fill: '#eaf4f0', rx: 12 });
      el('rect', { x: 0, y: 270, width: 1000, height: 50, fill: '#dfeadf' });

      arrow(B.cb, B.bank, 'پول تازه', true, '#1f6f5c');
      arrow(B.bank, B.factory, 'وام', true, '#2471a3');
      arrow(B.factory, B.homes, 'دستمزد');
      arrow(B.homes, B.shop, 'خرید');
      // بازگشت درآمد فروش از بازار به کارخانه (از پایین)
      el('path', { d: 'M 160 260 Q 300 320 440 260', fill: 'none', stroke: '#cbbfa6', 'stroke-width': 3, 'marker-end': 'url(#arr)' });
      text(300, 312, 'درآمد فروش', 'building-info');

      for (const k in B) {
        const b = B[k];
        const g = el('g', {});
        el('rect', { x: b.x - 58, y: b.y - 58, width: 116, height: 92, rx: 16, fill: '#fff', stroke: b.color, 'stroke-width': 3 }, g);
        text(b.x, b.y - 8, b.icon, '', g).setAttribute('font-size', '42');
        text(b.x, b.y + 26, b.name, 'building-label', g);
        info[k] = text(b.x, b.y + 54, '', k === 'shop' ? 'price-tag' : 'building-info', g);
      }
      // کارگرها زیر خانوارها
      workers = [];
      for (let i = 0; i < 10; i++) {
        const x = B.homes.x - 63 + i * 14, y = B.homes.y - 76;
        const w = el('g', {});
        el('circle', { cx: x, cy: y - 7, r: 4 }, w);
        el('rect', { x: x - 4, y: y - 2, width: 8, height: 10, rx: 3 }, w);
        workers.push(w);
      }
      text(B.homes.x, B.homes.y - 92, 'کارگرها (خاکستری = بیکار)', 'building-info');
      coins = []; bursts = [];
    }

    // موقعیت روی مسیر حلقه با پارامتر t در [0,1)
    const segs = [];
    function prepLoop() {
      let total = 0;
      for (let i = 0; i < loop.length - 1; i++) {
        const L = Math.hypot(loop[i + 1].x - loop[i].x, loop[i + 1].y - loop[i].y);
        segs.push({ a: loop[i], b: loop[i + 1], L, start: total });
        total += L;
      }
      segs.forEach((s) => { s.start /= total; s.L /= total; });
    }
    function posOnLoop(t) {
      const s = segs.find((g) => t >= g.start && t < g.start + g.L) || segs[segs.length - 1];
      const u = (t - s.start) / s.L;
      return { x: s.a.x + (s.b.x - s.a.x) * u, y: s.a.y + (s.b.y - s.a.y) * u };
    }

    function syncCoins() {
      while (coins.length < target) {
        const deposit = coins.length % 2 === 1;
        const c = el('circle', { r: 7, fill: deposit ? '#5dade2' : 'url(#gold)', stroke: deposit ? '#2471a3' : '#b9770e', 'stroke-width': 1.5 });
        coins.push({ el: c, t: Math.random() });
      }
      while (coins.length > target) coins.pop().el.remove();
    }

    function frame(ts) {
      const dt = Math.min(0.05, (ts - last) / 1000 || 0);
      last = ts;
      coins.forEach((c) => {
        c.t = (c.t + dt * 0.08 * speed) % 1;
        const p = posOnLoop(c.t);
        c.el.setAttribute('cx', p.x); c.el.setAttribute('cy', p.y);
      });
      bursts = bursts.filter((b) => {
        b.u += dt * 0.6;
        if (b.u >= 1) { b.el.remove(); return false; }
        if (b.u < 0) return true;
        const path = b.path, n = path.length - 1;
        const seg = Math.min(n - 1, Math.floor(b.u * n)), uu = b.u * n - seg;
        const a = path[seg], c = path[seg + 1];
        b.el.setAttribute('cx', a.x + (c.x - a.x) * uu + b.jx);
        b.el.setAttribute('cy', a.y + (c.y - a.y) * uu + b.jy);
        return true;
      });
      requestAnimationFrame(frame);
    }

    function reset() { build(); }

    function update(s) {
      const f = s.history[0];
      const ratio = (s.M + s.M2) / (f.M + f.M2);
      target = Math.round(Math.min(40, Math.max(4, 12 + 8 * Math.log2(ratio))));
      speed = s.V / f.V;
      syncCoins();
      info.cb.textContent = 'پول نقد: ' + big(s.M);
      info.bank.textContent = 'سپرده: ' + big(s.M2) + ' · ذخیره ' + fa(s.r * 100) + '٪';
      info.factory.textContent = 'تولید: ' + fa(s.T, 1) + ' از ' + fa(s.Tcap, 1);
      info.homes.textContent = 'V = ' + fa(s.V, 2) + ' · k = ' + fa(1 / s.V, 2);
      info.shop.textContent = '🍞 نان: ' + big(breadPrice(s.P)) + ' تومان';
      const unemployed = Math.round(s.unemployment * 10);
      workers.forEach((w, i) => w.setAttribute('fill', i < 10 - unemployed ? '#2b2a33' : '#c8c2b4'));
    }

    // پول تازه: سکه‌های طلایی از بانک مرکزی به بانک، کارخانه و خانوارها (اثر کانتیون)
    function inject(g) {
      if (Math.abs(g) < 0.005) return;
      const n = Math.min(24, Math.round(Math.abs(g) * 40) + 3);
      const path = g > 0 ? [B.cb, B.bank, B.factory, B.homes] : [B.bank, B.cb];
      for (let i = 0; i < n; i++) {
        const c = el('circle', { r: 8, fill: g > 0 ? 'url(#gold)' : '#aaa', stroke: g > 0 ? '#e67e22' : '#666', 'stroke-width': 2 });
        bursts.push({ el: c, path, u: -i * 0.04, jx: (Math.random() - 0.5) * 24, jy: (Math.random() - 0.5) * 24 });
      }
      bursts.forEach((b) => { if (b.u < 0) b.el.setAttribute('cx', -50); });
    }

    prepLoop();
    build();
    requestAnimationFrame(frame);
    return { reset, update, inject };
  })();

  // ---------- کنترل‌ها ----------
  function readControls() {
    const g = +$('#money').value, r = +$('#reserve').value;
    game.policy.moneyChange = g / 100;
    game.policy.r = r / 100;
    $('#money-out').textContent = (g > 0 ? '+' : g < 0 ? '−' : '') + fa(Math.abs(g)) + '٪';
    $('#reserve-out').textContent = fa(r) + '٪';
  }
  $('#money').addEventListener('input', readControls);
  $('#reserve').addEventListener('input', readControls);
  $('#btn-next').addEventListener('click', nextYear);
  document.addEventListener('keydown', (e) => {
    if (e.key === 'Enter' && $('#modal').classList.contains('hidden')) nextYear();
  });

  // ---------- آموزش ----------
  function showTutorial() {
    document.querySelectorAll('.highlight').forEach((e) => e.classList.remove('highlight'));
    const st = TUTORIAL[game.tut];
    if (!st) { hideTutorial(); game.tut = -1; return; }
    $('#tutorial').classList.remove('hidden');
    $('#tutorial-text').innerHTML = '(' + fa(game.tut + 1) + '/' + fa(TUTORIAL.length) + ') ' + st.text;
    $('#tutorial-next').classList.toggle('hidden', !!st.wait);
    $('#tutorial-next').textContent = game.tut === TUTORIAL.length - 1 ? 'شروع بازی!' : 'بعدی';
    const t = $(st.target);
    if (t) { t.classList.add('highlight'); t.scrollIntoView({ behavior: 'smooth', block: 'nearest' }); }
  }
  function hideTutorial() {
    $('#tutorial').classList.add('hidden');
    document.querySelectorAll('.highlight').forEach((e) => e.classList.remove('highlight'));
  }
  $('#tutorial-next').addEventListener('click', () => { game.tut++; showTutorial(); });

  // ---------- پنجره‌ها ----------
  function openModal(html) {
    $('#modal-box').innerHTML = html;
    $('#modal').classList.remove('hidden');
  }
  function closeModal() { $('#modal').classList.add('hidden'); }

  function showMenu() {
    const cards = Object.entries(SCENARIOS).map(([k, s]) =>
      '<button class="scenario-card" data-scn="' + k + '"><b>' + s.title + '</b><small>' + s.desc + '</small></button>').join('');
    openModal(
      '<h1>🏛️ بانک مرکزی</h1>' +
      '<p class="sub">تو رئیس بانک مرکزی هستی. پول چاپ کن یا جمع کن و ببین قیمت‌ها، تولید و اشتغال چه می‌شوند. ' +
      'این بازی «نظریه مقداری پول» را نشان می‌دهد: <b dir="ltr">MV = PT</b></p>' +
      '<div class="scenario-grid">' + cards + '</div>' +
      (game.started && !game.over ? '<div class="modal-actions"><button class="secondary" data-act="close">ادامه بازی فعلی</button></div>' : '')
    );
  }

  function showCards() {
    const html = Object.entries(CARDS).map(([id, c]) => {
      const open = game.unlocked.has(id);
      return '<div class="ecard ' + (open ? '' : 'locked') + (game.fresh.has(id) ? ' new' : '') + '">' +
        '<h3>' + (open ? c.title : '🔒 ' + c.title) + '</h3><div class="era">' + c.era + '</div>' +
        (open ? '<p>' + c.text + '</p><div class="formula">' + c.formula + '</div>' : '<p>' + c.hint + '</p>') +
        '</div>';
    }).join('');
    game.fresh.clear();
    openModal('<h1>📚 دانشنامه نظریه مقداری پول</h1><p class="sub">' + fa(game.unlocked.size) + ' از ' + fa(Object.keys(CARDS).length) +
      ' کارت باز شده. با بازی کردن کارت‌های بیشتری کشف کن.</p><div class="card-grid">' + html + '</div>' +
      '<div class="modal-actions"><button class="primary" data-act="close">بستن</button></div>');
    updateCardCount();
  }
  function updateCardCount() {
    $('#cards-count').textContent = '(' + fa(game.unlocked.size) + '/' + fa(Object.keys(CARDS).length) + ')';
  }

  $('#modal').addEventListener('click', (e) => {
    const scn = e.target.closest('[data-scn]');
    if (scn) return startScenario(scn.dataset.scn);
    const act = e.target.closest('[data-act]');
    if (act) {
      if (act.dataset.act === 'close') closeModal();
      if (act.dataset.act === 'menu') showMenu();
      if (act.dataset.act === 'retry') startScenario(game.key);
    }
    if (e.target.id === 'modal' && game.started) closeModal();
  });
  $('#btn-menu').addEventListener('click', showMenu);
  $('#btn-cards').addEventListener('click', showCards);

  let toastTimer;
  function toast(html, onClick) {
    const t = $('#toast');
    t.innerHTML = html;
    t.classList.remove('hidden');
    t.onclick = () => { t.classList.add('hidden'); if (onClick) onClick(); };
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => t.classList.add('hidden'), 4500);
  }

  window.addEventListener('resize', () => game.econ && drawChart());

  // شروع
  readControls();
  game.key = 'sandbox'; game.sc = SCENARIOS.sandbox; game.econ = createEconomy();
  render();
  showMenu();
})();
