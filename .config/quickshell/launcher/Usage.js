function decode(text) {
    var clean = Object.create(null);
    try {
        var data = JSON.parse(text);
        if (!data || data.version !== 1 || !data.apps || typeof data.apps !== "object" || Array.isArray(data.apps))
            return clean;
        Object.keys(data.apps).forEach(function(id) {
            var value = data.apps[id];
            if (value && typeof value.count === "number" && isFinite(value.count)
                    && value.count > 0 && Math.floor(value.count) === value.count
                    && typeof value.lastUsed === "number" && isFinite(value.lastUsed) && value.lastUsed >= 0)
                clean[id] = { count: value.count, lastUsed: value.lastUsed };
        });
    } catch (error) {
        return clean;
    }
    return clean;
}

function encode(history) {
    return JSON.stringify({ version: 1, apps: history });
}

function record(history, id, now) {
    var next = decode(encode(history));
    if (!id)
        return next;
    var old = next[id] || { count: 0 };
    next[id] = { count: old.count + 1, lastUsed: now };
    return next;
}
