process.env.TZ = 'Europe/Paris';
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const A = {};
vm.createContext(A);
vm.runInContext(fs.readFileSync(path.join(__dirname, '../Agenda.js'), 'utf8'), A);

const plain = (v) => JSON.parse(JSON.stringify(v));
const at = (s) => new Date(s).getTime();
const meeting = (over) => Object.assign({id: 'u|x', title: 'Standup', start: '2026-12-09T14:00:00+01:00', end: '2026-12-09T14:30:00+01:00', allDay: false, link: 'https://meet.google.com/abc-defg-hij', source: 'invite', reminded: false}, over || {});

assert.equal(A.countdown(meeting(), at('2026-12-09T13:48:00+01:00')), 'in 12 min');
assert.equal(A.countdown(meeting(), at('2026-12-09T13:59:30+01:00')), 'now');
assert.equal(A.countdown(meeting(), at('2026-12-09T14:20:00+01:00')), 'now');
assert.equal(A.countdown(meeting(), at('2026-12-09T11:00:00+01:00')), '14:00');
assert.equal(A.countdown(meeting(), at('2026-12-08T13:50:00+01:00')), '14:00');

assert.equal(A.imminent(meeting(), at('2026-12-09T13:46:00+01:00')), true);
assert.equal(A.imminent(meeting(), at('2026-12-09T13:44:00+01:00')), false);
assert.equal(A.imminent(meeting(), at('2026-12-09T14:31:00+01:00')), false);

assert.equal(A.joinable(meeting(), at('2026-12-09T13:49:00+01:00')), false);
assert.equal(A.joinable(meeting(), at('2026-12-09T13:51:00+01:00')), true);
assert.equal(A.joinable(meeting(), at('2026-12-09T14:29:00+01:00')), true);
assert.equal(A.joinable(meeting(), at('2026-12-09T14:31:00+01:00')), false);
assert.equal(A.joinable(meeting({link: ''}), at('2026-12-09T13:55:00+01:00')), false);

assert.equal(A.current(meeting(), at('2026-12-09T14:10:00+01:00')), true);
assert.equal(A.current(meeting(), at('2026-12-09T13:59:00+01:00')), false);

assert.equal(A.inReminderWindow(meeting(), at('2026-12-09T13:54:59+01:00')), false);
assert.equal(A.inReminderWindow(meeting(), at('2026-12-09T13:55:00+01:00')), true);
assert.equal(A.inReminderWindow(meeting(), at('2026-12-09T14:04:59+01:00')), true);
assert.equal(A.inReminderWindow(meeting(), at('2026-12-09T14:05:00+01:00')), false);
assert.equal(A.inReminderWindow(meeting({allDay: true}), at('2026-12-09T13:58:00+01:00')), false);

const list = [
  meeting({id: 'a', start: '2026-12-09T09:00:00+01:00', end: '2026-12-09T09:30:00+01:00'}),
  meeting({id: 'b'}),
  meeting({id: 'c', allDay: true, start: '2026-12-10T00:00:00+01:00', end: '2026-12-11T00:00:00+01:00'}),
  meeting({id: 'd', start: '2026-12-11T10:00:00+01:00', end: '2026-12-11T11:00:00+01:00'}),
];
assert.equal(A.nextMeeting(list, at('2026-12-09T10:00:00+01:00')).id, 'b');
assert.equal(A.nextMeeting(list, at('2026-12-09T14:10:00+01:00')).id, 'b');
assert.equal(A.nextMeeting(list, at('2026-12-09T15:00:00+01:00')).id, 'd');
assert.equal(A.nextMeeting(list, at('2026-12-12T15:00:00+01:00')), null);

const groups = A.groupByDay(list, at('2026-12-09T10:00:00+01:00'));
assert.deepEqual(plain(groups.map(g => [g.label, g.date, g.meetings.map(m => m.id).join('')])), [
  ['Today', '2026-12-09', 'ab'], ['Tomorrow', '2026-12-10', 'c'], ['Fri 11 Dec', '2026-12-11', 'd'],
]);
assert.deepEqual(plain(A.groupByDay(list, at('2026-12-09T10:00:00+01:00'), true).map(g => g.meetings.map(m => m.id).join(''))), ['b', 'c', 'd']);

const grid = A.monthGrid(2026, 12);
assert.equal(grid.length, 42);
assert.equal(grid[0].date, '2026-11-30');
assert.equal(grid[0].inMonth, false);
assert.deepEqual(plain(grid[1]), {date: '2026-12-01', day: 1, inMonth: true});
assert.equal(grid[41].date, '2027-01-10');
assert.equal(A.monthGrid(2027, 3)[0].date, '2027-03-01');
assert.equal(A.monthGrid(2027, 4)[0].date, '2027-03-29');
assert.equal(A.monthGrid(2026, 3).filter(c => c.inMonth).length, 31);
assert.equal(A.shiftMonth('2026-12', 1), '2027-01');
assert.equal(A.shiftMonth('2026-01', -1), '2025-12');
assert.equal(A.addDays('2026-12-31', 1), '2027-01-01');
assert.equal(A.addDays('2026-03-29', 1), '2026-03-30');
assert.equal(A.dayKey(at('2026-12-09T23:30:00+01:00')), '2026-12-09');

