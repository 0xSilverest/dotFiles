var CHARGING = 1;
var DISCHARGING = 2;
var EMPTY = 3;
var FULL = 4;
var PENDING_CHARGE = 5;
var WARN_AT = 20;
var CRITICAL_AT = 10;
var REARM_AT = 25;

function plugged(state) {
    return state === CHARGING || state === FULL || state === PENDING_CHARGE;
}

function glyph(percent) {
    return ["\uf244", "\uf243", "\uf242", "\uf241", "\uf240"][Math.max(0, Math.min(4, Math.round(percent / 25)))];
}

function level(percent, state) {
    if (plugged(state)) return "plugged";
    if (percent <= CRITICAL_AT) return "critical";
    if (percent <= WARN_AT) return "low";
    return "normal";
}

function duration(seconds) {
    var minutes = Math.round(seconds / 60);
    if (!(minutes > 0)) return "";
    var hours = Math.floor(minutes / 60);
    return hours ? hours + "h " + minutes % 60 + "m" : minutes + "m";
}

function describe(percent, state, toEmpty, toFull) {
    var left;
    if (state === FULL) return "Battery · Full";
    if (state === PENDING_CHARGE) return "Plugged in · Holding at " + percent + "%";
    if (state === CHARGING) {
        left = duration(toFull);
        return left ? "Charging · " + left + " to full" : "Charging";
    }
    if (state === EMPTY) return "Battery · Empty";
    if (state === DISCHARGING) {
        left = duration(toEmpty);
        return left ? "Discharging · " + left + " left" : "Discharging";
    }
    return "Battery · " + percent + "%";
}

function warning(percent, state, warned) {
    if (plugged(state) || percent >= REARM_AT) return { warned: false, notify: false };
    if (state !== DISCHARGING || percent > WARN_AT || warned) return { warned: warned, notify: false };
    return { warned: true, notify: true };
}
