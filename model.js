// مدل اقتصادی بازی — منطق خالص، بدون DOM
// معادله فیشر:   M·V + M'·V' = P·T
// معادله کمبریج: M = k·P·T   →   k = 1/V
(function (root) {
  'use strict';

  const DEFAULTS = {
    M: 1000,        // پول نقد (اسکناس و سکه)
    r: 0.10,        // نسبت ذخیره قانونی
    V: 4,           // سرعت گردش پول نقد
    V2: 2,          // سرعت گردش سپرده‌ها (V')
    P: 100,         // شاخص قیمت
    growth: 0.02,   // رشد سالانه ظرفیت تولید (بهره‌وری)
    leak: 0.15,     // بخشی از وام‌ها که به صورت نقد بیرون می‌ماند
    lambda: 0.4,    // سرعت پایین آمدن قیمت‌ها (قیمت‌ها رو به پایین چسبنده‌اند)
    slack: 0,       // سهم ظرفیت بیکار در شروع (۰ = اشتغال کامل)
  };

  const clamp = (x, a, b) => Math.min(b, Math.max(a, x));

  // ضریب فزاینده: هر واحد پول نقد چند واحد سپرده بانکی می‌سازد
  function multiplier(r, leak) {
    return (1 - r) / (r + leak);
  }

  function snapshot(s) {
    return {
      year: s.year, M: s.M, M2: s.M2, r: s.r, V: s.V, V2: s.V2,
      S: s.S, P: s.P, T: s.T, Tcap: s.Tcap, k: 1 / s.V,
      inflation: s.inflation, unemployment: s.unemployment,
      dM: s.dM || 0, dT: s.dT || 0, regime: s.regime, shock: s.shock || null,
    };
  }

  function createEconomy(opts) {
    const o = Object.assign({}, DEFAULTS, opts || {});
    const M2 = o.M * multiplier(o.r, o.leak);
    const S = o.M * o.V + M2 * o.V2;
    const T = S / o.P;
    const Tcap = T / (1 - o.slack);
    const s = {
      year: 0, M: o.M, r: o.r, M2, V: o.V, V2: o.V2, Vbase: o.V, V2base: o.V2,
      trust: 1, P: o.P, T, Tcap, S, growth: o.growth, leak: o.leak, lambda: o.lambda,
      inflation: 0, unemployment: 1 - T / Tcap, regime: o.slack > 0 ? 'slack' : 'full',
    };
    s.history = [snapshot(s)];
    return s;
  }

  /**
   * یک سال جلو می‌رود.
   * policy: { moneyChange: درصد تغییر پول نقد (0.1 = +۱۰٪), r: نسبت ذخیره قانونی }
   * shock:  { vMul: ضریب تغییر دائمی سرعت گردش, trust: اعتماد به بانک‌ها (۰..۱), capMul: ضریب تغییر ظرفیت تولید }
   */
  function step(prev, policy, shock) {
    shock = shock || {};
    const s = Object.assign({}, prev);
    s.year = prev.year + 1;
    s.shock = shock.id || null;

    // ۱) بانک مرکزی: پول نقد و ذخیره قانونی
    s.M = Math.max(1, prev.M * (1 + policy.moneyChange));
    s.r = clamp(policy.r, 0.02, 0.9);

    // ۲) بانک‌های تجاری: سپرده‌ها (M') با ضریب فزاینده و اعتماد مردم
    s.trust = shock.trust != null ? shock.trust : prev.trust + (1 - prev.trust) * 0.5;
    s.M2 = s.M * multiplier(s.r, s.leak) * s.trust;

    // ۳) سرعت گردش: پایه + فرار از پول در تورم بالا (مردم پول را سریع خرج می‌کنند)
    s.Vbase = prev.Vbase * (shock.vMul || 1);
    s.V2base = prev.V2base * (shock.vMul || 1);
    const flight = 1 + Math.min(1.5, Math.max(0, prev.inflation - 0.10) * 0.8);
    s.V = s.Vbase * flight;
    s.V2 = s.V2base * flight;

    // ۴) ظرفیت تولید کارخانه‌ها
    s.Tcap = prev.Tcap * (1 + s.growth) * (shock.capMul || 1);

    // ۵) کل مخارج پولی جامعه
    s.S = s.M * s.V + s.M2 * s.V2;

    // ۶) قیمت‌ها: بالا رفتن آزاد است، پایین آمدن کند (چسبندگی)
    const Ptarget = s.S / s.Tcap; // قیمتی که در اشتغال کامل لازم است
    if (Ptarget >= prev.P) {
      s.P = Ptarget;                       // اشتغال کامل: پول اضافه فقط قیمت را بالا می‌برد
      s.regime = 'full';
    } else {
      s.P = prev.P - s.lambda * (prev.P - Ptarget); // قیمت کمی پایین می‌آید
      s.regime = 'slack';                  // ظرفیت خالی: تولید کمتر از توان
    }

    // ۷) تولید/معاملات واقعی از اتحاد PT = MV + M'V'
    s.T = s.S / s.P;
    s.unemployment = clamp(1 - s.T / s.Tcap, 0, 1);
    s.inflation = s.P / prev.P - 1;
    s.dM = (s.M + s.M2) / (prev.M + prev.M2) - 1;
    s.dT = s.T / prev.T - 1;

    s.history = prev.history.concat([snapshot(s)]);
    return s;
  }

  const api = { DEFAULTS, multiplier, createEconomy, step };
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
  else root.QTM = api;
})(typeof window !== 'undefined' ? window : globalThis);
