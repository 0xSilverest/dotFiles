function duration(notification) {
    if (notification.urgency === 2 || notification.expireTimeout === 0) return 0;
    return notification.expireTimeout > 0 ? notification.expireTimeout : 6500;
}
function shouldToast(notification, quiet, historyOpen) {
    return !historyOpen && (!quiet || notification.urgency === 2) && !notification.lastGeneration;
}
function upsert(entries, entry, limit) {
    return [entry].concat(entries.filter(function(previous) { return previous.id !== entry.id; })).slice(0, limit);
}
function plainBody(body) {
    return String(body || '').replace(/<br\s*\/?\s*>/gi, '\n').replace(/<\/?[a-z][^>]*>/gi, '').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&apos;/g, "'").replace(/&amp;/g, '&');
}
function decrypt(text, step, noise) {
    var source = String(text === null || text === undefined ? '' : text);
    var glyphs = String(noise || '');
    if (!glyphs.length) return source;
    var out = '';
    for (var i = 0; i < source.length; i++) {
        out += i < step * 2 || source[i] === ' ' ? source[i] : glyphs.charAt(Math.floor(Math.random() * glyphs.length));
    }
    return out;
}
function decryptSteps(text) {
    return Math.ceil(String(text === null || text === undefined ? '' : text).length / 2);
}
function initials(name) {
    var words = String(name || '').trim().split(/\s+/).filter(function(word) { return word.length > 0; });
    if (!words.length) return '';
    var first = words[0].charAt(0);
    var second = words.length > 1 ? words[1].charAt(0) : words[0].charAt(1);
    return (first + second).toUpperCase();
}
function chatLike(app) {
    var name = String(app || '').toLowerCase();
    var kinds = ['teams', 'discord', 'slack', 'signal', 'telegram', 'element', 'whatsapp', 'messenger', 'matrix', 'zulip', 'mattermost'];
    for (var i = 0; i < kinds.length; i++) if (name.indexOf(kinds[i]) >= 0) return true;
    return false;
}
function discKind(entry) {
    if (!entry) return 'serpent';
    if (entry.image) return 'image';
    if (entry.art) return 'art';
    if (chatLike(entry.app) && entry.summary) return 'initials';
    if (entry.icon) return 'app';
    if (initials(entry.app)) return 'initials';
    return 'serpent';
}
function discText(entry) {
    if (!entry) return '';
    return initials(chatLike(entry.app) ? entry.summary : entry.app);
}
