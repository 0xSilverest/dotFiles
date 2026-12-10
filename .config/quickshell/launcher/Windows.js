function entries(toplevels, resolveApp) {
    return toplevels.filter(function(window) {
        return window && window.address && ((window.lastIpcObject || window).mapped !== false);
    }).map(function(window) {
        var ipc = window.lastIpcObject || window;
        var appClass = ipc.class || (window.wayland ? window.wayland.appId : "") || "";
        var app = appClass ? resolveApp(appClass) : null;
        var workspace = window.workspace || ipc.workspace;
        return {
            id: window.address,
            name: window.title || ipc.title || appClass || "Untitled window",
            genericName: appClass,
            keywords: app ? [app.name] : [],
            icon: app ? app.icon : appClass,
            kind: "window",
            order: typeof ipc.focusHistoryID === "number" && ipc.focusHistoryID >= 0 ? ipc.focusHistoryID : 1000000,
            workspace: workspace ? String(workspace.name || workspace.id || "") : ""
        };
    });
}

function focusCommand(address, usingLua) {
    if (!/^(0x)?[0-9a-f]+$/i.test(address))
        return [];
    address = "0x" + address.replace(/^0x/i, "");
    return ["hyprctl", "dispatch", usingLua
        ? 'hl.dsp.focus({window = "address:' + address + '"})'
        : "focuswindow address:" + address];
}
