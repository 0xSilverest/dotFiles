import QtQuick
import "palette"

Canvas {
    id: band
    property int seed: 1
    property color fill: "transparent"
    property real tear: 5.5
    antialiasing: true
    opacity: 0
    onSeedChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onFillChanged: requestPaint()

    function noise(a, b) {
        var value = Math.sin(seed * 12.9898 + a * 78.233 + b * 37.719) * 43758.5453;
        return value - Math.floor(value);
    }
    onPaint: {
        var ctx = getContext("2d");
        ctx.reset();
        var w = width;
        var h = height;
        if (w < 10 || h < 10) return;
        var step = 8;
        var inset = 1;
        var right = [];
        var left = [];
        for (var y = 0; y <= h; y += step) {
            var deepR = noise(y, 7) > 0.62 ? 2.2 : 1;
            var deepL = noise(y, 9) > 0.62 ? 2.2 : 1;
            right.push([w - inset - noise(y, 1) * tear * deepR, Math.min(h, y)]);
            left.push([inset + noise(y, 2) * tear * deepL, Math.min(h, y)]);
        }
        ctx.beginPath();
        ctx.moveTo(0, 0);
        ctx.lineTo(w, 0);
        for (var i = 0; i < right.length; i++) ctx.lineTo(right[i][0], right[i][1]);
        ctx.lineTo(w, h);
        ctx.lineTo(0, h);
        for (var j = left.length - 1; j >= 0; j--) ctx.lineTo(left[j][0], left[j][1]);
        ctx.closePath();
        if (fill.a > 0) {
            var base = "rgba(" + Math.round(fill.r * 255) + "," + Math.round(fill.g * 255) + "," + Math.round(fill.b * 255) + ",";
            var paint = ctx.createLinearGradient(0, 0, w, 0);
            paint.addColorStop(0, base + "0)");
            paint.addColorStop(0.05, base + (fill.a * 0.9) + ")");
            paint.addColorStop(0.5, base + fill.a + ")");
            paint.addColorStop(0.95, base + (fill.a * 0.9) + ")");
            paint.addColorStop(1, base + "0)");
            ctx.shadowColor = base + (fill.a * 0.55) + ")";
            ctx.shadowBlur = 5;
            ctx.fillStyle = paint;
            ctx.fill();
        }
    }
}
