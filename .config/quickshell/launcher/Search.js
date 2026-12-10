function matchScore(value, token) {
    var text = String(value || "").toLocaleLowerCase();
    if (text === token)
        return 0;
    if (text.indexOf(token) === 0)
        return 10 + text.length / 100;
    var contiguous = text.indexOf(token);
    if (contiguous >= 0)
        return 30 + contiguous;
    var position = -1;
    var first = -1;
    for (var i = 0; i < token.length; ++i) {
        position = text.indexOf(token[i], position + 1);
        if (position < 0)
            return Infinity;
        if (first < 0)
            first = position;
    }
    return 80 + first + position - first - token.length;
}

function search(entries, query, history) {
    history = history || {};
    var tokens = String(query || "").trim().toLocaleLowerCase().split(/\s+/).filter(Boolean);
    return entries.filter(function(entry) {
        return entry && entry.name && !entry.noDisplay;
    }).map(function(entry) {
        var fields = [entry.genericName, entry.comment, entry.id].concat(Array.from(entry.keywords || []));
        var score = 0;
        for (var i = 0; i < tokens.length; ++i) {
            var best = matchScore(entry.name, tokens[i]);
            for (var j = 0; j < fields.length; ++j)
                best = Math.min(best, 120 + matchScore(fields[j], tokens[i]));
            score += best;
        }
        var usage = Object.prototype.hasOwnProperty.call(history, entry.id) ? history[entry.id] : null;
        return { entry: entry, score: score, count: usage ? usage.count : 0,
            lastUsed: usage ? usage.lastUsed : 0,
            order: typeof entry.order === "number" ? entry.order : 1000000 };
    }).filter(function(result) {
        return isFinite(result.score);
    }).sort(function(a, b) {
        return a.score - b.score || b.count - a.count || b.lastUsed - a.lastUsed
            || a.order - b.order || a.entry.name.localeCompare(b.entry.name)
            || String(a.entry.id || "").localeCompare(String(b.entry.id || ""));
    }).map(function(result) {
        return result.entry;
    });
}
