using Toybox.Graphics as Gfx;
using Toybox.Math;

module VectorIcons {

    function drawBattery(dc, cx, cy, s, level, isCharging, color, dangerColor, bgColor) {
        var w = Math.round(22 * s).toNumber();
        var h = Math.round(11 * s).toNumber();
        var x = cx - w / 2;
        var y = cy - h / 2;
        var stroke = (s >= 1.4) ? 2 : 1;

        var activeColor = (level <= 20 && !isCharging) ? dangerColor : color;

        dc.setColor(activeColor, Gfx.COLOR_TRANSPARENT);
        dc.setPenWidth(stroke);
        dc.drawRoundedRectangle(x, y, w, h, Math.round(2 * s).toNumber());

        var capW = Math.round(2 * s).toNumber();
        if (capW < 2) { capW = 2; }
        var capH = Math.round(5 * s).toNumber();
        dc.fillRectangle(x + w, cy - capH / 2, capW, capH);

        var pad = stroke + 1;
        var innerW = w - pad * 2;
        var innerH = h - pad * 2;
        var fillW = Math.round((innerW * level) / 100.0).toNumber();
        if (fillW < 1 && level > 0) { fillW = 1; }
        if (fillW > innerW) { fillW = innerW; }
        if (innerH > 0 && fillW > 0) {
            dc.fillRectangle(x + pad, y + pad, fillW, innerH);
        }

        if (isCharging) {
            dc.setColor(bgColor, Gfx.COLOR_TRANSPARENT);
            dc.fillPolygon([
                [cx + Math.round(1 * s), cy - Math.round(4 * s)],
                [cx - Math.round(3 * s), cy + Math.round(0.5 * s)],
                [cx, cy + Math.round(0.5 * s)],
                [cx - Math.round(1 * s), cy + Math.round(4 * s)],
                [cx + Math.round(3 * s), cy - Math.round(0.5 * s)],
                [cx, cy - Math.round(0.5 * s)]
            ]);
        }
    }

    function drawSun(dc, cx, cy, s, isSunrise, color) {
        var r = Math.round(4.5 * s).toNumber();
        var w = Math.round(8 * s).toNumber();
        var stroke = (s >= 1.4) ? 2 : 1;

        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        dc.setPenWidth(stroke);

        var hy = cy + Math.round(3 * s).toNumber();
        dc.drawLine(cx - w, hy, cx + w, hy);
        dc.drawArc(cx, hy, r, Gfx.ARC_COUNTER_CLOCKWISE, 0, 180);

        var ay = cy - Math.round(4 * s).toNumber();
        var ah = Math.round(3 * s).toNumber();
        if (isSunrise) {
            dc.drawLine(cx, ay - ah, cx - ah, ay);
            dc.drawLine(cx, ay - ah, cx + ah, ay);
        } else {
            dc.drawLine(cx, ay + ah, cx - ah, ay);
            dc.drawLine(cx, ay + ah, cx + ah, ay);
        }
    }

