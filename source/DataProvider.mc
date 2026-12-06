using Toybox.Activity;
using Toybox.ActivityMonitor;
using Toybox.Application.Storage;
using Toybox.Lang;
using Toybox.Math;
using Toybox.Position;
using Toybox.SensorHistory;
using Toybox.System as Sys;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.Weather;

class DataProvider {
    // Staggered refresh timestamps (seconds)
    var mLastWeatherRefresh = 0;
    var mLastSunRefresh = 0;
    var mLastSunDay = -1;
    var mLastPressureRefresh = 0;
    var mLastSensorRefresh = 0;

    // Weather & Sun
    var mSunriseStr = "--:--";
    var mSunsetStr = "--:--";
    var mSunriseEpoch = null;
    var mSunsetEpoch = null;
    var mTempStr = "--°";
    var mLocationName = "";
    var mWeatherCategory = -1; // -1=unknown, 0=clear, 1=partly, 2=cloudy, 3=rain, 4=storm, 5=snow
    var mWindSpeedMs = null;
    var mHumidity = null;

    // Barometer
    var mAmbientHPa = null;
    var mSeaLevelHPa = null;
    var mPressureTrend = 0; // -2 storm drop, -1 falling, 0 stable, +1 rising
    var mStormAlert = false;

    // Slow sensors
    var mBodyBattery = null;
    var mStress = null;
    var mAltitudeM = null;

    function initialize() {
        refreshData(true);
    }

    function refreshData(force) {
        var now = Time.now();
        var nowSec = now.value();
        var today = Gregorian.info(now, Time.FORMAT_SHORT);

        // Weather every 15 minutes
        if (force || (nowSec - mLastWeatherRefresh) >= 900) {
            mLastWeatherRefresh = nowSec;
            updateWeather();
        }

        // Sunrise/Sunset every 30 minutes or on day change
        if (force || (nowSec - mLastSunRefresh) >= 1800 || today.day != mLastSunDay) {
            mLastSunRefresh = nowSec;
            mLastSunDay = today.day;
            updateSun();
        }

        // Barometer & 3-hour trend every 5 minutes
        if (force || (nowSec - mLastPressureRefresh) >= 300) {
            mLastPressureRefresh = nowSec;
            updatePressure();
        }

        // Body Battery / Stress / Altitude every 60 seconds
        if (force || (nowSec - mLastSensorRefresh) >= 60) {
            mLastSensorRefresh = nowSec;
            updateSlowSensors();
        }
    }

    function getLastLocation() {
        if (Toybox has :Weather) {
            try {
                var cond = Weather.getCurrentConditions();
                if (cond != null && cond.observationLocationPosition != null) {
                    saveLocation(cond.observationLocationPosition);
                    return cond.observationLocationPosition;
                }
            } catch (e) { }
        }

        try {
            var actInfo = Activity.getActivityInfo();
            if (actInfo != null && actInfo.currentLocation != null) {
                saveLocation(actInfo.currentLocation);
                return actInfo.currentLocation;
            }
        } catch (e) { }

        try {
            var posInfo = Position.getInfo();
            if (posInfo != null && posInfo.position != null) {
                var deg = posInfo.position.toDegrees();
                if (deg != null && deg.size() == 2 && (deg[0] != 0.0 || deg[1] != 0.0)) {
                    saveLocation(posInfo.position);
                    return posInfo.position;
                }
            }
        } catch (e) { }

        try {
            var lat = Storage.getValue("LastLocationLat");
            var lon = Storage.getValue("LastLocationLng");
            if (lat != null && lon != null) {
                return new Position.Location({
                    :latitude => lat.toDouble(),
                    :longitude => lon.toDouble(),
                    :format => :degrees
                });
            }
        } catch (e) { }

        return null;
    }

    function saveLocation(loc) {
        try {
            var deg = loc.toDegrees();
            if (deg != null && deg.size() == 2 && (deg[0] != 0.0 || deg[1] != 0.0)) {
                Storage.setValue("LastLocationLat", deg[0].toFloat());
                Storage.setValue("LastLocationLng", deg[1].toFloat());
            }
        } catch (e) { }
    }

