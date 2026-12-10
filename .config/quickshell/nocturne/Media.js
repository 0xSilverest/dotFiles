function isAction(action) {
    return ["play-pause", "play", "pause", "next", "previous", "stop"].indexOf(action) !== -1;
}

function choose(players, preferred) {
    if (preferred && players.indexOf(preferred) !== -1) return preferred;
    for (var i = 0; i < players.length; ++i)
        if (players[i].isPlaying) return players[i];
    return players.length ? players[0] : null;
}

function cycleIndex(players, preferred, step) {
    var count = players.length + 1;
    var current = players.indexOf(preferred) + 1;
    return ((current + step) % count + count) % count - 1;
}

function act(player, action) {
    if (!player) return false;
    var actions = {
        "play-pause": ["canTogglePlaying", "togglePlaying"],
        play: ["canPlay", "play"],
        pause: ["canPause", "pause"],
        next: ["canGoNext", "next"],
        previous: ["canGoPrevious", "previous"],
        stop: ["canControl", "stop"]
    };
    var selected = actions[action];
    if (!selected || !player[selected[0]]) return false;
    player[selected[1]]();
    return true;
}
