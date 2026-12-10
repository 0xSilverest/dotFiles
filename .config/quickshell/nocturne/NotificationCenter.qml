import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications
import QtQuick
import "Notifications.js" as Policy

Item {
    id: center
    property var entries: []
    property var toasts: []
    property bool quiet: false
    property bool opened: false
    property int hoveredId: -1
    readonly property int unread: entries.filter(function(e) { return !e.read; }).length
    function receive(n) {
        n.tracked = true;
        var alive = true;
        var scheduled = false;
        n.closed.connect(function() { alive = false; center.closed(n.id); });
        function changed() {
            if (scheduled) return;
            scheduled = true;
            Qt.callLater(function() {
                scheduled = false;
                if (alive) center.refresh(n);
            });
        }
        n.summaryChanged.connect(changed);
        n.bodyChanged.connect(changed);
        n.imageChanged.connect(changed);
        n.appIconChanged.connect(changed);
        n.appNameChanged.connect(changed);
        n.urgencyChanged.connect(changed);
        n.expireTimeoutChanged.connect(changed);
        center.refresh(n);
    }
    function refresh(n) {
        var entry = {id:n.id, app:n.appName || "Desktop", summary:n.summary, body:Policy.plainBody(n.body), icon:n.appIcon, image:n.image, art:center.artFor(n.appName), urgency:n.urgency, time:Qt.formatDateTime(new Date(), "hh:mm"), live:n, read:opened, remaining:Policy.duration(n), transient:n.transient};
        if (!n.transient) {
            var evicted = entries.filter(function(e) { return e.id !== n.id; }).slice(79);
            entries = Policy.upsert(entries, entry, 80);
            evicted.forEach(function(e) { if (e.live) e.live.expire(); });
        }
        toasts = toasts.filter(function(e) { return e.id !== n.id; });
        if (Policy.shouldToast(n, quiet, opened)) {
            var overflow = toasts.slice(3);
            toasts = Policy.upsert(toasts, entry, 4);
            overflow.forEach(function(e) { if (e.live) e.live.expire(); });
        } else if (n.transient) n.expire();
    }
    function closed(id) {
        toasts = toasts.filter(function(e) { return e.id !== id; });
        entries = entries.map(function(e) {
            if (e.id === id) return Object.assign({}, e, {live:null});
            return e;
        });
    }
    function finishToast(id) {
        var e = toasts.find(function(item) { return item.id === id; });
        toasts = toasts.filter(function(item) { return item.id !== id; });
        if (e && e.live) e.live.expire();
    }
    function dismiss(id) {
        var e = entries.concat(toasts).find(function(item) { return item.id === id; });
        entries = entries.filter(function(item) { return item.id !== id; });
        toasts = toasts.filter(function(item) { return item.id !== id; });
        if (e && e.live) e.live.dismiss();
    }
    function clear() {
        var previous = entries.slice();
        entries = [];
        previous.forEach(function(e) { center.dismissLive(e); });
    }
    function dismissLive(e) {
        toasts = toasts.filter(function(item) { return item.id !== e.id; });
        if (e.live) e.live.dismiss();
    }
    function artFor(app) {
        var name = String(app || "").toLowerCase();
        if (!name) return "";
        var players = Mpris.players.values;
        for (var i = 0; i < players.length; i++) {
            var player = players[i];
            if (!player.trackArtUrl) continue;
            var identity = String(player.identity || "").toLowerCase();
            if (identity && (identity.indexOf(name) >= 0 || name.indexOf(identity) >= 0)) return player.trackArtUrl;
        }
        return "";
    }
    function toggle() { opened = !opened; }
    onOpenedChanged: {
        if (opened) {
            entries = entries.map(function(e) { return Object.assign({}, e, {read:true}); });
            var previous = toasts.slice();
            previous.forEach(function(e) { if (e.transient) center.finishToast(e.id); });
            toasts = [];
        }
    }
    onQuietChanged: {
        if (quiet) {
            var previous = toasts.slice();
            previous.forEach(function(e) { if (e.urgency !== 2) center.finishToast(e.id); });
        }
    }
    NotificationServer {
        id: server
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        bodyMarkupSupported: false
        keepOnReload: true
        onNotification: function(notification) { center.receive(notification); }
    }
    Timer {
        interval: 250
        repeat: true
        running: center.toasts.length > 0
        onTriggered: {
            var expired = [];
            center.toasts.forEach(function(e) {
                if (e.remaining <= 0 || e.id === center.hoveredId) return e;
                var remaining = e.remaining - 250;
                if (remaining <= 0) expired.push(e.id);
                e.remaining = Math.max(0, remaining);
            });
            expired.forEach(function(id) { center.finishToast(id); });
        }
    }
}