    // Weather glyph: 0=clear, 1=partly, 2=cloudy, 3=rain, 4=storm, 5=snow
    function drawWeather(dc, cx, cy, s, category, accent, accent2, muted) {
        var stroke = (s >= 1.4) ? 2 : 1;
        dc.setPenWidth(stroke);

        if (category == 0) {
            // Sun
            dc.setColor(accent, Gfx.COLOR_TRANSPARENT);
            dc.fillCircle(cx, cy, Math.round(3.5 * s).toNumber());
            var r1 = Math.round(5 * s).toNumber();
            var r2 = Math.round(6.8 * s).toNumber();
            dc.drawLine(cx, cy - r1, cx, cy - r2);
            dc.drawLine(cx, cy + r1, cx, cy + r2);
            dc.drawLine(cx - r1, cy, cx - r2, cy);
            dc.drawLine(cx + r1, cy, cx + r2, cy);
        } else if (category == 1) {
            // Sun behind cloud
            dc.setColor(accent, Gfx.COLOR_TRANSPARENT);
            dc.fillCircle(cx + Math.round(2.5 * s).toNumber(), cy - Math.round(2 * s).toNumber(), Math.round(3 * s).toNumber());
            drawCloudShape(dc, cx - Math.round(1 * s).toNumber(), cy + Math.round(1 * s).toNumber(), s * 0.9, muted);
        } else if (category == 2) {
            // Cloud
            drawCloudShape(dc, cx, cy, s, muted);
        } else if (category == 3) {
            // Rain
            drawCloudShape(dc, cx, cy - Math.round(1.5 * s).toNumber(), s * 0.9, muted);
            dc.setColor(accent2, Gfx.COLOR_TRANSPARENT);
            dc.drawLine(cx - Math.round(2.5 * s).toNumber(), cy + Math.round(2.5 * s).toNumber(), cx - Math.round(3.5 * s).toNumber(), cy + Math.round(5.5 * s).toNumber());
            dc.drawLine(cx + Math.round(1.5 * s).toNumber(), cy + Math.round(2.5 * s).toNumber(), cx + Math.round(0.5 * s).toNumber(), cy + Math.round(5.5 * s).toNumber());
        } else if (category == 4) {
            // Storm
            drawCloudShape(dc, cx, cy - Math.round(1.5 * s).toNumber(), s * 0.9, muted);
            dc.setColor(accent, Gfx.COLOR_TRANSPARENT);
            dc.drawLine(cx + Math.round(1 * s).toNumber(), cy + Math.round(1.5 * s).toNumber(), cx - Math.round(1.5 * s).toNumber(), cy + Math.round(4 * s).toNumber());
            dc.drawLine(cx - Math.round(1.5 * s).toNumber(), cy + Math.round(4 * s).toNumber(), cx + Math.round(1 * s).toNumber(), cy + Math.round(6 * s).toNumber());
        } else if (category == 5) {
            // Snow
            drawCloudShape(dc, cx, cy - Math.round(1.5 * s).toNumber(), s * 0.9, muted);
            dc.setColor(accent2, Gfx.COLOR_TRANSPARENT);
            dc.fillCircle(cx - Math.round(2.5 * s).toNumber(), cy + Math.round(4 * s).toNumber(), Math.round(1.3 * s).toNumber());
            dc.fillCircle(cx + Math.round(2.5 * s).toNumber(), cy + Math.round(4 * s).toNumber(), Math.round(1.3 * s).toNumber());
        }
    }

    function drawCloudShape(dc, cx, cy, s, color) {
        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        dc.fillCircle(cx - Math.round(3 * s).toNumber(), cy + Math.round(0.5 * s).toNumber(), Math.round(2.6 * s).toNumber());
        dc.fillCircle(cx, cy - Math.round(1 * s).toNumber(), Math.round(3.3 * s).toNumber());
        dc.fillCircle(cx + Math.round(3.2 * s).toNumber(), cy + Math.round(0.5 * s).toNumber(), Math.round(2.4 * s).toNumber());
        dc.fillRectangle(cx - Math.round(3 * s).toNumber(), cy + Math.round(0.5 * s).toNumber(), Math.round(6.2 * s).toNumber(), Math.round(2.6 * s).toNumber());
    }

    function drawHeart(dc, cx, cy, s, color) {
        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        var r = Math.round(2.8 * s).toNumber();
        if (r < 2) { r = 2; }
        dc.fillCircle(cx - r + 1, cy - Math.round(1.5 * s).toNumber(), r);
        dc.fillCircle(cx + r - 1, cy - Math.round(1.5 * s).toNumber(), r);
        dc.fillPolygon([
            [cx - Math.round(5.2 * s), cy - Math.round(0.4 * s)],
            [cx + Math.round(5.2 * s), cy - Math.round(0.4 * s)],
            [cx, cy + Math.round(5.2 * s)]
        ]);
    }

    function drawSteps(dc, cx, cy, s, color) {
        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        var r1 = Math.round(2.1 * s).toNumber();
        if (r1 < 2) { r1 = 2; }
        dc.fillCircle(cx - Math.round(2.2 * s).toNumber(), cy - Math.round(2.8 * s).toNumber(), r1);
        dc.fillCircle(cx - Math.round(2.2 * s).toNumber(), cy + Math.round(0.6 * s).toNumber(), Math.round(1.4 * s).toNumber());
        dc.fillCircle(cx + Math.round(2.2 * s).toNumber(), cy - Math.round(0.5 * s).toNumber(), r1);
        dc.fillCircle(cx + Math.round(2.2 * s).toNumber(), cy + Math.round(2.8 * s).toNumber(), Math.round(1.4 * s).toNumber());
    }