    function updateWeather() {
        if (!(Toybox has :Weather)) { return; }
        try {
            var cond = Weather.getCurrentConditions();
            if (cond == null) { return; }

            if (cond.temperature != null) {
                var temp = cond.temperature;
                var settings = Sys.getDeviceSettings();
                if (settings.temperatureUnits == Sys.UNIT_STATUTE) {
                    temp = (temp * 9.0 / 5.0) + 32.0;
                }
                var tInt = Math.round(temp).toNumber();
                mTempStr = (tInt > 0 ? "+" : "") + tInt.format("%d") + "°";
            }

            if (cond.observationLocationName != null) {
                mLocationName = cond.observationLocationName;
            }

            if (cond.windSpeed != null) {
                mWindSpeedMs = cond.windSpeed.toFloat();
            }

            if (cond.relativeHumidity != null) {
                mHumidity = cond.relativeHumidity.toNumber();
            }

            if (cond.condition != null) {
                mWeatherCategory = mapWeatherCondition(cond.condition);
            }
        } catch (e) { }
    }

    function mapWeatherCondition(c) {
        // 0=Clear, 1=Partly Cloudy, 2=Cloudy/Fog, 3=Rain, 4=Storm, 5=Snow/Ice
        if (c == Weather.CONDITION_CLEAR || c == Weather.CONDITION_FAIR || c == Weather.CONDITION_MOSTLY_CLEAR) {
            return 0;
        } else if (c == Weather.CONDITION_PARTLY_CLOUDY || c == Weather.CONDITION_PARTLY_CLEAR || c == Weather.CONDITION_THIN_CLOUDS) {
            return 1;
        } else if (c == Weather.CONDITION_CLOUDY || c == Weather.CONDITION_MOSTLY_CLOUDY || c == Weather.CONDITION_FOG || c == Weather.CONDITION_HAZY || c == Weather.CONDITION_MIST || c == Weather.CONDITION_WINDY) {
            return 2;
        } else if (c == Weather.CONDITION_THUNDERSTORMS || c == Weather.CONDITION_SCATTERED_THUNDERSTORMS || c == Weather.CONDITION_CHANCE_OF_THUNDERSTORMS || c == Weather.CONDITION_TORNADO || c == Weather.CONDITION_SQUALL) {
            return 4;
        } else if (c == Weather.CONDITION_SNOW || c == Weather.CONDITION_LIGHT_SNOW || c == Weather.CONDITION_HEAVY_SNOW || c == Weather.CONDITION_SLEET || c == Weather.CONDITION_ICE || c == Weather.CONDITION_WINTRY_MIX || c == Weather.CONDITION_HAIL || c == Weather.CONDITION_FLURRIES || c == Weather.CONDITION_FREEZING_RAIN) {
            return 5;
        }
        return 3; // Rain / Showers / Drizzle
    }

    function updateSun() {
        var loc = getLastLocation();
        if (loc == null) { return; }

        if ((Toybox has :Weather) && (Weather has :getSunrise) && (Weather has :getSunset)) {
            try {
                var now = Time.now();
                var sr = Weather.getSunrise(loc, now);
                var ss = Weather.getSunset(loc, now);
                if (sr != null && ss != null) {
                    mSunriseEpoch = sr.value();
                    mSunsetEpoch = ss.value();
                    mSunriseStr = formatMoment(sr);
                    mSunsetStr = formatMoment(ss);
                    return;
                }
            } catch (e) { }
        }

        computeSunFallback(loc);
    }

