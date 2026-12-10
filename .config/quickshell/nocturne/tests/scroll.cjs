const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const ctx = vm.createContext({});
vm.runInContext(fs.readFileSync(path.join(__dirname, '../Scroll.js'), 'utf8'), ctx);

const view = { contentHeight: 500, height: 200, contentY: 0 };
assert.equal(ctx.maxY(view), 300);
assert.equal(ctx.clamp(view, -40), 0);
assert.equal(ctx.clamp(view, 420), 300);
assert.equal(ctx.to(view, 120), 120);
assert.equal(view.contentY, 120);
assert.equal(ctx.by(view, 120), 240);
assert.equal(ctx.by(view, 500), 300);
assert.equal(ctx.up(view), 220);
assert.equal(ctx.down(view), 300);
assert.equal(ctx.top(view), 0);
assert.equal(ctx.bottom(view), 300);
assert.equal(ctx.top(view), 0);
assert.equal(ctx.pageDown(view), 170);
assert.equal(ctx.pageUp(view), 0);

const short = { contentHeight: 90, height: 200, contentY: 0 };
assert.equal(ctx.maxY(short), 0);
assert.equal(ctx.by(short, 80), 0);
assert.equal(ctx.bottom(short), 0);


console.log('Scroll clamping, line and page movement passed');
