using Toybox.Application.Properties;
using Toybox.Graphics as Gfx;
using Toybox.Lang;

class SettingsManager {
    // 0=UA Tactical, 1=Classic Mono, 2=Military Olive, 3=Crimson Night, 4=Arctic Cyan, 5=Light MIP
    var theme = 0;

    // 0=System Bold, 1=Casio Tactical (Vector 7-segment)
    var clockStyle = 0;

    // 0=Off, 1=Icon, 2=Percent, 3=Days, 4=Icon+Percent
    var batteryDisplayType = 4;

    // 0=Off, 1=Steps, 2=Battery, 3=Calories, 4=ActiveWeek, 5=BodyBattery
    var barType = 1;

    // 0=Horizontal 12-segment bar, 1=Perimeter Arc Gauge
    var barStyle = 0;

    // Data fields:
    // 0=Off, 1=Steps, 2=HeartRate, 3=Pressure, 4=Calories, 5=BodyBattery,
    // 6=Distance, 7=Altitude, 8=Stress, 9=Floors, 10=UTC, 11=Wind, 12=Humidity
    var leftField = 1;
    var centerField = 2;
    var rightField = 3;

    // 0=mmHg, 1=hPa
    var pressureUnit = 0;

    // 0=Ambient (station), 1=Sea Level (MSLP)
    var pressureType = 0;

    // 0=Off, 1=Sunrise & Sunset, 2=Next Event Countdown
    var sunMode = 1;

    // 0=Modern (НД · 06 ГРУ), 1=Classic (06-НЕД-12), 2=Numeric (06.12.2026)
    var dateFormat = 0;

    // 0=Auto, 1=Ukrainian, 2=English
    var dateLang = 0;

    var showWeather = true;
    var showDate = true;
    var showSeconds = true;
    var alwaysOnSeconds = true; // MIP 1Hz onPartialUpdate
    var showStatus = true;
    var leadingZero = true;

    function initialize() {
        reload();
    }

    function reload() {
        theme = readNumber("Theme", 0);
        clockStyle = readNumber("ClockStyle", 0);
        batteryDisplayType = readNumber("BatteryDisplayType", 4);
        barType = readNumber("BarType", 1);
        barStyle = readNumber("BarStyle", 0);

        leftField = readNumber("LeftField", 1);
        centerField = readNumber("CenterField", 2);
        rightField = readNumber("RightField", 3);

        pressureUnit = readNumber("PressureUnit", 0);
        pressureType = readNumber("PressureType", 0);
        sunMode = readNumber("SunMode", 1);
        dateFormat = readNumber("DateFormat", 0);
        dateLang = readNumber("DateLang", 0);

        showWeather = readBoolean("ShowWeather", true);
        showDate = readBoolean("ShowDate", true);
        showSeconds = readBoolean("ShowSeconds", true);
        alwaysOnSeconds = readBoolean("AlwaysOnSeconds", true);
        showStatus = readBoolean("ShowStatus", true);
        leadingZero = readBoolean("LeadingZero", true);
    }

    function readNumber(key, defaultValue) {
        try {
            var val = Properties.getValue(key);
            if (val instanceof Lang.Number) {
                return val;
            } else if (val instanceof Lang.String) {
                var parsed = val.toNumber();
                return (parsed != null) ? parsed : defaultValue;
            }
        } catch (e) { }
        return defaultValue;
    }

    function readBoolean(key, defaultValue) {
        try {
            var val = Properties.getValue(key);
            if (val instanceof Lang.Boolean) {
                return val;
            } else if (val instanceof Lang.Number) {
                return (val != 0);
            }
        } catch (e) { }
        return defaultValue;
    }

    function getPalette() {
        if (theme == 1) {
            return {
                :bg => Gfx.COLOR_BLACK,
                :fg => Gfx.COLOR_WHITE,
                :muted => Gfx.COLOR_LT_GRAY,
                :accent => Gfx.COLOR_WHITE,
                :accent2 => Gfx.COLOR_LT_GRAY,
                :track => Gfx.COLOR_DK_GRAY,
                :ghost => 0x1A1A1A,
                :danger => Gfx.COLOR_RED,
                :heart => Gfx.COLOR_WHITE,
                :aod => Gfx.COLOR_LT_GRAY
            };
        } else if (theme == 2) {
            return {
                :bg => Gfx.COLOR_BLACK,
                :fg => Gfx.COLOR_WHITE,
                :muted => Gfx.COLOR_LT_GRAY,
                :accent => 0x8BC34A,
                :accent2 => 0xFFB300,
                :track => 0x2E382E,
                :ghost => 0x161D16,
                :danger => Gfx.COLOR_RED,
                :heart => 0xFF5252,
                :aod => 0x8BC34A
            };
        } else if (theme == 3) {
            return {
                :bg => Gfx.COLOR_BLACK,
                :fg => Gfx.COLOR_WHITE,
                :muted => Gfx.COLOR_LT_GRAY,
                :accent => 0xFF3B30,
                :accent2 => 0xFF9500,
                :track => 0x3A2020,
                :ghost => 0x201010,
                :danger => 0xFF3B30,
                :heart => 0xFF3B30,
                :aod => 0xAA3333
            };
        } else if (theme == 4) {
            return {
                :bg => Gfx.COLOR_BLACK,
                :fg => Gfx.COLOR_WHITE,
                :muted => Gfx.COLOR_LT_GRAY,
                :accent => 0x00E5FF,
                :accent2 => 0x80D8FF,
                :track => 0x1E3A44,
                :ghost => 0x0F1E24,
                :danger => 0xFF5252,
                :heart => 0xFF5252,
                :aod => 0x00AACC
            };
        } else if (theme == 5) {
            return {
                :bg => Gfx.COLOR_WHITE,
                :fg => Gfx.COLOR_BLACK,
                :muted => Gfx.COLOR_DK_GRAY,
                :accent => 0x0057B7,
                :accent2 => 0xD48800,
                :track => Gfx.COLOR_LT_GRAY,
                :ghost => 0xE6E9EE,
                :danger => Gfx.COLOR_DK_RED,
                :heart => Gfx.COLOR_DK_RED,
                :aod => Gfx.COLOR_DK_GRAY
            };
        }

        // Default (0): UA Tactical
        return {
            :bg => Gfx.COLOR_BLACK,
            :fg => Gfx.COLOR_WHITE,
            :muted => Gfx.COLOR_LT_GRAY,
            :accent => 0xFFD700,
            :accent2 => 0x00A8FF,
            :track => 0x333333,
            :ghost => 0x1A1A1A,
            :danger => 0xFF3B30,
            :heart => 0xFF453A,
            :aod => 0xAAAAAA
        };
    }
}
