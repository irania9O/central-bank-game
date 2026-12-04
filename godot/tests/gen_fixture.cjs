// تولید خروجی مرجع از مدل جاوااسکریپت برای مقایسه با پورت Godot
// اجرا: node godot/tests/gen_fixture.cjs
const fs = require('fs');
const path = require('path');
const { createEconomy, step } = require('../../model.js');
const seq = [
  [{ moneyChange: 0, r: 0.1 }, {}],
  [{ moneyChange: 0.3, r: 0.1 }, {}],
  [{ moneyChange: 0.05, r: 0.05 }, { vMul: 1.15 }],
  [{ moneyChange: -0.1, r: 0.2 }, { trust: 0.55 }],
  [{ moneyChange: 0.5, r: 0.1 }, { capMul: 0.93 }],
  [{ moneyChange: 1.0, r: 0.1 }, {}],
  [{ moneyChange: 2.0, r: 0.1 }, { vMul: 0.85 }],
  [{ moneyChange: 0.02, r: 0.1 }, {}],
];
const out = {};
for (const slack of [0, 0.2]) {
  let s = createEconomy({ slack });
  for (const [p, sh] of seq) s = step(s, p, sh);
  out['slack_' + slack] = s.history.map((h) => ({ P: h.P, T: h.T, M2: h.M2, V: h.V, unemployment: h.unemployment, inflation: h.inflation }));
}
fs.writeFileSync(path.join(__dirname, 'fixture_js.json'), JSON.stringify(out, null, 1));
console.log('fixture written');
