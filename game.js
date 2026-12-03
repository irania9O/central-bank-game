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
    render(prev);
    scene.yearEnd(prev, s, game.policy.moneyChange);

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
    sound.unlock();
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

  // ---------- صحنه و صدا ----------
  const sound = window.createSound();
  const scene = window.createScene($('#scene'), { fa, big, breadPrice, sound });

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
  const soundBtn = $('#btn-sound');
  const soundIcon = () => (soundBtn.textContent = sound.isMuted() ? '🔇' : '🔊');
  soundBtn.addEventListener('click', () => { sound.toggle(); soundIcon(); });
  soundIcon();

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
