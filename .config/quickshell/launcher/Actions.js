function webTarget(value) {
    var text = String(value || "").trim();
    if (!text) return "";
    if (/^https?:\/\//i.test(text)) return text;
    if (/^(localhost|(?:[a-z0-9-]+\.)+[a-z]{2,}|(?:\d{1,3}\.){3}\d{1,3})(?::\d+)?(?:[/?#].*)?$/i.test(text)) return "https://" + text;
    return "https://www.google.com/search?q=" + encodeURIComponent(text);
}

function runCommand(command, terminal) {
    return (terminal ? ["kitty", "--"] : []).concat(["bash", "-c", command]);
}

function runResults(executables, history, query, search) {
    var seen = Object.create(null);
    var entries = history.concat(executables).filter(function(command) {
        if (!command || Object.prototype.hasOwnProperty.call(seen, command)) return false;
        seen[command] = true;
        return true;
    }).map(function(command, index) {
        return {id:"command:" + command, name:command, command:command, kind:"command", icon:"utilities-terminal", order:index};
    });
    var found = search(entries, query);
    var typed = String(query || "").trim();
    var exact = found.filter(function(entry) { return entry.command === typed; });
    if (typed && exact.length) found = exact.concat(found.filter(function(entry) { return entry.command !== typed; }));
    else if (typed && !Object.prototype.hasOwnProperty.call(seen, typed)) {
        var direct = {id:"command:" + typed, name:"Run “" + typed + "”", command:typed, kind:"command", icon:"utilities-terminal"};
        if (/\s|[|&;<>()$`]/.test(typed) || !found.length) found.unshift(direct);
        else found.push(direct);
    }
    return found.slice(0, 100);
}

function webResults(history, query, search) {
    var entries = history.map(function(url,index) { return {id:"url:" + url, name:url, url:url, kind:"url", icon:"web-browser", order:index}; });
    var found = search(entries, query);
    var typed = String(query || "").trim();
    if (typed) {
        var url = webTarget(typed);
        found = found.filter(function(entry) { return entry.url !== url; });
        found.unshift({id:"url:" + url, name:url.indexOf("https://www.google.com/search?") === 0 ? "Search “" + typed + "”" : url, url:url, kind:"url", icon:"web-browser"});
    }
    return found.slice(0, 100);
}

function routineEntries(text) {
    return String(text || "").split(/\r?\n/).map(function(line) { return line.trim(); }).filter(Boolean).map(function(name,index) {
        return {id:"routine:" + name, name:name, routine:name, kind:"routine", icon:"appointment-soon", order:index};
    });
}