const form = {id: '', title: 'Call', date: '2026-12-09', start: '16:30', end: '17:00', allDay: false, link: ' https://x.test ', notes: 'PIN', repeat: 'none'};
let r = A.validateEvent(form);
assert.equal(r.ok, true);
assert.deepEqual(plain(r.event), {title: 'Call', start: '2026-12-09T16:30', end: '2026-12-09T17:00', allDay: false, link: 'https://x.test', notes: 'PIN', repeat: 'none'});
r = A.validateEvent(Object.assign({}, form, {id: 'abc'}));
assert.equal(r.event.id, 'abc');
assert.equal(A.validateEvent(Object.assign({}, form, {title: '  '})).error, 'Title is required');
assert.equal(A.validateEvent(Object.assign({}, form, {start: '24:00'})).error, 'Start must be HH:MM');
assert.equal(A.validateEvent(Object.assign({}, form, {end: '9:5'})).error, 'End must be HH:MM');
assert.equal(A.validateEvent(Object.assign({}, form, {end: '16:30'})).error, 'End must be after start');
assert.equal(A.validateEvent(Object.assign({}, form, {date: '2026-02-30'})).error, 'Date must be YYYY-MM-DD');
assert.equal(A.validateEvent(Object.assign({}, form, {repeat: 'hourly'})).error, 'Repeat must be none, daily, weekdays or weekly');
r = A.validateEvent(Object.assign({}, form, {allDay: true, start: '', end: ''}));
assert.equal(r.ok, true);
assert.equal(r.event.start, '2026-12-09T00:00');
assert.equal(r.event.end, '2026-12-10T00:00');
assert.deepEqual(plain(A.formFor(meeting({source: 'own', ownId: 'z1', notes: 'n', start: '2026-12-09T16:30:00+01:00', end: '2026-12-09T17:00:00+01:00'}), '2026-12-09')),
  {id: 'z1', title: 'Standup', date: '2026-12-09', start: '16:30', end: '17:00', allDay: false, link: 'https://meet.google.com/abc-defg-hij', notes: 'n', repeat: 'none'});
assert.deepEqual(plain(A.formFor(null, '2026-12-12')), {id: '', title: '', date: '2026-12-12', start: '09:00', end: '09:30', allDay: false, link: '', notes: '', repeat: 'none'});

const now = at('2026-12-09T14:00:00+01:00');
assert.equal(A.syncedLabel(null, now), 'starting…');
assert.equal(A.syncedLabel({state: 'indexing'}, now), 'indexing…');
assert.equal(A.syncedLabel({state: 'ready', thunderbird: false, lastSync: 0}, now), 'Thunderbird closed');
assert.equal(A.syncedLabel({state: 'ready', thunderbird: true, lastSync: now / 1000 - 20}, now), 'synced just now');
assert.equal(A.syncedLabel({state: 'ready', thunderbird: true, lastSync: now / 1000 - 600}, now), 'synced 10 min ago');
assert.equal(A.syncedLabel({state: 'ready', thunderbird: true, lastSync: now / 1000 - 7300}, now), 'synced 2 h ago');

assert.deepEqual(plain(A.reminderFlips([meeting({id: 'a', reminded: false})], [meeting({id: 'a', reminded: true}), meeting({id: 'b', reminded: true})]).map(m => m.id)), ['a']);
assert.deepEqual(plain(A.reminderFlips(null, [meeting({id: 'a', reminded: true})])), []);
assert.equal(A.timeRange(meeting()), '14:00–14:30');
assert.equal(A.timeRange(meeting({allDay: true})), 'all day');
assert.equal(A.todayNext(list, at('2026-12-09T10:00:00+01:00')).id, 'b');
assert.equal(A.todayNext(list, at('2026-12-09T15:00:00+01:00')), null);
assert.equal(A.todayNext([meeting({id: 'late', start: '2026-12-09T23:30:00+01:00', end: '2026-12-10T00:30:00+01:00'})], at('2026-12-10T00:10:00+01:00')).id, 'late');
assert.equal(A.barLabel(meeting(), at('2026-12-09T13:48:00+01:00')), 'in 12 min');
assert.equal(A.barLabel(meeting(), at('2026-12-09T11:00:00+01:00')), 'at 14:00');
assert.equal(A.barLabel(meeting(), at('2026-12-09T14:10:00+01:00')), 'now');
console.log('agenda ok');
