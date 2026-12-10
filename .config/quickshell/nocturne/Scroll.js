var line = 80;

function maxY(view) {
    return Math.max(0, Number(view.contentHeight || 0) - Number(view.height || 0));
}

function clamp(view, y) {
    return Math.max(0, Math.min(maxY(view), Number(y) || 0));
}

function to(view, y) {
    var next = clamp(view, y);
    if (view.contentY !== next)
        view.contentY = next;
    return next;
}

function by(view, pixels) {
    return to(view, Number(view.contentY || 0) + (Number(pixels) || 0));
}

function down(view) {
    return by(view, line);
}

function up(view) {
    return by(view, -line);
}

function pageSize(view) {
    return Math.max(line, Number(view.height || 0) * 0.85);
}

function pageDown(view) {
    return by(view, pageSize(view));
}

function pageUp(view) {
    return by(view, -pageSize(view));
}

function top(view) {
    return to(view, 0);
}

function bottom(view) {
    return to(view, maxY(view));
}

