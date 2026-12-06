using Toybox.Complications;
using Toybox.Graphics as Gfx;
using Toybox.Lang;
using Toybox.Math;
using Toybox.System as Sys;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.WatchUi as Ui;

class casuaView extends Ui.WatchFace {
    var mSettings;
    var mPalette;
    var mData;

    var mIsSleeping = false;
    var mRequiresBurnInProtection = false;
    var mPartialBudgetExceeded = false;

    // Responsive screen metrics
    var mWidth = 260;
    var mHeight = 260;
    var mCx = 130;
    var mCy = 130;
    var mScale = 1.0;

    // Saved clip region for 1Hz MIP partial updates
    var mSecClipX = 0;
    var mSecClipY = 0;
    var mSecClipW = 0;
    var mSecClipH = 0;
    var mSecDrawX = 0;
    var mSecDrawY = 0;

    // Precomputed bezel tick coordinates
    var mTicks = null;

    // Fonts scaled to screen resolution
    var mClockFont = Gfx.FONT_NUMBER_HOT;
    var mSecFont = Gfx.FONT_SMALL;
    var mDateFont = Gfx.FONT_SMALL;
    var mMetricFont = Gfx.FONT_TINY;
    var mTinyFont = Gfx.FONT_XTINY;

    var mDaysUaShort = ["НД", "ПН", "ВТ", "СР", "ЧТ", "ПТ", "СБ"];
    var mDaysUa3 = ["НЕД", "ПОН", "ВІВ", "СЕР", "ЧЕТ", "ПТН", "СУБ"];
    var mMonthsUa = ["СІЧ", "ЛЮТ", "БЕР", "КВІ", "ТРА", "ЧЕР", "ЛИП", "СЕР", "ВЕР", "ЖОВ", "ЛИС", "ГРУ"];

