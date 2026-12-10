var MINUTE = 60000;
var DAYS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
var MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
var REPEATS = ["none", "daily", "weekdays", "weekly"];

function pad(n) {
    return (n < 10 ? "0" : "") + n;
}
function startMs(meeting) {
    return new Date(meeting.start).getTime();
}
function endMs(meeting) {
    return new Date(meeting.end).getTime();
}
function clock(ms) {
    var d = new Date(ms);
    return pad(d.getHours()) + ":" + pad(d.getMinutes());
}
function dayKey(ms) {
    var d = new Date(ms);
    return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate());
}
function parseDay(key) {
    var p = String(key).split("-").map(Number);
    return new Date(p[0], p[1] - 1, p[2]);
}
function addDays(key, n) {
    var d = parseDay(key);
    d.setDate(d.getDate() + n);
    return dayKey(d.getTime());
}
function shiftMonth(ym, n) {
    var p = String(ym).split("-").map(Number);
    var d = new Date(p[0], p[1] - 1 + n, 1);
    return d.getFullYear() + "-" + pad(d.getMonth() + 1);
}
function nextMeeting(meetings, nowMs) {
    var list = meetings || [];
    for (var i = 0; i < list.length; i++) {
        if (!list[i].allDay && endMs(list[i]) > nowMs) return list[i];
    }
    return null;
}
function countdown(meeting, nowMs) {
    var start = startMs(meeting);
    if (nowMs >= start - MINUTE && nowMs < endMs(meeting)) return "now";
    var left = start - nowMs;
    if (left > 0 && left < 60 * MINUTE) return "in " + Math.ceil(left / MINUTE) + " min";
    return clock(start);
}
function imminent(meeting, nowMs) {
    var start = startMs(meeting);
    return !meeting.allDay && nowMs < endMs(meeting) && start - nowMs < 15 * MINUTE;
}
function joinable(meeting, nowMs) {
    return !!meeting.link && nowMs >= startMs(meeting) - 10 * MINUTE && nowMs < endMs(meeting);
}
function current(meeting, nowMs) {
    return nowMs >= startMs(meeting) && nowMs < endMs(meeting);
}
function inReminderWindow(meeting, nowMs) {
    var start = startMs(meeting);
    return !meeting.allDay && nowMs >= start - 5 * MINUTE && nowMs < start + 5 * MINUTE;
}
function dayLabel(key, nowMs) {
    var today = dayKey(nowMs);
    if (key === today) return "Today";
    if (key === addDays(today, 1)) return "Tomorrow";
    var d = parseDay(key);
    return DAYS[d.getDay()] + " " + d.getDate() + " " + MONTHS[d.getMonth()];
}
function groupByDay(meetings, nowMs, upcomingOnly) {
    var groups = [];
    var byKey = {};
    (meetings || []).forEach(function(meeting) {
        if (upcomingOnly && endMs(meeting) <= nowMs) return;
        var key = dayKey(startMs(meeting));
        if (!byKey[key]) {
            byKey[key] = {label: dayLabel(key, nowMs), date: key, meetings: []};
            groups.push(byKey[key]);
        }
        byKey[key].meetings.push(meeting);
    });
    groups.sort(function(a, b) { return a.date < b.date ? -1 : a.date > b.date ? 1 : 0; });
    return groups;
}
function monthGrid(year, month) {
    var first = new Date(year, month - 1, 1);
    var offset = (first.getDay() + 6) % 7;
    var cells = [];
    for (var i = 0; i < 42; i++) {
        var d = new Date(year, month - 1, 1 - offset + i);
        cells.push({date: dayKey(d.getTime()), day: d.getDate(), inMonth: d.getMonth() === month - 1});
    }
    return cells;
}
function validTime(text) {
    var m = /^(\d{1,2}):(\d{2})$/.exec(String(text || "").trim());
    if (!m) return null;
    var h = Number(m[1]), min = Number(m[2]);
    if (h > 23 || min > 59 || m[1].length !== 2) return null;
    return pad(h) + ":" + pad(min);
}
function validDate(text) {
    var m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(String(text || "").trim());
    if (!m) return null;
    var d = new Date(Number(m[1]), Number(m[2]) - 1, Number(m[3]));
    if (d.getFullYear() !== Number(m[1]) || d.getMonth() !== Number(m[2]) - 1 || d.getDate() !== Number(m[3])) return null;
    return m[0];
}
function validateEvent(form) {
    var title = String(form.title || "").trim();
    if (!title) return {ok: false, error: "Title is required", event: null};
    var date = validDate(form.date);
    if (!date) return {ok: false, error: "Date must be YYYY-MM-DD", event: null};
    var repeat = form.repeat || "none";
    if (REPEATS.indexOf(repeat) < 0) return {ok: false, error: "Repeat must be none, daily, weekdays or weekly", event: null};
    var start, end;
    if (form.allDay) {
        start = date + "T00:00";
        end = addDays(date, 1) + "T00:00";
    } else {
        var s = validTime(form.start);
        if (!s) return {ok: false, error: "Start must be HH:MM", event: null};
        var e = validTime(form.end);
        if (!e) return {ok: false, error: "End must be HH:MM", event: null};
        if (e <= s) return {ok: false, error: "End must be after start", event: null};
        start = date + "T" + s;
        end = date + "T" + e;
    }
    var event = {title: title, start: start, end: end, allDay: !!form.allDay, link: String(form.link || "").trim(), notes: String(form.notes || ""), repeat: repeat};
    if (form.id) event.id = form.id;
    return {ok: true, error: "", event: event};
}
function formFor(meeting, date) {
    if (!meeting) return {id: "", title: "", date: date, start: "09:00", end: "09:30", allDay: false, link: "", notes: "", repeat: "none"};
    return {id: meeting.ownId || "", title: meeting.title, date: dayKey(startMs(meeting)), start: clock(startMs(meeting)), end: clock(endMs(meeting)), allDay: !!meeting.allDay, link: meeting.link || "", notes: meeting.notes || "", repeat: meeting.repeat || "none"};
}
function syncedLabel(snapshot, nowMs) {
    if (!snapshot) return "starting…";
    if (snapshot.state === "indexing") return "indexing…";
    if (!snapshot.thunderbird) return "Thunderbird closed";
    var age = Math.max(0, nowMs / 1000 - (snapshot.lastSync || 0));
    if (age < 60) return "synced just now";
    if (age < 3600) return "synced " + Math.floor(age / 60) + " min ago";
    return "synced " + Math.floor(age / 3600) + " h ago";
}
function reminderFlips(previous, next) {
    if (!previous) return [];
    var before = {};
    previous.forEach(function(m) { before[m.id] = m.reminded; });
    return (next || []).filter(function(m) { return m.reminded && before[m.id] === false; });
}
function timeRange(meeting) {
    if (meeting.allDay) return "all day";
    return clock(startMs(meeting)) + "–" + clock(endMs(meeting));
}
function todayNext(meetings, nowMs) {
    var next = nextMeeting(meetings, nowMs);
    if (!next) return null;
    return current(next, nowMs) || dayKey(startMs(next)) === dayKey(nowMs) ? next : null;
}
function barLabel(meeting, nowMs) {
    var text = countdown(meeting, nowMs);
    return text === "now" || text.indexOf("in ") === 0 ? text : "at " + text;
}