    // Trend: +1 rising, 0 stable, -1 falling, -2 storm alert (double down arrow)
    function drawPressureTrend(dc, cx, cy, s, trend, upColor, downColor, stableColor) {
        var stroke = (s >= 1.3) ? 2 : 1;
        dc.setPenWidth(stroke);
        var d = Math.round(3.8 * s).toNumber();

        if (trend > 0) {
            dc.setColor(upColor, Gfx.COLOR_TRANSPARENT);
            dc.drawLine(cx - d, cy + d, cx + d, cy - d);
            dc.drawLine(cx + d, cy - d, cx, cy - d);
            dc.drawLine(cx + d, cy - d, cx + d, cy);
        } else if (trend <= -2) {
            // Storm alert: bold double downward chevron
            dc.setColor(downColor, Gfx.COLOR_TRANSPARENT);
            dc.setPenWidth(stroke + 1);
            dc.drawLine(cx - d, cy - d, cx, cy - Math.round(0.5 * s).toNumber());
            dc.drawLine(cx + d, cy - d, cx, cy - Math.round(0.5 * s).toNumber());
            dc.drawLine(cx - d, cy + Math.round(0.5 * s).toNumber(), cx, cy + d);
            dc.drawLine(cx + d, cy + Math.round(0.5 * s).toNumber(), cx, cy + d);
        } else if (trend < 0) {
            dc.setColor(downColor, Gfx.COLOR_TRANSPARENT);
            dc.drawLine(cx - d, cy - d, cx + d, cy + d);
            dc.drawLine(cx + d, cy + d, cx, cy + d);
            dc.drawLine(cx + d, cy + d, cx + d, cy);
        } else {
            dc.setColor(stableColor, Gfx.COLOR_TRANSPARENT);
            dc.drawLine(cx - d, cy, cx + d, cy);
            dc.drawLine(cx + d, cy, cx + Math.round(1 * s).toNumber(), cy - Math.round(2.3 * s).toNumber());
            dc.drawLine(cx + d, cy, cx + Math.round(1 * s).toNumber(), cy + Math.round(2.3 * s).toNumber());
        }
    }

    function drawBluetooth(dc, cx, cy, s, color) {
        var stroke = (s >= 1.4) ? 2 : 1;
        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        dc.setPenWidth(stroke);
        var h = Math.round(5.5 * s).toNumber();
        var w = Math.round(3.5 * s).toNumber();
        dc.drawLine(cx, cy - h, cx, cy + h);
        dc.drawLine(cx, cy - h, cx + w, cy - h / 2);
        dc.drawLine(cx + w, cy - h / 2, cx - w, cy + h / 2);
        dc.drawLine(cx, cy + h, cx + w, cy + h / 2);
        dc.drawLine(cx + w, cy + h / 2, cx - w, cy - h / 2);
    }

    function drawFlame(dc, cx, cy, s, color) {
        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        dc.fillPolygon([
            [cx, cy - Math.round(5 * s)],
            [cx + Math.round(3.8 * s), cy + Math.round(1 * s)],
            [cx + Math.round(2 * s), cy + Math.round(4.8 * s)],
            [cx - Math.round(2 * s), cy + Math.round(4.8 * s)],
            [cx - Math.round(3.8 * s), cy + Math.round(1 * s)]
        ]);
    }

    function drawBolt(dc, cx, cy, s, color) {
        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        dc.fillPolygon([
            [cx + Math.round(1 * s), cy - Math.round(5 * s)],
            [cx - Math.round(3.2 * s), cy + Math.round(0.5 * s)],
            [cx, cy + Math.round(0.5 * s)],
            [cx - Math.round(1 * s), cy + Math.round(5 * s)],
            [cx + Math.round(3.2 * s), cy - Math.round(0.5 * s)],
            [cx, cy - Math.round(0.5 * s)]
        ]);
    }

