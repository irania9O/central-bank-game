// اجرا: node test.cjs
const assert = require('assert');
const { createEconomy, step } = require('./model.js');

const near = (a, b, tol = 1e-6) => Math.abs(a - b) <= tol * Math.max(1, Math.abs(b));
let passed = 0;
function test(name, fn) { fn(); passed++; console.log('✓', name); }

test('identity MV + M\'V\' = PT always holds', () => {
  let s = createEconomy();
  for (const g of [0.1, -0.1, 0.5, 0, 0.02]) {
    s = step(s, { moneyChange: g, r: 0.1 });
    assert(near(s.M * s.V + s.M2 * s.V2, s.P * s.T));
  }
});

test('full employment, no growth: doubling M doubles P, T unchanged (Ricardo)', () => {
  let s = createEconomy({ growth: 0 });
  const P0 = s.P, T0 = s.T;
  s = step(s, { moneyChange: 1, r: 0.1 });
  assert(near(s.P, 2 * P0), `P=${s.P}`);
  assert(near(s.T, T0));
  assert(near(s.inflation, 1));
});

test('slack economy: more money raises output first, not prices (Hume)', () => {
  let s = createEconomy({ slack: 0.2, growth: 0 });
  const T0 = s.T;
  s = step(s, { moneyChange: 0.2, r: 0.1 });
  assert(s.T > T0 * 1.15, `T=${s.T}`);
  assert(s.inflation <= 1e-9, `inflation=${s.inflation}`);
  assert(s.unemployment < 0.05);
  // after full employment, more money only raises prices
  s = step(s, { moneyChange: 0.3, r: 0.1 });
  assert(s.inflation > 0.2, `inflation=${s.inflation}`);
});

test('Cambridge: k = 1/V', () => {
  const s = createEconomy();
  const snap = s.history[0];
  assert(near(snap.k * snap.V, 1));
});

test('lower reserve ratio creates more deposits (M\')', () => {
  const s = createEconomy();
  const a = step(s, { moneyChange: 0, r: 0.2 });
  const b = step(s, { moneyChange: 0, r: 0.05 });
  assert(b.M2 > a.M2);
});

test('high inflation raises velocity (flight from money)', () => {
  let s = createEconomy({ growth: 0 });
  s = step(s, { moneyChange: 1, r: 0.1 });
  const V1 = s.V;
  s = step(s, { moneyChange: 1, r: 0.1 });
  assert(s.V > V1);
});

test('bank panic shrinks deposits and causes unemployment', () => {
  let s = createEconomy();
  s = step(s, { moneyChange: 0.02, r: 0.1 }, { trust: 0.5 });
  assert(s.unemployment > 0.1, `u=${s.unemployment}`);
});

console.log(`\n${passed} tests passed`);