    // Simplified NOAA solar equation fallback (offline, accurate to ~2 minutes)
    function computeSunFallback(loc) {
        try {
            var deg = loc.toDegrees();
            if (deg == null || deg.size() < 2) { return; }
            var lat = deg[0].toDouble();
            var lon = deg[1].toDouble();

            var now = Time.now();
            var utc = Gregorian.utcInfo(now, Time.FORMAT_SHORT);
            var n1 = Math.floor(275.0 * utc.month / 9.0);
            var n2 = Math.floor((utc.month + 9.0) / 12.0);
            var n3 = (1.0 + Math.floor((utc.year - 4.0 * Math.floor(utc.year / 4.0) + 2.0) / 3.0));
            var dayOfYear = n1 - (n2 * n3) + utc.day - 30.0;

            var rad = Math.PI / 180.0;
            var gamma = 2.0 * Math.PI / 365.0 * (dayOfYear - 1.0);
            var eqTime = 229.18 * (0.000075 + 0.001868 * Math.cos(gamma) - 0.032077 * Math.sin(gamma)
                - 0.014615 * Math.cos(2.0 * gamma) - 0.040849 * Math.sin(2.0 * gamma));
            var decl = 0.006918 - 0.399912 * Math.cos(gamma) + 0.070257 * Math.sin(gamma)
                - 0.006758 * Math.cos(2.0 * gamma) + 0.000907 * Math.sin(2.0 * gamma)
                - 0.002697 * Math.cos(3.0 * gamma) + 0.00148 * Math.sin(3.0 * gamma);

            var latRad = lat * rad;
            var cosHa = (Math.cos(90.833 * rad) / (Math.cos(latRad) * Math.cos(decl))) - (Math.tan(latRad) * Math.tan(decl));
            if (cosHa < -1.0 || cosHa > 1.0) { return; }
            var haDeg = Math.acos(cosHa) / rad;

            var clockTime = Sys.getClockTime();
            var tzOffsetMin = clockTime.timeZoneOffset / 60.0;
            var sunriseMin = normalizeMinutes(720.0 - 4.0 * (lon + haDeg) - eqTime + tzOffsetMin);
            var sunsetMin = normalizeMinutes(720.0 - 4.0 * (lon - haDeg) - eqTime + tzOffsetMin);

            mSunriseStr = formatMinutesOfDay(sunriseMin);
            mSunsetStr = formatMinutesOfDay(sunsetMin);

            // Compute approximate local midnight epoch for countdown mode
            var localSecOfDay = (clockTime.hour * 3600) + (clockTime.min * 60) + clockTime.sec;
            var midnightEpoch = now.value() - localSecOfDay;
            mSunriseEpoch = midnightEpoch + (sunriseMin * 60);
            mSunsetEpoch = midnightEpoch + (sunsetMin * 60);
        } catch (e) { }
    }

    function normalizeMinutes(totalMin) {
        var m = Math.round(totalMin).toNumber();
        while (m < 0) { m += 1440; }
        while (m >= 1440) { m -= 1440; }
        return m;
    }

    function formatMinutesOfDay(m) {
        return (m / 60).format("%02d") + ":" + (m % 60).format("%02d");
    }

    function formatMoment(moment) {
        var info = Gregorian.info(moment, Time.FORMAT_SHORT);
        return info.hour.format("%02d") + ":" + info.min.format("%02d");
    }

    // Returns {:isSunrise => Boolean, :text => String} for next sun event countdown
    function getNextSunCountdown(isUkr) {
        if (mSunriseEpoch == null || mSunsetEpoch == null) {
            return { :isSunrise => true, :text => "--:--" };
        }
        var nowSec = Time.now().value();
        var isSunrise = false;
        var diffSec = 0;

        if (nowSec < mSunriseEpoch) {
            isSunrise = true;
            diffSec = mSunriseEpoch - nowSec;
        } else if (nowSec < mSunsetEpoch) {
            isSunrise = false;
            diffSec = mSunsetEpoch - nowSec;
        } else {
            // After sunset -> next sunrise (approx +24h)
            isSunrise = true;
            diffSec = (mSunriseEpoch + 86400) - nowSec;
        }

        if (diffSec < 0) { diffSec = 0; }
        var totalMin = (diffSec + 30) / 60;
        var hrs = totalMin / 60;
        var mins = totalMin % 60;
        var hUnit = isUkr ? "г " : "h ";
        var mUnit = isUkr ? "хв" : "m";
        var txt = (hrs > 0) ? (hrs.format("%d") + hUnit + mins.format("%02d") + mUnit) : (mins.format("%d") + mUnit);

        return { :isSunrise => isSunrise, :text => txt };
    }

