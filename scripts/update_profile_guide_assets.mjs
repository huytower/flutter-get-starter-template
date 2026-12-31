import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const assetPath = path.join(root, 'assets/lottie/first_investment_guide.json');
const investment = JSON.parse(fs.readFileSync(assetPath, 'utf8'));
// Rectangles are in the embedded 392 x 780 screenshots, before the [20, 124] inset.
const investmentTargets = {
  'Customize category': [12, 255, 92, 100],
  Stock: [27, 514, 82, 88],
  AAPL: [27, 674, 67, 38],
  Save: [94, 724, 204, 45],
  'AAPL investment': [12, 255, 89, 100],
  Amount: [156, 382, 78, 34],
  'TCB 1234': [122, 481, 123, 65],
  'Record Investment': [85, 564, 222, 44],
};

function align(guide, label, rect) {
  const center = [20 + rect[0] + rect[2] / 2, 124 + rect[1] + rect[3] / 2];
  const focus = guide.layers.find(layer => layer.nm === label + ' focus');
  if (focus) {
    focus.shapes[0].p.k = center;
    focus.shapes[0].s.k = rect.slice(2);
  }
  const ripple = guide.layers.find(layer => layer.nm === label + ' ripple');
  if (ripple) ripple.ks.p.k = [...center, 0];
  const pointer = guide.layers.find(layer => layer.nm === label + ' touch pointer');
  if (pointer) {
    // The pointer lands at the center of the hit target, matching the ripple.
    pointer.ks.p.k.forEach((frame, index) => {
      frame.s = index === 0 ? [center[0] + 16, center[1] + 18, 0] : [...center, 0];
    });
  }
}
for (const [label, rect] of Object.entries(investmentTargets)) {
  align(investment, label, rect);
}
const flash = investment.layers.find(layer => layer.nm === 'Submit press flash');
const submit = investment.layers.find(layer => layer.nm === 'Record Investment focus');
flash.shapes[0].p.k = submit.shapes[0].p.k;
flash.shapes[0].s.k = submit.shapes[0].s.k;
fs.writeFileSync(assetPath, JSON.stringify(investment) + '\n');

const frames = process.argv[2];
if (frames) {
  const targets = JSON.parse(fs.readFileSync(path.join(frames, 'targets.json'), 'utf8'));
  const clone = value => structuredClone(value);
  const guide = {v: '5.12.2', fr: 60, ip: 0, op: 660, w: 432, h: 940,
    nm: 'Record your first debt', ddd: 0, assets: [], layers: [],
    fonts: {list: [{fName: 'Guide', fFamily: 'packages/theme/PlusJakartaSans', fStyle: 'Regular', ascent: 75}]},
    markers: []};
  function text(label, y, size, start, end) {
    return {ty: 5, nm: label, ip: start, op: end, st: 0, sr: 1,
      ks: {o: {a: 0, k: 100}, r: {a: 0, k: 0}, p: {a: 0, k: [216, y, 0]},
        a: {a: 0, k: [0, 0, 0]}, s: {a: 0, k: [100, 100, 100]}},
      t: {d: {k: [{t: start, s: {t: label, f: 'Guide', s: size, j: 2,
        tr: 0, lh: size * 1.3, ls: 0, fc: [0.06, 0.13, 0.18]}}]}}};
  }
  guide.layers.push(text('Record your first debt', 45, 25, 0, 660));
  const steps = [
    ['Choose a debt category', 0, 120, 'liability_form', 'category'],
    ['Enter the debt name', 120, 240, 'liability_named', 'name'],
    ['Tap Save', 240, 360, 'liability_named', 'save'],
    ['Enter amount and receiving wallet', 360, 500, 'liability_ready', null],
    ['Tap Borrowed from', 500, 620, 'liability_ready', 'record'],
    ['First debt walkthrough complete', 620, 660, 'liability_ready', null],
  ];
  for (const [caption, start, end, screenshot, target] of steps) {
    guide.markers.push({cm: caption, tm: start, dr: end - start});
    guide.layers.push(text(caption, 80, 17, start, end));
    if (target) {
      const label = caption;
      for (const suffix of [' focus', ' ripple', ' touch pointer']) {
        const source = investment.layers.find(layer => layer.nm === 'Record Investment' + suffix);
        const layer = clone(source);
        const shift = start + 15 - 602;
        // Borrow accent uses PrjSemanticColorScheme.liability (violet600).
        for (const shape of layer.shapes) {
          if (shape.c && shape.c.k[0] !== 1) {
            shape.c.k = [124 / 255, 58 / 255, 237 / 255, 1];
          }
        }
        layer.nm = label + suffix;
        layer.ip += shift;
        layer.op = Math.min(end, layer.op + shift);
        for (const property of Object.values(layer.ks)) {
          if (property.a === 1) property.k.forEach(frame => {frame.t += shift;});
        }
        guide.layers.push(layer);
      }
      align(guide, label, targets[target]);
    }
    if (!guide.assets.some(asset => asset.id === screenshot)) {
      guide.assets.push({id: screenshot, w: 392, h: 780, u: '', e: 1,
        p: 'data:image/png;base64,' + fs.readFileSync(path.join(frames, screenshot + '.png')).toString('base64')});
    }
    const layer = clone(investment.layers.find(layer => layer.ty === 2));
    layer.nm = screenshot;
    layer.refId = screenshot;
    layer.ip = start;
    layer.op = end;
    layer.ks.o = {a: 0, k: 100};
    guide.layers.push(layer);
  }
  // Overlay labels and pointers must stay above every screenshot.
  guide.layers.sort((a, b) => (a.ty === 2 ? 1 : 0) - (b.ty === 2 ? 1 : 0));
  for (const name of ['Screenshot frame', 'Guide background']) {
    const layer = clone(investment.layers.find(layer => layer.nm === name));
    layer.op = 660;
    guide.layers.push(layer);
  }
  guide.layers.forEach((layer, index) => {layer.ind = index + 1;});
  fs.writeFileSync(path.join(root, 'assets/lottie/first_liability_guide.json'), JSON.stringify(guide) + '\n');
}