    var mDaysEnShort = ["SU", "MO", "TU", "WE", "TH", "FR", "SA"];
    var mDaysEn3 = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
    var mMonthsEn = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];

    function initialize() {
        Ui.WatchFace.initialize();
        mSettings = new SettingsManager();
        mPalette = mSettings.getPalette();
        mData = new DataProvider();

        var devSettings = Sys.getDeviceSettings();
        if (devSettings has :requiresBurnInProtection) {
            mRequiresBurnInProtection = devSettings.requiresBurnInProtection;
        }
    }

    function onSettingsChanged() {
        mSettings.reload();
        mPalette = mSettings.getPalette();
        mPartialBudgetExceeded = false;
    }

    function onPowerBudgetExceeded() {
        mPartialBudgetExceeded = true;
    }

    function isUkrainian() {
        if (mSettings.dateLang == 1) { return true; }
        if (mSettings.dateLang == 2) { return false; }
        var devSettings = Sys.getDeviceSettings();
        if ((devSettings has :systemLanguage) && (Sys has :LANGUAGE_UKR)) {
            return (devSettings.systemLanguage == Sys.LANGUAGE_UKR);
        }
        return true;
    }

    function onLayout(dc) {
        mWidth = dc.getWidth();
        mHeight = dc.getHeight();
        mCx = mWidth / 2;
        mCy = mHeight / 2;
        mScale = mWidth.toFloat() / 260.0;

        if (mWidth >= 360) {
            mClockFont = Gfx.FONT_NUMBER_THAI_HOT;
            mSecFont = Gfx.FONT_SMALL;
            mDateFont = Gfx.FONT_SMALL;
            mMetricFont = Gfx.FONT_SMALL;
            mTinyFont = Gfx.FONT_XTINY;
        } else if (mWidth >= 260) {
            mClockFont = Gfx.FONT_NUMBER_HOT;
            mSecFont = Gfx.FONT_SMALL;
            mDateFont = Gfx.FONT_SMALL;
            mMetricFont = Gfx.FONT_TINY;
            mTinyFont = Gfx.FONT_XTINY;
        } else if (mWidth >= 230) {
            mClockFont = Gfx.FONT_NUMBER_MEDIUM;
            mSecFont = Gfx.FONT_TINY;
            mDateFont = Gfx.FONT_TINY;
            mMetricFont = Gfx.FONT_XTINY;
            mTinyFont = Gfx.FONT_XTINY;
        } else {
            // Compact 218x218 displays (e.g. Forerunner 55 / Vivoactive 4S)
            mClockFont = Gfx.FONT_NUMBER_MEDIUM;
            mSecFont = Gfx.FONT_XTINY;
            mDateFont = Gfx.FONT_XTINY;
            mMetricFont = Gfx.FONT_XTINY;
            mTinyFont = Gfx.FONT_XTINY;
        }

        precomputeTicks();
    }

    function precomputeTicks() {
        mTicks = new [60];
        var outerR = (mWidth / 2.0) - (2.0 * mScale);
        for (var i = 0; i < 60; i++) {
            var angle = ((i * 6.0) - 90.0) * Math.PI / 180.0;
            var isCardinal = (i % 15 == 0);
            var isMajor = (i % 5 == 0);
            var len = isCardinal ? (7.5 * mScale) : (isMajor ? (5.0 * mScale) : (2.8 * mScale));
            var innerR = outerR - len;

            var cosA = Math.cos(angle);
            var sinA = Math.sin(angle);
            mTicks[i] = [
                Math.round(mCx + innerR * cosA).toNumber(),
                Math.round(mCy + innerR * sinA).toNumber(),
                Math.round(mCx + outerR * cosA).toNumber(),
                Math.round(mCy + outerR * sinA).toNumber(),
                isMajor,
                isCardinal
            ];
        }
    }

    function onShow() {
        mData.refreshData(true);
    }

    function onExitSleep() {
        mIsSleeping = false;
        Ui.requestUpdate();
    }

    function onEnterSleep() {
        mIsSleeping = true;
        Ui.requestUpdate();
    }

    // 1Hz MIP always-on seconds update within strict 30ms power budget
    function onPartialUpdate(dc) {
        if (!mSettings.showSeconds || !mSettings.alwaysOnSeconds || mRequiresBurnInProtection || mPartialBudgetExceeded || mSecClipW <= 0) {
            return;
        }
        var clockTime = Sys.getClockTime();
        var secStr = clockTime.sec.format("%02d");

        dc.setClip(mSecClipX, mSecClipY, mSecClipW, mSecClipH);
        dc.setColor(mPalette[:bg], mPalette[:bg]);
        dc.fillRectangle(mSecClipX, mSecClipY, mSecClipW, mSecClipH);
        dc.setColor(mPalette[:accent], Gfx.COLOR_TRANSPARENT);
        dc.drawText(mSecDrawX, mSecDrawY, mSecFont, secStr, Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER);
        dc.clearClip();
    }

    function onUpdate(dc) {
        if (dc has :clearClip) {
            dc.clearClip();
        }
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }

        mData.refreshData(false);

        if (mIsSleeping && mRequiresBurnInProtection) {
            drawAodMode(dc);
            return;
        }

        dc.setColor(mPalette[:bg], mPalette[:bg]);
        dc.clear();

        // 1. Tactical outer bezel ticks
        drawBezelTicks(dc);

        // 2. Perimeter Arc Gauge (if barStyle == 1)
        if (mSettings.barType > 0 && mSettings.barStyle == 1) {
            drawPerimeterArcGauge(dc);
        }

        // 3. Top status & battery zone
        drawTopZone(dc);

        // 4. Sun row (Sunrise/Sunset or Next Event Countdown)
        if (mSettings.sunMode > 0) {
            drawSunRow(dc);
        }

        // 5. Horizontal Segmented Progress Bar (if barStyle == 0)
        if (mSettings.barType > 0 && mSettings.barStyle == 0) {
            drawProgressBar(dc);
        }

        // 6. Hero Clock + Seconds
        drawClock(dc);

        // 7. Localized Date row
        if (mSettings.showDate) {
            drawDateRow(dc);
        }

        // 8. Customizable Data Fields (1, 2, or 3 slots)
        drawDataFields(dc);

        // 9. Bottom Weather & City row
        if (mSettings.showWeather) {
            drawBottomWeather(dc);
        }
    }

    function drawAodMode(dc) {
        dc.setColor(Gfx.COLOR_BLACK, Gfx.COLOR_BLACK);
        dc.clear();

        var clockTime = Sys.getClockTime();
        var shiftX = ((clockTime.min % 5) - 2) * Math.round(mScale).toNumber();
        var shiftY = (((clockTime.min / 5) % 5) - 2) * Math.round(mScale).toNumber();
        var timeStr = formatClockHourMin(clockTime);

        if (mSettings.clockStyle == 1) {
            var dW = Math.round(25 * mScale).toNumber();
            var dH = Math.round(46 * mScale).toNumber();
            var thick = Math.round(4 * mScale).toNumber();
            if (thick < 3) { thick = 3; }
            var gap = Math.round(5 * mScale).toNumber();
            var cW = Math.round(8 * mScale).toNumber();
            var totalW = TacticalDigits.measureTimeWidth(timeStr, dW, gap, cW);
            TacticalDigits.drawTime(dc, mCx - totalW / 2 + shiftX, mCy - Math.round(8 * mScale).toNumber() + shiftY, dW, dH, thick, gap, cW, timeStr, mPalette[:aod], null);
        } else {
            dc.setColor(mPalette[:aod], Gfx.COLOR_TRANSPARENT);
            dc.drawText(mCx + shiftX, mCy - Math.round(8 * mScale).toNumber() + shiftY, mClockFont, timeStr, Gfx.TEXT_JUSTIFY_CENTER | Gfx.TEXT_JUSTIFY_VCENTER);
        }

        if (mSettings.showDate) {
            dc.setColor(Gfx.COLOR_DK_GRAY, Gfx.COLOR_TRANSPARENT);
            dc.drawText(mCx + shiftX, mCy + Math.round(34 * mScale).toNumber() + shiftY, mTinyFont, buildFullDateString(), Gfx.TEXT_JUSTIFY_CENTER | Gfx.TEXT_JUSTIFY_VCENTER);
        }
    }

    function drawBezelTicks(dc) {
        if (mTicks == null) { return; }
        var thinW = (mScale >= 1.5) ? 2 : 1;
        var boldW = (mScale >= 1.5) ? 3 : 2;

        for (var i = 0; i < 60; i++) {
            var t = mTicks[i];
            if (t[5]) {
                dc.setColor(mPalette[:accent], Gfx.COLOR_TRANSPARENT);
                dc.setPenWidth(boldW);
            } else if (t[4]) {
                dc.setColor(mPalette[:muted], Gfx.COLOR_TRANSPARENT);
                dc.setPenWidth(thinW);
            } else {
                dc.setColor(mPalette[:track], Gfx.COLOR_TRANSPARENT);
                dc.setPenWidth(1);
            }
            dc.drawLine(t[0], t[1], t[2], t[3]);
        }
    }

    function drawPerimeterArcGauge(dc) {
        var r = Math.round((mWidth / 2.0) - (11.5 * mScale)).toNumber();
        var penW = Math.round(4.0 * mScale).toNumber();
        if (penW < 3) { penW = 3; }

        // Top arc from 140 deg to 40 deg (100 deg sweep clockwise)
        var startDeg = 140;
        var endDeg = 40;
        var sweep = 100;

        dc.setPenWidth(penW);
        dc.setColor(mPalette[:track], Gfx.COLOR_TRANSPARENT);
        dc.drawArc(mCx, mCy, r, Gfx.ARC_CLOCKWISE, startDeg, endDeg);

        var ratio = mData.getProgressRatio(mSettings.barType);
        if (ratio > 0.01) {
            var fillDeg = startDeg - Math.round(ratio * sweep).toNumber();
            if (fillDeg < endDeg) { fillDeg = endDeg; }
            if (fillDeg < startDeg) {
                var fillColor = getProgressColor(ratio);
                dc.setColor(fillColor, Gfx.COLOR_TRANSPARENT);
                dc.drawArc(mCx, mCy, r, Gfx.ARC_CLOCKWISE, startDeg, fillDeg);
            }
        }
    }

    function getProgressColor(ratio) {
        if (mSettings.barType == 2 && ratio <= 0.2) {
            return mPalette[:danger];
        } else if (mSettings.barType == 5) {
            return mPalette[:accent2];
        }
        return mPalette[:accent];
    }

    function drawTopZone(dc) {
        var y = Math.round(mHeight * ((mSettings.barType > 0 && mSettings.barStyle == 1) ? 0.155 : 0.13)).toNumber();
        var devSettings = Sys.getDeviceSettings();

        if (mSettings.showStatus) {
            var leftX = mCx - Math.round(mWidth * 0.18).toNumber();
            var rightX = mCx + Math.round(mWidth * 0.18).toNumber();

            var btColor = devSettings.phoneConnected ? mPalette[:accent2] : mPalette[:track];
            VectorIcons.drawBluetooth(dc, leftX, y, mScale * 0.9, btColor);

            var notifCount = (devSettings has :notificationCount) ? devSettings.notificationCount : 0;
            var isDnd = (devSettings has :doNotDisturb) ? devSettings.doNotDisturb : false;
            if (isDnd) {
                dc.setColor(mPalette[:danger], Gfx.COLOR_TRANSPARENT);
                dc.fillCircle(rightX, y, Math.round(4 * mScale).toNumber());
                dc.setColor(mPalette[:bg], Gfx.COLOR_TRANSPARENT);
                dc.setPenWidth((mScale >= 1.4) ? 2 : 1);
                dc.drawLine(rightX - Math.round(2.5 * mScale).toNumber(), y, rightX + Math.round(2.5 * mScale).toNumber(), y);
            } else if (notifCount > 0) {
                dc.setColor(mPalette[:accent], Gfx.COLOR_TRANSPARENT);
                dc.fillCircle(rightX - Math.round(6 * mScale).toNumber(), y, Math.round(2.5 * mScale).toNumber());
                dc.setColor(mPalette[:fg], Gfx.COLOR_TRANSPARENT);
                dc.drawText(rightX + Math.round(2 * mScale).toNumber(), y, mTinyFont, notifCount.format("%d"), Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER);
            }
        }

        if (mSettings.batteryDisplayType == 0) { return; }

        var stats = Sys.getSystemStats();
        var battLevel = stats.battery;
        var isCharging = stats.charging;
        var battColor = (battLevel <= 20 && !isCharging) ? mPalette[:danger] : mPalette[:fg];

        if (mSettings.batteryDisplayType == 1) {
            VectorIcons.drawBattery(dc, mCx, y, mScale, battLevel, isCharging, mPalette[:fg], mPalette[:danger], mPalette[:bg]);
        } else if (mSettings.batteryDisplayType == 2) {
            dc.setColor(battColor, Gfx.COLOR_TRANSPARENT);
            dc.drawText(mCx, y, mTinyFont, battLevel.format("%d") + "%", Gfx.TEXT_JUSTIFY_CENTER | Gfx.TEXT_JUSTIFY_VCENTER);
        } else if (mSettings.batteryDisplayType == 3) {
            var daysStr = "--d";
            if ((stats has :batteryInDays) && stats.batteryInDays != null) {
                daysStr = stats.batteryInDays.format("%d") + "d";
            }
            dc.setColor(battColor, Gfx.COLOR_TRANSPARENT);
            dc.drawText(mCx, y, mTinyFont, daysStr, Gfx.TEXT_JUSTIFY_CENTER | Gfx.TEXT_JUSTIFY_VCENTER);
        } else {
            var pctStr = battLevel.format("%d") + "%";
            var textW = dc.getTextWidthInPixels(pctStr, mTinyFont);
            var iconW = Math.round(24 * mScale).toNumber();
            var gap = Math.round(5 * mScale).toNumber();
            var startX = mCx - (iconW + gap + textW) / 2;

            VectorIcons.drawBattery(dc, startX + iconW / 2, y, mScale * 0.9, battLevel, isCharging, mPalette[:fg], mPalette[:danger], mPalette[:bg]);
            dc.setColor(battColor, Gfx.COLOR_TRANSPARENT);
            dc.drawText(startX + iconW + gap, y, mTinyFont, pctStr, Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER);
        }
    }

    function drawSunRow(dc) {
        var y = Math.round(mHeight * ((mSettings.barType > 0 && mSettings.barStyle == 1) ? 0.255 : 0.235)).toNumber();
        var iconSpan = Math.round(18 * mScale).toNumber();

        if (mSettings.sunMode == 2) {
            // Smart countdown to next sun event
            var cd = mData.getNextSunCountdown(isUkrainian());
            var txt = cd[:text];
            var isSr = cd[:isSunrise];
            var tw = dc.getTextWidthInPixels(txt, mTinyFont);
            var startX = mCx - (tw + iconSpan) / 2;
            VectorIcons.drawSun(dc, startX + Math.round(4 * mScale).toNumber(), y, mScale * 0.85, isSr, isSr ? mPalette[:accent] : mPalette[:accent2]);
            dc.setColor(mPalette[:muted], Gfx.COLOR_TRANSPARENT);
            dc.drawText(startX + Math.round(15 * mScale).toNumber(), y, mTinyFont, txt, Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER);
            return;
        }

        // Default (1): Sunrise left + Sunset right
        var offsetX = Math.round(mWidth * 0.19).toNumber();

        var srCx = mCx - offsetX;
        var srTextW = dc.getTextWidthInPixels(mData.mSunriseStr, mTinyFont);
        var srStart = srCx - (srTextW + iconSpan) / 2;
        VectorIcons.drawSun(dc, srStart + Math.round(4 * mScale).toNumber(), y, mScale * 0.85, true, mPalette[:accent]);
        dc.setColor(mPalette[:muted], Gfx.COLOR_TRANSPARENT);
        dc.drawText(srStart + Math.round(15 * mScale).toNumber(), y, mTinyFont, mData.mSunriseStr, Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER);

        var ssCx = mCx + offsetX;
        var ssTextW = dc.getTextWidthInPixels(mData.mSunsetStr, mTinyFont);
        var ssStart = ssCx - (ssTextW + iconSpan) / 2;
        VectorIcons.drawSun(dc, ssStart + Math.round(4 * mScale).toNumber(), y, mScale * 0.85, false, mPalette[:accent2]);
        dc.setColor(mPalette[:muted], Gfx.COLOR_TRANSPARENT);
        dc.drawText(ssStart + Math.round(15 * mScale).toNumber(), y, mTinyFont, mData.mSunsetStr, Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER);
    }

    function drawProgressBar(dc) {
        var y = Math.round(mHeight * 0.315).toNumber();
        var barW = Math.round(mWidth * 0.68).toNumber();
        var barH = Math.round(4.5 * mScale).toNumber();
        if (barH < 3) { barH = 3; }

        var segments = 12;
        var gap = Math.round(3 * mScale).toNumber();
        if (gap < 2) { gap = 2; }
        var segW = (barW - gap * (segments - 1)) / segments;
        var actualW = segW * segments + gap * (segments - 1);
        var startX = mCx - actualW / 2;
        var radius = barH / 2;

        var ratio = mData.getProgressRatio(mSettings.barType);
        var filled = Math.round(ratio * segments).toNumber();
        if (ratio > 0.0 && filled == 0) { filled = 1; }

        var fillColor = getProgressColor(ratio);

        for (var i = 0; i < segments; i++) {
            var sx = startX + i * (segW + gap);
            dc.setColor((i < filled) ? fillColor : mPalette[:track], Gfx.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(sx, y - barH / 2, segW, barH, radius);
        }
    }

    function formatClockHourMin(clockTime) {
        var hour = clockTime.hour;
        if (!Sys.getDeviceSettings().is24Hour) {
            hour = hour % 12;
            if (hour == 0) { hour = 12; }
        }
        var hourStr = mSettings.leadingZero ? hour.format("%02d") : hour.format("%d");
        return hourStr + ":" + clockTime.min.format("%02d");
    }

    function drawClock(dc) {
        var clockTime = Sys.getClockTime();
        var timeStr = formatClockHourMin(clockTime);
        var y = Math.round(mHeight * ((mSettings.barType > 0 && mSettings.barStyle == 1) ? 0.465 : 0.48)).toNumber();

        var canAlwaysSec = (mSettings.alwaysOnSeconds && !mRequiresBurnInProtection && !mPartialBudgetExceeded);
        var showSec = mSettings.showSeconds && (!mIsSleeping || canAlwaysSec);

        var secStr = clockTime.sec.format("%02d");
        var secW = showSec ? dc.getTextWidthInPixels("88", mSecFont) : 0;
        var secH = showSec ? dc.getFontHeight(mSecFont) : 0;
        var secGap = Math.round(5 * mScale).toNumber();

        var timeW = 0;
        var timeLeft = 0;

        if (mSettings.clockStyle == 1) {
            // Casio Tactical Vector 7-segment clock
            var dW = Math.round((showSec ? 25 : 28) * mScale).toNumber();
            var dH = Math.round((showSec ? 48 : 54) * mScale).toNumber();
            var thick = Math.round(4.5 * mScale).toNumber();
            if (thick < 3) { thick = 3; }
            var gap = Math.round(5 * mScale).toNumber();
            var cW = Math.round(8 * mScale).toNumber();

            timeW = TacticalDigits.measureTimeWidth(timeStr, dW, gap, cW);
            var totalW = showSec ? (timeW + secGap + secW) : timeW;
            timeLeft = mCx - totalW / 2;

            TacticalDigits.drawTime(dc, timeLeft, y, dW, dH, thick, gap, cW, timeStr, mPalette[:fg], mPalette[:ghost]);
        } else {
            // System bold font
            timeW = dc.getTextWidthInPixels(timeStr, mClockFont);
            var totalW = showSec ? (timeW + secGap + secW) : timeW;
            timeLeft = mCx - totalW / 2;

            dc.setColor(mPalette[:fg], Gfx.COLOR_TRANSPARENT);
            dc.drawText(timeLeft, y, mClockFont, timeStr, Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER);
        }

        if (showSec) {
            mSecDrawX = timeLeft + timeW + secGap;
            mSecDrawY = y + Math.round(10 * mScale).toNumber();
            mSecClipX = mSecDrawX - 2;
            mSecClipY = mSecDrawY - (secH / 2) - 1;
            mSecClipW = secW + 4;
            mSecClipH = secH + 2;

            dc.setColor(mPalette[:accent], Gfx.COLOR_TRANSPARENT);
            dc.drawText(mSecDrawX, mSecDrawY, mSecFont, secStr, Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER);
        } else {
            mSecClipW = 0;
        }
    }

    function buildFullDateString() {
        var today = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var ukr = isUkrainian();
        if (mSettings.dateFormat == 2) {
            return Lang.format("$1$.$2$.$3$", [today.day.format("%02d"), today.month.format("%02d"), today.year.format("%04d")]);
        } else if (mSettings.dateFormat == 1) {
            var d3 = ukr ? mDaysUa3[(today.day_of_week - 1) % 7] : mDaysEn3[(today.day_of_week - 1) % 7];
            return Lang.format("$1$-$2$-$3$", [today.day.format("%02d"), d3, today.month.format("%02d")]);
        }
        var dow = ukr ? mDaysUaShort[(today.day_of_week - 1) % 7] : mDaysEnShort[(today.day_of_week - 1) % 7];
        var mon = ukr ? mMonthsUa[(today.month - 1) % 12] : mMonthsEn[(today.month - 1) % 12];
        return Lang.format("$1$ · $2$ $3$", [dow, today.day.format("%02d"), mon]);
    }

    function drawDateRow(dc) {
        var y = Math.round(mHeight * 0.63).toNumber();
        var today = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var ukr = isUkrainian();

        if (mSettings.dateFormat == 0) {
            var dow = ukr ? mDaysUaShort[(today.day_of_week - 1) % 7] : mDaysEnShort[(today.day_of_week - 1) % 7];
            var mon = ukr ? mMonthsUa[(today.month - 1) % 12] : mMonthsEn[(today.month - 1) % 12];
            var restStr = Lang.format(" · $1$ $2$", [today.day.format("%02d"), mon]);

            var dowW = dc.getTextWidthInPixels(dow, mDateFont);
            var restW = dc.getTextWidthInPixels(restStr, mDateFont);
            var startX = mCx - (dowW + restW) / 2;

            dc.setColor(mPalette[:accent], Gfx.COLOR_TRANSPARENT);
            dc.drawText(startX, y, mDateFont, dow, Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER);
            dc.setColor(mPalette[:fg], Gfx.COLOR_TRANSPARENT);
            dc.drawText(startX + dowW, y, mDateFont, restStr, Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER);
        } else {
            dc.setColor(mPalette[:fg], Gfx.COLOR_TRANSPARENT);
            dc.drawText(mCx, y, mDateFont, buildFullDateString(), Gfx.TEXT_JUSTIFY_CENTER | Gfx.TEXT_JUSTIFY_VCENTER);
        }
    }

    function drawDataFields(dc) {
        var active = [];
        if (mSettings.leftField > 0) { active.add(mSettings.leftField); }
        if (mSettings.centerField > 0) { active.add(mSettings.centerField); }
        if (mSettings.rightField > 0) { active.add(mSettings.rightField); }

        var count = active.size();
        if (count == 0) { return; }

        var y = Math.round(mHeight * 0.745).toNumber();
        var divH = Math.round(10 * mScale).toNumber();

        if (count == 1) {
            drawSingleField(dc, mCx, y, active[0], false);
        } else if (count == 2) {
            dc.setColor(mPalette[:track], Gfx.COLOR_TRANSPARENT);
            dc.setPenWidth(1);
            dc.drawLine(mCx, y - divH, mCx, y + divH);

            drawSingleField(dc, mCx - Math.round(mWidth * 0.21).toNumber(), y, active[0], false);
            drawSingleField(dc, mCx + Math.round(mWidth * 0.21).toNumber(), y, active[1], false);
        } else {
            // 3 compact fields with 2 hairline dividers
            var dOff = Math.round(mWidth * 0.14).toNumber();
            dc.setColor(mPalette[:track], Gfx.COLOR_TRANSPARENT);
            dc.setPenWidth(1);
            dc.drawLine(mCx - dOff, y - divH, mCx - dOff, y + divH);
            dc.drawLine(mCx + dOff, y - divH, mCx + dOff, y + divH);

            drawSingleField(dc, mCx - Math.round(mWidth * 0.28).toNumber(), y, active[0], true);
            drawSingleField(dc, mCx, y, active[1], true);
            drawSingleField(dc, mCx + Math.round(mWidth * 0.28).toNumber(), y, active[2], true);
        }
    }

    // Field types: 1=Steps, 2=HR, 3=Pressure, 4=Calories, 5=BodyBattery, 6=Distance,
    //              7=Altitude, 8=Stress, 9=Floors, 10=UTC, 11=Wind, 12=Humidity
    function drawSingleField(dc, cx, cy, fieldType, compact) {
        var font = compact ? mTinyFont : mMetricFont;
        var iconScale = compact ? (mScale * 0.78) : (mScale * 0.92);
        var valStr = "--";
        var textColor = mPalette[:fg];

        if (fieldType == 1) {
            var st = mData.getSteps();
            valStr = (compact && st >= 10000) ? ((st / 1000.0).format("%.1f") + "k") : st.format("%d");
        } else if (fieldType == 2) {
            var hr = mData.getHeartRate();
            valStr = (hr != null) ? hr.format("%d") : "--";
        } else if (fieldType == 3) {
            valStr = mData.getPressureString(mSettings.pressureUnit, mSettings.pressureType);
            if (mData.mStormAlert) { textColor = mPalette[:danger]; }
        } else if (fieldType == 4) {
            valStr = mData.getCalories().format("%d");
        } else if (fieldType == 5) {
            valStr = (mData.mBodyBattery != null) ? mData.mBodyBattery.format("%d") : "--";
        } else if (fieldType == 6) {
            valStr = mData.getDistanceString();
        } else if (fieldType == 7) {
            valStr = mData.getAltitudeString();
        } else if (fieldType == 8) {
            valStr = (mData.mStress != null) ? mData.mStress.format("%d") : "--";
        } else if (fieldType == 9) {
            valStr = mData.getFloors().format("%d");
        } else if (fieldType == 10) {
            valStr = mData.getUtcTimeString();
        } else if (fieldType == 11) {
            valStr = mData.getWindString();
        } else if (fieldType == 12) {
            valStr = mData.getHumidityString();
        }

        var textW = dc.getTextWidthInPixels(valStr, font);
        var iconSpace = Math.round((compact ? 11 : 14) * mScale).toNumber();
        var startX = cx - (iconSpace + textW) / 2;

        if (fieldType == 3) {
            dc.setColor(textColor, Gfx.COLOR_TRANSPARENT);
            dc.drawText(startX, cy, font, valStr, Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER);
            VectorIcons.drawPressureTrend(
                dc,
                startX + textW + Math.round((compact ? 7 : 9) * mScale).toNumber(),
                cy,
                iconScale,
                mData.mPressureTrend,
                mPalette[:accent],
                mPalette[:danger],
                mPalette[:muted]
            );
            return;
        }

        var iconCx = startX + Math.round((compact ? 4 : 5) * mScale).toNumber();
        if (fieldType == 1) {
            VectorIcons.drawSteps(dc, iconCx, cy, iconScale, mPalette[:accent]);
        } else if (fieldType == 2) {
            VectorIcons.drawHeart(dc, iconCx, cy, iconScale, mPalette[:heart]);
        } else if (fieldType == 4) {
            VectorIcons.drawFlame(dc, iconCx, cy, iconScale, mPalette[:accent]);
        } else if (fieldType == 5) {
            VectorIcons.drawBolt(dc, iconCx, cy, iconScale, mPalette[:accent2]);
        } else if (fieldType == 6) {
            VectorIcons.drawDistance(dc, iconCx, cy, iconScale, mPalette[:accent2]);
        } else if (fieldType == 7) {
            VectorIcons.drawMountain(dc, iconCx, cy, iconScale, mPalette[:muted]);
        } else if (fieldType == 8) {
            VectorIcons.drawStress(dc, iconCx, cy, iconScale, mPalette[:accent2]);
        } else if (fieldType == 9) {
            VectorIcons.drawStairs(dc, iconCx, cy, iconScale, mPalette[:accent]);
        } else if (fieldType == 10) {
            VectorIcons.drawGlobe(dc, iconCx, cy, iconScale, mPalette[:accent2]);
        } else if (fieldType == 11) {
            VectorIcons.drawWind(dc, iconCx, cy, iconScale, mPalette[:muted]);
        } else if (fieldType == 12) {
            VectorIcons.drawDrop(dc, iconCx, cy, iconScale, mPalette[:accent2]);
        }

        dc.setColor(textColor, Gfx.COLOR_TRANSPARENT);
        dc.drawText(startX + iconSpace, cy, font, valStr, Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER);
    }

    function drawBottomWeather(dc) {
        var y = Math.round(mHeight * 0.87).toNumber();
        var tempStr = mData.mTempStr;
        var loc = mData.mLocationName;
        var hasIcon = (mData.mWeatherCategory >= 0);

        if (loc != null && loc.length() > 11) {
            loc = loc.substring(0, 10) + ".";
        }

        var iconSpace = hasIcon ? Math.round(16 * mScale).toNumber() : 0;
        var tempW = dc.getTextWidthInPixels(tempStr, mTinyFont);
        var restStr = (loc != null && loc.length() > 0) ? (" · " + loc) : "";
        var restW = (restStr.length() > 0) ? dc.getTextWidthInPixels(restStr, mTinyFont) : 0;
        var startX = mCx - (iconSpace + tempW + restW) / 2;

        if (hasIcon) {
            VectorIcons.drawWeather(dc, startX + Math.round(6 * mScale).toNumber(), y, mScale * 0.9, mData.mWeatherCategory, mPalette[:accent], mPalette[:accent2], mPalette[:muted]);
        }

        dc.setColor(mPalette[:accent2], Gfx.COLOR_TRANSPARENT);
        dc.drawText(startX + iconSpace, y, mTinyFont, tempStr, Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER);

        if (restW > 0) {
            dc.setColor(mPalette[:muted], Gfx.COLOR_TRANSPARENT);
            dc.drawText(startX + iconSpace + tempW, y, mTinyFont, restStr, Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER);
        }
    }

    // Maps touch/long-press coordinates to Garmin Connect IQ 4.2+ Complications
    function getComplicationForTap(x, y) {
        if (!(Toybox has :Complications)) { return null; }

        // Top battery zone
        if (y < mHeight * 0.22) {
            return Complications.COMPLICATION_TYPE_BATTERY;
        }
        // Bottom weather zone
        if (y > mHeight * 0.82) {
            return Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE;
        }
        // Data fields zone
        if (y >= mHeight * 0.68 && y <= mHeight * 0.82) {
            var active = [];
            if (mSettings.leftField > 0) { active.add(mSettings.leftField); }
            if (mSettings.centerField > 0) { active.add(mSettings.centerField); }
            if (mSettings.rightField > 0) { active.add(mSettings.rightField); }

            var count = active.size();
            var fieldType = 0;
            if (count == 1) {
                fieldType = active[0];
            } else if (count == 2) {
                fieldType = (x < mCx) ? active[0] : active[1];
            } else if (count == 3) {
                if (x < mWidth * 0.36) { fieldType = active[0]; }
                else if (x > mWidth * 0.64) { fieldType = active[2]; }
                else { fieldType = active[1]; }
            }
            return mapFieldToComplication(fieldType);
        }
        return null;
    }

    function mapFieldToComplication(fieldType) {
        if (fieldType == 1) { return Complications.COMPLICATION_TYPE_STEPS; }
        if (fieldType == 2) { return Complications.COMPLICATION_TYPE_HEART_RATE; }
        if (fieldType == 3) { return Complications.COMPLICATION_TYPE_SEA_LEVEL_PRESSURE; }
        if (fieldType == 4) { return Complications.COMPLICATION_TYPE_CALORIES; }
        if (fieldType == 5) { return Complications.COMPLICATION_TYPE_BODY_BATTERY; }
        if (fieldType == 7) { return Complications.COMPLICATION_TYPE_ALTITUDE; }
        if (fieldType == 8) { return Complications.COMPLICATION_TYPE_STRESS; }
        if (fieldType == 9) { return Complications.COMPLICATION_TYPE_FLOORS_CLIMBED; }
        return null;
    }
}