    function updatePressure() {
        var newestPa = null;
        var oldestPa = null;

        if ((Toybox has :SensorHistory) && (SensorHistory has :getPressureHistory)) {
            try {
                var dur = new Time.Duration(10800); // 3 hours
                var iter = SensorHistory.getPressureHistory({
                    :period => dur,
                    :order => SensorHistory.ORDER_NEWEST_FIRST
                });
                if (iter != null) {
                    var sample = iter.next();
                    while (sample != null) {
                        if (sample.data != null) {
                            if (newestPa == null) { newestPa = sample.data.toFloat(); }
                            oldestPa = sample.data.toFloat();
                        }
                        sample = iter.next();
                    }
                }
            } catch (e) { }
        }

        try {
            var actInfo = Activity.getActivityInfo();
            if (actInfo != null) {
                if (newestPa == null && actInfo.ambientPressure != null) {
                    newestPa = actInfo.ambientPressure.toFloat();
                }
                if ((actInfo has :meanSeaLevelPressure) && actInfo.meanSeaLevelPressure != null) {
                    mSeaLevelHPa = actInfo.meanSeaLevelPressure.toFloat() / 100.0;
                }
            }
        } catch (e) { }

        if (newestPa != null) {
            mAmbientHPa = newestPa / 100.0;
            mStormAlert = false;
            if (oldestPa != null) {
                var diffHPa = (newestPa - oldestPa) / 100.0;
                if (diffHPa <= -2.0) {
                    mPressureTrend = -2;
                    mStormAlert = true;
                } else if (diffHPa < -0.5) {
                    mPressureTrend = -1;
                } else if (diffHPa > 0.5) {
                    mPressureTrend = 1;
                } else {
                    mPressureTrend = 0;
                }
            } else {
                mPressureTrend = 0;
            }
        }
    }

    function getPressureString(unit, pressureType) {
        var hPa = (pressureType == 1 && mSeaLevelHPa != null) ? mSeaLevelHPa : mAmbientHPa;
        if (hPa == null) { return "---"; }
        if (unit == 1) {
            return Math.round(hPa).toNumber().format("%d");
        }
        return Math.round(hPa * 0.750062).toNumber().format("%d");
    }

    function updateSlowSensors() {
        // Body Battery
        if ((Toybox has :SensorHistory) && (SensorHistory has :getBodyBatteryHistory)) {
            try {
                var iter = SensorHistory.getBodyBatteryHistory({ :period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST });
                if (iter != null) {
                    var sample = iter.next();
                    if (sample != null && sample.data != null) {
                        mBodyBattery = sample.data.toNumber();
                    }
                }
            } catch (e) { }
        }

        // Stress
        if ((Toybox has :SensorHistory) && (SensorHistory has :getStressHistory)) {
            try {
                var iter = SensorHistory.getStressHistory({ :period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST });
                if (iter != null) {
                    var sample = iter.next();
                    if (sample != null && sample.data != null) {
                        mStress = sample.data.toNumber();
                    }
                }
            } catch (e) { }
        }

        // Altitude
        var gotAlt = false;
        try {
            var actInfo = Activity.getActivityInfo();
            if (actInfo != null && actInfo.altitude != null) {
                mAltitudeM = actInfo.altitude.toFloat();
                gotAlt = true;
            }
        } catch (e) { }

        if (!gotAlt && (Toybox has :SensorHistory) && (SensorHistory has :getElevationHistory)) {
            try {
                var iter = SensorHistory.getElevationHistory({ :period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST });
                if (iter != null) {
                    var sample = iter.next();
                    if (sample != null && sample.data != null) {
                        mAltitudeM = sample.data.toFloat();
                    }
                }
            } catch (e) { }
        }
    }

