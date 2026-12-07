using Toybox.Graphics as Gfx;
using Toybox.Math;

// Resolution-independent tactical 7-segment vector digit renderer (Casio style)
module TacticalDigits {
    // Segment bitmask per digit 0-9:
    // bit 0=A(top), 1=B(tr), 2=C(br), 3=D(bot), 4=E(bl), 5=F(tl), 6=G(mid)
    const DIGIT_MASKS = [
        0x3F, // 0
        0x06, // 1
        0x5B, // 2
        0x4F, // 3
        0x66, // 4
        0x6D, // 5
        0x7D, // 6
        0x07, // 7
        0x7F, // 8
        0x6F  // 9
    ];

    function calcMetrics(digitW) {
        var thick = Math.round(digitW * 0.18).toNumber();
        if (thick < 3) { thick = 3; }
        var gap = Math.round(digitW * 0.20).toNumber();
        if (gap < 2) { gap = 2; }
        var colonW = Math.round(digitW * 0.32).toNumber();
        if (colonW < 4) { colonW = 4; }
        return [thick, gap, colonW];
    }

    function measureTimeWidth(timeStr, digitW) {
        var m = calcMetrics(digitW);
        var gap = m[1];
        var colonW = m[2];
        var total = 0;
        var len = timeStr.length();
        for (var i = 0; i < len; i++) {
            var ch = timeStr.substring(i, i + 1);
            total += ch.equals(":") ? colonW : digitW;
            if (i < len - 1) {
                total += gap;
            }
        }
        return total;
    }

    // Draws "HH:MM" left-aligned at (startX, cy) vertically centered (8 args <= 9 limit)
    function drawTime(dc, startX, cy, digitW, digitH, timeStr, fgColor, ghostColor) {
        var m = calcMetrics(digitW);
        var thick = m[0];
        var gap = m[1];
        var colonW = m[2];

        var x = startX;
        var topY = cy - (digitH / 2);
        var len = timeStr.length();

        for (var i = 0; i < len; i++) {
            var ch = timeStr.substring(i, i + 1);
            if (ch.equals(":")) {
                drawColon(dc, x + colonW / 2, cy, digitH, thick, fgColor);
                x += colonW + gap;
            } else {
                var num = ch.toNumber();
                if (num != null && num >= 0 && num <= 9) {
                    drawDigit(dc, x, topY, digitW, digitH, DIGIT_MASKS[num], fgColor, ghostColor);
                }
                x += digitW + gap;
            }
        }
    }

    function drawColon(dc, cx, cy, h, thick, color) {
        dc.setColor(color, Gfx.COLOR_TRANSPARENT);
        var r = thick / 2;
        if (r < 2) { r = 2; }
        var dy = Math.round(h * 0.22).toNumber();
        dc.fillRoundedRectangle(cx - r, cy - dy - r, r * 2, r * 2, 1);
        dc.fillRoundedRectangle(cx - r, cy + dy - r, r * 2, r * 2, 1);
    }

    function drawDigit(dc, x, y, w, h, mask, fgColor, ghostColor) {
        var t = Math.round(w * 0.18).toNumber();
        if (t < 3) { t = 3; }
        var halfH = h / 2;
        var pad = 1;
        var segH = halfH - t - pad;
        var segW = w - (t * 2) - pad;
        if (segH < 2) { segH = 2; }
        if (segW < 2) { segW = 2; }

        // A: top
        drawSeg(dc, (mask & 0x01) != 0, x + t + pad, y, segW, t, fgColor, ghostColor);
        // B: top-right
        drawSeg(dc, (mask & 0x02) != 0, x + w - t, y + t + pad, t, segH, fgColor, ghostColor);
        // C: bottom-right
        drawSeg(dc, (mask & 0x04) != 0, x + w - t, y + halfH + pad, t, segH, fgColor, ghostColor);
        // D: bottom
        drawSeg(dc, (mask & 0x08) != 0, x + t + pad, y + h - t, segW, t, fgColor, ghostColor);
        // E: bottom-left
        drawSeg(dc, (mask & 0x10) != 0, x, y + halfH + pad, t, segH, fgColor, ghostColor);
        // F: top-left
        drawSeg(dc, (mask & 0x20) != 0, x, y + t + pad, t, segH, fgColor, ghostColor);
        // G: middle
        drawSeg(dc, (mask & 0x40) != 0, x + t + pad, y + halfH - (t / 2), segW, t, fgColor, ghostColor);
    }

    function drawSeg(dc, isOn, x, y, w, h, fgColor, ghostColor) {
        if (!isOn && ghostColor == null) {
            return;
        }
        dc.setColor(isOn ? fgColor : ghostColor, Gfx.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x, y, w, h, 1);
    }
}