    function drawDistance(dc, cx, cy, s, color) {
        var stroke = (s >= 1.4) ? 2 : 1;
        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        dc.setPenWidth(stroke);
        var r = Math.round(3.2 * s).toNumber();
        dc.drawCircle(cx, cy - Math.round(1.5 * s).toNumber(), r);
        dc.drawLine(cx - Math.round(2.3 * s).toNumber(), cy + Math.round(1 * s).toNumber(), cx, cy + Math.round(4.8 * s).toNumber());
        dc.drawLine(cx + Math.round(2.3 * s).toNumber(), cy + Math.round(1 * s).toNumber(), cx, cy + Math.round(4.8 * s).toNumber());
    }

    function drawMountain(dc, cx, cy, s, color) {
        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        dc.fillPolygon([
            [cx - Math.round(5.5 * s), cy + Math.round(4 * s)],
            [cx - Math.round(1 * s), cy - Math.round(4.5 * s)],
            [cx + Math.round(1.5 * s), cy + Math.round(0.5 * s)],
            [cx + Math.round(3 * s), cy - Math.round(2 * s)],
            [cx + Math.round(5.5 * s), cy + Math.round(4 * s)]
        ]);
    }

    function drawStress(dc, cx, cy, s, color) {
        var stroke = (s >= 1.4) ? 2 : 1;
        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        dc.setPenWidth(stroke);
        dc.drawLine(cx - Math.round(5 * s).toNumber(), cy, cx - Math.round(2.5 * s).toNumber(), cy);
        dc.drawLine(cx - Math.round(2.5 * s).toNumber(), cy, cx - Math.round(1 * s).toNumber(), cy - Math.round(4 * s).toNumber());
        dc.drawLine(cx - Math.round(1 * s).toNumber(), cy - Math.round(4 * s).toNumber(), cx + Math.round(1 * s).toNumber(), cy + Math.round(4 * s).toNumber());
        dc.drawLine(cx + Math.round(1 * s).toNumber(), cy + Math.round(4 * s).toNumber(), cx + Math.round(2.5 * s).toNumber(), cy);
        dc.drawLine(cx + Math.round(2.5 * s).toNumber(), cy, cx + Math.round(5 * s).toNumber(), cy);
    }

    function drawStairs(dc, cx, cy, s, color) {
        var stroke = (s >= 1.4) ? 2 : 1;
        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        dc.setPenWidth(stroke);
        var u = Math.round(2.5 * s).toNumber();
        dc.drawLine(cx - 2 * u, cy + 2 * u, cx - u, cy + 2 * u);
        dc.drawLine(cx - u, cy + 2 * u, cx - u, cy + u);
        dc.drawLine(cx - u, cy + u, cx, cy + u);
        dc.drawLine(cx, cy + u, cx, cy);
        dc.drawLine(cx, cy, cx + u, cy);
        dc.drawLine(cx + u, cy, cx + u, cy - u);
        dc.drawLine(cx + u, cy - u, cx + 2 * u, cy - u);
    }

    function drawGlobe(dc, cx, cy, s, color) {
        var stroke = (s >= 1.4) ? 2 : 1;
        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        dc.setPenWidth(stroke);
        var r = Math.round(4.5 * s).toNumber();
        dc.drawCircle(cx, cy, r);
        dc.drawLine(cx - r, cy, cx + r, cy);
        dc.drawLine(cx, cy - r, cx, cy + r);
    }

    function drawWind(dc, cx, cy, s, color) {
        var stroke = (s >= 1.4) ? 2 : 1;
        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        dc.setPenWidth(stroke);
        dc.drawLine(cx - Math.round(5 * s).toNumber(), cy - Math.round(2.5 * s).toNumber(), cx + Math.round(3 * s).toNumber(), cy - Math.round(2.5 * s).toNumber());
        dc.drawLine(cx - Math.round(5 * s).toNumber(), cy, cx + Math.round(5 * s).toNumber(), cy);
        dc.drawLine(cx - Math.round(3 * s).toNumber(), cy + Math.round(2.5 * s).toNumber(), cx + Math.round(2 * s).toNumber(), cy + Math.round(2.5 * s).toNumber());
    }

    function drawDrop(dc, cx, cy, s, color) {
        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy + Math.round(1.5 * s).toNumber(), Math.round(3.2 * s).toNumber());
        dc.fillPolygon([
            [cx, cy - Math.round(4.8 * s)],
            [cx - Math.round(3 * s), cy + Math.round(1 * s)],
            [cx + Math.round(3 * s), cy + Math.round(1 * s)]
        ]);
    }
}