    function getHeartRate() {
        try {
            var actInfo = Activity.getActivityInfo();
            if (actInfo != null && actInfo.currentHeartRate != null) {
                return actInfo.currentHeartRate;
            }
        } catch (e) { }

        if ((Toybox has :SensorHistory) && (SensorHistory has :getHeartRateHistory)) {
            try {
                var iter = SensorHistory.getHeartRateHistory({ :period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST });
                if (iter != null) {
                    var sample = iter.next();
                    if (sample != null && sample.data != null && sample.data != 255) {
                        return sample.data.toNumber();
                    }
                }
            } catch (e) { }
        }
        return null;
    }

    function getProgressRatio(barType) {
        var current = 0.0;
        var goal = 1.0;

        if (barType == 1) {
            var info = ActivityMonitor.getInfo();
            if (info != null && info.steps != null) {
                current = info.steps.toFloat();
                goal = (info.stepGoal != null && info.stepGoal > 0) ? info.stepGoal.toFloat() : 10000.0;
            }
        } else if (barType == 2) {
            current = Sys.getSystemStats().battery.toFloat();
            goal = 100.0;
        } else if (barType == 3) {
            var info = ActivityMonitor.getInfo();
            if (info != null && info.calories != null) {
                current = info.calories.toFloat();
                goal = 2000.0;
            }
        } else if (barType == 4) {
            var info = ActivityMonitor.getInfo();
            if (info != null && info.activeMinutesWeek != null && info.activeMinutesWeek.total != null) {
                current = info.activeMinutesWeek.total.toFloat();
                goal = (info.activeMinutesWeekGoal != null && info.activeMinutesWeekGoal > 0)
                    ? info.activeMinutesWeekGoal.toFloat() : 150.0;
            }
        } else if (barType == 5) {
            if (mBodyBattery != null) {
                current = mBodyBattery.toFloat();
                goal = 100.0;
            }
        }

        if (goal <= 0.0) { return 0.0; }
        var ratio = current / goal;
        if (ratio < 0.0) { ratio = 0.0; }
        if (ratio > 1.0) { ratio = 1.0; }
        return ratio;
    }

    function getSteps() {
        var info = ActivityMonitor.getInfo();
        return (info != null && info.steps != null) ? info.steps : 0;
    }

    function getCalories() {
        var info = ActivityMonitor.getInfo();
        return (info != null && info.calories != null) ? info.calories : 0;
    }

    function getFloors() {
        var info = ActivityMonitor.getInfo();
        if (info != null && (info has :floorsClimbed) && info.floorsClimbed != null) {
            return info.floorsClimbed;
        }
        return 0;
    }

    function getDistanceString() {
        var info = ActivityMonitor.getInfo();
        if (info == null || info.distance == null) { return "0.0"; }
        var cm = info.distance.toFloat();
        if (Sys.getDeviceSettings().distanceUnits == Sys.UNIT_STATUTE) {
            return (cm / 160934.4).format("%.1f") + "m";
        }
        return (cm / 100000.0).format("%.1f") + "k";
    }

    function getAltitudeString() {
        if (mAltitudeM == null) { return "--"; }
        var settings = Sys.getDeviceSettings();
        if ((settings has :elevationUnits) && settings.elevationUnits == Sys.UNIT_STATUTE) {
            return Math.round(mAltitudeM * 3.28084).toNumber().format("%d") + "f";
        }
        return Math.round(mAltitudeM).toNumber().format("%d") + "m";
    }

    function getWindString() {
        if (mWindSpeedMs == null) { return "--"; }
        if (Sys.getDeviceSettings().distanceUnits == Sys.UNIT_STATUTE) {
            return Math.round(mWindSpeedMs * 2.23694).toNumber().format("%d") + "mph";
        }
        return Math.round(mWindSpeedMs).toNumber().format("%d") + "m/s";
    }

    function getHumidityString() {
        if (mHumidity == null) { return "--%"; }
        return mHumidity.format("%d") + "%";
    }

    function getUtcTimeString() {
        var utc = Gregorian.utcInfo(Time.now(), Time.FORMAT_SHORT);
        return utc.hour.format("%02d") + ":" + utc.min.format("%02d");
    }
}
