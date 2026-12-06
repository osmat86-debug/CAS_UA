using Toybox.Graphics as Gfx;
using Toybox.Math;

// Resolution-independent tactical 7-segment vector digit renderer (Casio style)
module TacticalDigits {
    // Segment bitmask per digit 0-9:
    // bit 0 = top (A), bit 1 = top-right (B), bit 2 = bottom-right (C),
    // bit 3 = bottom (D), bit 4 = bottom-left (E), bit 5 = top-left (F), bit 6 = middle (G)
    const DIGIT_MASKS = [
        0x3F, // 0: A B C D E F
        0x06, // 1: B C
        0x5B, // 2: A B D E G
        0x4F, // 3: A B C D G
        0x66, // 4: B C F G
        0x6D, // 5: A C D F G
        0x7D, // 6: A C D E F G
        0x07, // 7: A B C
        0x7F, // 8: A B C D E F G
        0x6F  // 9: A B C D F G
    ];

    function measureTimeWidth(timeStr, digitW, gap, colonW) {
        var total = 0;
        var len = timeStr.length();
        for (var i = 0; i < len; i++) {
            var ch = timeStr.substring(i, i + 1);
            if (ch.equals(":")) {
                total += colonW;
            } else {
                total += digitW;
            }
            if (i < len - 1) {
                total += gap;
            }
        }
        return total;
    }

    // Draws "HH:MM" left-aligned at (startX, cy) vertically centered
    function drawTime(dc, startX, cy, digitW, digitH, thick, gap, colonW, timeStr, fgColor, ghostColor) {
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
                    drawDigit(dc, x, topY, digitW, digitH, thick, DIGIT_MASKS[num], fgColor, ghostColor);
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

    function drawDigit(dc, x, y, w, h, t, mask, fgColor, ghostColor) {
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
