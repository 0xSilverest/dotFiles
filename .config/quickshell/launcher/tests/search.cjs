const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const ctx = vm.createContext({});
vm.runInContext(fs.readFileSync(path.join(__dirname, '../Search.js'), 'utf8'), ctx);
const entries = [
  { id: 'firefox', name: 'Firefox', genericName: 'Web Browser', keywords: ['Internet'] },
  { id: 'files', name: 'Files', genericName: 'File Manager', keywords: ['Folders'] },
  { id: 'kitty', name: 'Kitty', genericName: 'Terminal', keywords: [] },
  { id: 'hidden', name: 'Firefox Hidden', noDisplay: true },
  { id: 'tool', name: 'Tool', keywords: ['Firefox'] }
];
const ids = query => Array.from(ctx.search(entries, query), entry => entry.id);
assert.deepEqual(ids('ffx'), ['firefox', 'tool']);
assert.deepEqual(ids('FIREFOX'), ['firefox', 'tool']);
assert.deepEqual(ids('web internet'), ['firefox']);
assert.deepEqual(ids('web folders'), []);
assert.deepEqual(ids('   '), ['files', 'firefox', 'kitty', 'tool']);
assert.deepEqual(ids('not-an-installed-app'), []);
assert.deepEqual(ids('terminal'), ['kitty']);
assert.deepEqual(Array.from(ctx.search([], '')), []);
assert.deepEqual(Array.from(ctx.search([{ name: 'Plain' }], 'plain'), entry => entry.name), ['Plain']);
assert.equal(entries[0].id, 'firefox');
console.log('Search assertions passed');
const history = {
  kitty: { count: 10, lastUsed: 100 },
  tool: { count: 10, lastUsed: 200 },
  firefox: { count: 1, lastUsed: 500 }
};
const ranked = query => Array.from(ctx.search(entries, query, history), entry => entry.id);
assert.deepEqual(ranked(''), ['tool', 'kitty', 'firefox', 'files']);
assert.deepEqual(ranked('firefox'), ['firefox', 'tool']);
assert.deepEqual(ranked('not-an-installed-app'), []);
assert.deepEqual(Array.from(ctx.search([
  { id: 'a', name: 'Alpha', order: 2 },
  { id: 'z', name: 'Zeta', order: 0 }
], ''), entry => entry.id), ['z', 'a']);
assert.deepEqual(Array.from(ctx.search([
  { id: 'a', name: 'Alpha', order: 2 },
  { id: 'z', name: 'Zeta', order: 0, keywords: ['Alpha'] }
], 'alpha'), entry => entry.id), ['a', 'z']);
console.log('Ranking assertions passed');
