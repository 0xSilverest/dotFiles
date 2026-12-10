const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const ctx = vm.createContext({});
vm.runInContext(fs.readFileSync(path.join(__dirname, '../Windows.js'), 'utf8'), ctx);
vm.runInContext(fs.readFileSync(path.join(__dirname, '../Search.js'), 'utf8'), ctx);
const windows = [
  { address: '0x1', title: 'Project notes', lastIpcObject: { class: 'kitty', focusHistoryID: 2, mapped: true, workspace: { name: 'λ' } } },
  { address: '0x2', title: 'Documentation', lastIpcObject: { class: 'firefox', focusHistoryID: 0, mapped: true, workspace: { name: 'β' } } },
  { address: '', title: 'Unready', lastIpcObject: {} },
  { address: '0x3', title: 'Unmapped', lastIpcObject: { mapped: false } },
  { address: '0x4', title: '', lastIpcObject: { class: 'unknown', focusHistoryID: -1 } },
  { address: '0x5', title: '', lastIpcObject: {} }
];
const entries = ctx.entries(windows, name => name === 'kitty' ? { name: 'Kitty Terminal', icon: 'kitty' } : null);
assert.deepEqual(Array.from(entries, entry => entry.id), ['0x1', '0x2', '0x4', '0x5']);
assert.equal(entries[0].icon, 'kitty');
assert.equal(entries[0].workspace, 'λ');
assert.equal(entries[0].kind, 'window');
assert.equal(entries[2].name, 'unknown');
assert.equal(entries[3].name, 'Untitled window');
assert.deepEqual(Array.from(ctx.search(entries, ''), entry => entry.id), ['0x2', '0x1', '0x4', '0x5']);
assert.deepEqual(Array.from(ctx.search(entries, 'terminal notes'), entry => entry.id), ['0x1']);
assert.deepEqual(Array.from(ctx.entries([], () => null)), []);
console.log('Window search assertions passed');
assert.deepEqual(Array.from(ctx.focusCommand('0x1a', false)), ['hyprctl', 'dispatch', 'focuswindow address:0x1a']);
assert.deepEqual(Array.from(ctx.focusCommand('0x1a', true)), ['hyprctl', 'dispatch', 'hl.dsp.focus({window = "address:0x1a"})']);
assert.deepEqual(Array.from(ctx.focusCommand('0x1; bad', true)), []);
assert.deepEqual(Array.from(ctx.focusCommand('abc123', true)), ['hyprctl', 'dispatch', 'hl.dsp.focus({window = "address:0xabc123"})']);
const raw = ctx.entries([{ address: '0xabc', title: 'Raw title', class: 'kitty', mapped: true, focusHistoryID: 3, workspace: { name: 'raw-ws' } }], () => ({ name: 'Kitty Terminal', icon: 'kitty' }));
assert.equal(raw[0].genericName, 'kitty');
assert.equal(raw[0].order, 3);
assert.equal(raw[0].workspace, 'raw-ws');
