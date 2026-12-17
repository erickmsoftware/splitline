import Toybox.Activity;
import Toybox.ActivityRecording;
import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Application.Storage;
import Toybox.Attention;
import Toybox.Communications;
import Toybox.FitContributor;
import Toybox.Lang;
import Toybox.Position;
import Toybox.Sensor;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.UserProfile;
import Toybox.WatchUi;

enum SegmentCategory {
    CAT_RUN = 0,
    CAT_ROXZONE = 1,
    CAT_STATION = 2,
    CAT_RECOVERY = 3
}

class StagePlanItem {
    public var code as String;
    public var title as String;
    public var spec as String;
    public var category as Number;
    public var targetSec as Number;

    function initialize(c as String, t as String, s as String, cat as Number, tgt as Number) {
        code = c;
        title = t;
        spec = s;
        category = cat;
        targetSec = tgt;
    }
}

class SplitRecord {
    public var code as String;
    public var title as String;
    public var actualSec as Number;
    public var targetSec as Number;
    public var deltaSec as Number;
    public var category as Number;
    public var avgHr as Number;

    function initialize(c as String, t as String, actual as Number, tgt as Number, cat as Number, hr as Number) {
        code = c;
        title = t;
        actualSec = actual;
        targetSec = tgt;
        deltaSec = actual - tgt;
        category = cat;
        avgHr = hr;
    }
}

class RaceModel {
    private const KEY_SYNCED_PLAN = "splitline_synced_plan_v1";
    private const KEY_COACH_ENABLED = "splitline_coach_enabled_v1";
    private const KEY_USE_METRIC = "splitline_use_metric_v1";

    public var formatIndex as Number = 0; // 0 = Full, 1 = Half, 2 = Doubles, 3 = Brick 4x1
    public var divisionIndex as Number = 0; // 0 = Open M, 1 = Open W, 2 = Pro M, 3 = Pro W, 4 = Doubles
    public var goalSeconds as Number = 4380;
    public var roxAlertSeconds as Number = 25;
    public var hasSyncedPlan as Boolean = false;
    public var syncedDivisionCode as String = "";
    public var syncedCategory as String = "";
    public var syncMode as String = "race"; // "race", "workout", "ghost"
    public var syncLabel as String = "";
    private var _pendingSyncedRaw as Object? = null;
    public var coachEnabled as Boolean = true;
    public var useMetric as Boolean = true;

    public var coachBannerTitle as String = "";
    public var coachBannerSub as String = "";
    public var coachBannerColor as Number = 0x38BDF8;
    public var coachBannerUntilMs as Number = 0;

    public var stages as Array<StagePlanItem> = [];
    public var splits as Array<SplitRecord> = [];

    public var isRunning as Boolean = false;
    public var isPaused as Boolean = false;
    public var currentStageIdx as Number = 0;

    public var stageStartElapsedMs as Number = 0;
    public var pausedAccStageMs as Number = 0;
    public var resumeTickMs as Number = 0;
    public var totalBeforeStageMs as Number = 0;

    public var liveHeartRate as Number = 0;
    public var liveSpeedMps as Float = 0.0f;
    public var totalDistanceMeters as Float = 0.0f;
    public var stageStartDistanceMeters as Float = 0.0f;
    public var hrZones as Array<Number> = [115, 134, 152, 168, 180, 192];
    public var syncedZ5Bpm as Number = 0;

    private var _stageHrSum as Number = 0;
    private var _stageHrCount as Number = 0;
    public var run1PaceSecPerKm as Number = 0;
    public var totalRoxzoneSeconds as Number = 0;
    public var latestDriftSecPerKm as Number = 0;
    private var _roxAlertFired as Boolean = false;
    private var _stageOverTargetAlertFired as Boolean = false;
    private var _stageHalfAlertFired as Boolean = false;
    private var _stageHrRedlineFired as Boolean = false;

    public var lastFinishTotalSec as Number = 0;
    public var lastFinishDeltaSec as Number = 0;
    public var lastFinishRunSec as Number = 0;
    public var lastFinishStationSec as Number = 0;
    public var lastFinishRoxSec as Number = 0;
    public var lastFinishAvgHr as Number = 0;
    public var lastFinishDriftSec as Number = 0;
    public var lastFinishStageCount as Number = 0;

    private var _session as ActivityRecording.Session?;
    private var _fitSegField as FitContributor.Field?;
    private var _fitRoxField as FitContributor.Field?;
    private var _fitDriftField as FitContributor.Field?;
    private var _uiTimer as Timer.Timer?;

    function initialize() {
        loadUserHrZones();
        reloadFromProperties();
        loadSavedPlanIfPresent();
        var savedCoach = Storage.getValue(KEY_COACH_ENABLED);
        if (savedCoach instanceof Boolean) {
            coachEnabled = savedCoach as Boolean;
        }
        var savedMetric = Storage.getValue(KEY_USE_METRIC);
        if (savedMetric instanceof Boolean) {
            useMetric = savedMetric as Boolean;
            if (!hasSyncedPlan) {
                rebuildDefaultStages();
            }
        }
    }

    public function toggleUnits() as Void {
        useMetric = !useMetric;
        Storage.setValue(KEY_USE_METRIC, useMetric);
        if (!hasSyncedPlan) {
            rebuildDefaultStages();
        } else {
            refreshSyncedStageSpecs();
        }
        vibrateClick();
        WatchUi.requestUpdate();
    }

    private function refreshSyncedStageSpecs() as Void {
        for (var i = 0; i < stages.size(); i++) {
            var st = stages[i];
            if (st.category == CAT_RUN) {
                if (st.spec.equals("1000m") || st.spec.equals("0.62mi")) {
                    st.spec = useMetric ? "1000m" : "0.62mi";
                }
            } else if (st.code.equals("SK") || st.code.equals("RW")) {
                if (st.spec.equals("1000m") || st.spec.equals("0.62mi")) {
                    st.spec = useMetric ? "1000m" : "0.62mi";
                }
            } else if (st.code.equals("BJ")) {
                if (st.spec.equals("80m") || st.spec.equals("87yd")) {
                    st.spec = useMetric ? "80m" : "87yd";
                }
            } else if (st.code.equals("SP")) {
                st.spec = getSledPushSpec();
            } else if (st.code.equals("SL")) {
                st.spec = getSledPullSpec();
            } else if (st.code.equals("FC")) {
                st.spec = getFarmersSpec();
            } else if (st.code.equals("SB")) {
                st.spec = getLungesSpec();
            } else if (st.code.equals("WB")) {
                st.spec = getWallBallsSpec();
            }
        }
    }

    public function notifySyncReceived() as Void {
        vibrateClick();
    }

    public function toggleCoach() as Void {
        coachEnabled = !coachEnabled;
        Storage.setValue(KEY_COACH_ENABLED, coachEnabled);
        if (!coachEnabled) {
            coachBannerUntilMs = 0;
        }
        vibrateClick();
        WatchUi.requestUpdate();
    }

    private function showCoachBanner(title as String, sub as String, color as Number, durationMs as Number) as Void {
        if (!coachEnabled) {
            return;
        }
        coachBannerTitle = title;
        coachBannerSub = sub;
        coachBannerColor = color;
        coachBannerUntilMs = System.getTimer() + durationMs;
    }

    public function hasActiveCoachBanner() as Boolean {
        return coachEnabled && coachBannerUntilMs > 0 && System.getTimer() < coachBannerUntilMs;
    }

    private function loadUserHrZones() as Void {
        var zones = UserProfile.getHeartRateZones(UserProfile.HR_ZONE_SPORT_RUNNING);
        if (zones != null && zones.size() >= 6) {
            hrZones = zones;
        }
    }

    public function reloadFromProperties() as Void {
        var gm = Properties.getValue("goalMinutes");
        if (gm instanceof Number) {
            goalSeconds = gm * 60;
        }
        var dv = Properties.getValue("divisionIndex");
        if (dv instanceof Number) {
            divisionIndex = dv;
        }
        var fm = Properties.getValue("formatIndex");
        if (fm instanceof Number) {
            formatIndex = fm;
        }
        var rx = Properties.getValue("roxAlertSeconds");
        if (rx instanceof Number) {
            roxAlertSeconds = rx;
        }
        rebuildDefaultStages();
    }

    private function loadSavedPlanIfPresent() as Void {
        var stored = Storage.getValue(KEY_SYNCED_PLAN);
        if (stored instanceof Dictionary) {
            applySyncedPlan(stored);
        }
    }

    public function applySyncedPlan(raw as Object) as Void {
        if (!(raw instanceof Dictionary)) {
            return;
        }
        var dict = raw as Dictionary<Application.Storage.KeyType, Application.Storage.ValueType>;
        Storage.setValue(KEY_SYNCED_PLAN, dict);
        if (isRunning) {
            _pendingSyncedRaw = raw;
            return;
        }
        _pendingSyncedRaw = null;
        var goalVal = dict["goal"];
        if (goalVal instanceof Number) {
            goalSeconds = goalVal as Number;
        }
        var metricVal = dict["metric"];
        if (metricVal instanceof Boolean) {
            useMetric = metricVal as Boolean;
            Storage.setValue(KEY_USE_METRIC, useMetric);
        }
        var roxVal = dict["rox"];
        if (roxVal instanceof Number) {
            var rx = roxVal as Number;
            if (rx >= 10 && rx <= 90) {
                roxAlertSeconds = rx;
            }
        }
        var coachVal = dict["coach"];
        if (coachVal instanceof Boolean) {
            coachEnabled = coachVal as Boolean;
            Storage.setValue(KEY_COACH_ENABLED, coachEnabled);
        }
        var divVal = dict["div"];
        if (divVal instanceof String) {
            var ds = divVal as String;
            syncedDivisionCode = ds;
            if (ds.equals("OPEN M")) { divisionIndex = 0; }
            else if (ds.equals("OPEN W")) { divisionIndex = 1; }
            else if (ds.equals("PRO M")) { divisionIndex = 2; }
            else if (ds.equals("PRO W")) { divisionIndex = 3; }
            else if (ds.find("DBL") == 0 || ds.equals("RELAY") || ds.equals("DOUBLES")) { divisionIndex = 4; }
        }
        var catVal = dict["cat"];
        syncedCategory = (catVal instanceof String) ? (catVal as String) : "";
        var fmtVal = dict["fmt"];
        if (fmtVal instanceof String) {
            var fs = fmtVal as String;
            if (fs.equals("fullRace")) { formatIndex = 0; }
            else if (fs.equals("halfSim")) { formatIndex = 1; }
            else if (fs.equals("doubles")) { formatIndex = 2; }
            else if (fs.equals("compromisedIntervals")) { formatIndex = 3; }
        }
        var z5Val = dict["z5"];
        if (z5Val instanceof Number) {
            var z5Num = z5Val as Number;
            if (z5Num >= 110 && z5Num <= 220) {
                syncedZ5Bpm = z5Num;
            }
        }
        var modeVal = dict["mode"];
        syncMode = (modeVal instanceof String) ? (modeVal as String) : "race";
        var labelVal = dict["label"];
        syncLabel = (labelVal instanceof String) ? (labelVal as String) : "";
        var segs = dict["segs"];
        if (segs instanceof Array && segs.size() > 0) {
            var parsed = [] as Array<StagePlanItem>;
            for (var i = 0; i < segs.size(); i++) {
                var item = segs[i];
                if (item instanceof Dictionary) {
                    var c = item["c"] instanceof String ? (item["c"] as String) : "STG";
                    var n = item["n"] instanceof String ? (item["n"] as String) : c;
                    var s = item["s"] instanceof String ? (item["s"] as String) : "";
                    var t = item["t"] instanceof Number ? (item["t"] as Number) : 180;
                    var cat = CAT_STATION;
                    if (c.find("R") == 0 && !c.equals("RW") && c.find("RC") != 0) {
                        cat = CAT_RUN;
                    } else if (c.find("RC") == 0) {
                        cat = CAT_RECOVERY;
                    } else if (c.find("TZ") == 0) {
                        cat = CAT_ROXZONE;
                    }
                    parsed.add(new StagePlanItem(c, n, s, cat, t));
                }
            }
            if (parsed.size() > 0) {
                stages = parsed;
                hasSyncedPlan = true;
                return;
            }
        }
        rebuildDefaultStages();
    }

    public function nextFormat() as Void {
        formatIndex = (formatIndex + 1) % 4;
        hasSyncedPlan = false;
        syncMode = "race";
        syncLabel = "";
        rebuildDefaultStages();
    }

    public function prevFormat() as Void {
        formatIndex = (formatIndex + 3) % 4;
        hasSyncedPlan = false;
        syncMode = "race";
        syncLabel = "";
        rebuildDefaultStages();
    }

    public function cycleFormat() as Void {
        nextFormat();
    }

    public function setFormatIndex(idx as Number) as Void {
        if (idx >= 0 && idx <= 3) {
            formatIndex = idx;
            hasSyncedPlan = false;
            syncMode = "race";
            syncLabel = "";
            rebuildDefaultStages();
        }
    }

    public function setDivisionIndex(idx as Number) as Void {
        if (idx >= 0 && idx <= 4) {
            divisionIndex = idx;
            hasSyncedPlan = false;
            syncMode = "race";
            syncLabel = "";
            rebuildDefaultStages();
        }
    }

    public function adjustGoalMinutes(deltaMin as Number) as Void {
        var nextSec = goalSeconds + (deltaMin * 60);
        if (nextSec < 2700) { nextSec = 2700; }
        if (nextSec > 9000) { nextSec = 9000; }
        goalSeconds = nextSec;
        hasSyncedPlan = false;
        syncMode = "race";
        syncLabel = "";
        rebuildDefaultStages();
    }

    public function isGhostMode() as Boolean {
        return hasSyncedPlan && syncMode.equals("ghost");
    }

    public function isWorkoutMode() as Boolean {
        return hasSyncedPlan && syncMode.equals("workout");
    }

    public function cycleRoxAlert() as Void {
        if (roxAlertSeconds < 25) {
            roxAlertSeconds = 30;
        } else if (roxAlertSeconds < 40) {
            roxAlertSeconds = 45;
        } else {
            roxAlertSeconds = 20;
        }
    }

    public function getFormatLabel() as String {
        if (isGhostMode()) {
            return "GHOST PR";
        }
        if (isWorkoutMode() && syncLabel.length() > 0) {
            return syncLabel.toUpper();
        }
        if (formatIndex == 1) { return "HALF SIM"; }
        if (formatIndex == 2) { return "DOUBLES"; }
        if (formatIndex == 3) { return "BRICK 4x1"; }
        return "FULL RACE";
    }

    public function getDivisionLabel() as String {
        if (hasSyncedPlan && syncedDivisionCode.length() > 0) {
            return syncedDivisionCode;
        }
        if (divisionIndex == 1) { return "OPEN W"; }
        if (divisionIndex == 2) { return "PRO M"; }
        if (divisionIndex == 3) { return "PRO W"; }
        if (divisionIndex == 4) { return "DBL MX"; }
        return "OPEN M";
    }

    public function getEffectiveGoalSeconds() as Number {
        if (hasSyncedPlan) {
            return goalSeconds;
        }
        if (formatIndex == 1) {
            return (goalSeconds * 0.50).toNumber();
        } else if (formatIndex == 2) {
            return (goalSeconds * 0.91).toNumber();
        } else if (formatIndex == 3) {
            return (goalSeconds * 0.43).toNumber();
        }
        return goalSeconds;
    }

    public function rebuildDefaultStages() as Void {
        stages = [];
        syncedDivisionCode = "";
        syncedCategory = "";
        var effectiveGoal = getEffectiveGoalSeconds();

        var stationNames = [
            "SkiErg", "Sled Push", "Sled Pull", "Burpee BJ",
            "Row", "Farmers", "Lunges", "Wall Balls"
        ] as Array<String>;
        var stationCodes = ["SK", "SP", "SL", "BJ", "RW", "FC", "SB", "WB"] as Array<String>;
        var runSpec = useMetric ? "1000m" : "0.62mi";
        var stationSpecs = [
            useMetric ? "1000m" : "0.62mi", getSledPushSpec(), getSledPullSpec(), useMetric ? "80m" : "87yd",
            useMetric ? "1000m" : "0.62mi", getFarmersSpec(), getLungesSpec(), getWallBallsSpec()
        ] as Array<String>;

        var count = (formatIndex == 1 || formatIndex == 3) ? 4 : 8;
        var roxSec = 18;
        var active = effectiveGoal - (count * roxSec);
        if (active < count * 120) { active = count * 120; }

        var runBudget = (active * 0.53).toNumber();
        var stBudget = active - runBudget;
        var avgRun = runBudget / count;
        var avgSt = stBudget / count;

        if (formatIndex == 3) {
            // Compromised 4x1: Station -> Roxzone -> 1km Run
            var brickStations = [1, 3, 5, 6] as Array<Number>;
            for (var b = 0; b < 4; b++) {
                var stIdxB = brickStations[b];
                var runNumB = b + 1;
                var runTargetB = avgRun + (b * 5);
                if (runTargetB < 150) { runTargetB = 150; }
                stages.add(new StagePlanItem(stationCodes[stIdxB], stationNames[stIdxB], stationSpecs[stIdxB], CAT_STATION, avgSt));
                stages.add(new StagePlanItem("TZ" + runNumB.toString(), "Roxzone", "Transition", CAT_ROXZONE, roxSec));
                stages.add(new StagePlanItem("R" + runNumB.toString(), "Run " + runNumB.toString(), runSpec, CAT_RUN, runTargetB));
            }
            return;
        }

        for (var i = 0; i < count; i++) {
            var stIdx = i;
            if (formatIndex == 1) {
                if (i == 1) { stIdx = 1; }
                else if (i == 2) { stIdx = 4; }
                else if (i == 3) { stIdx = 7; }
            }
            var runNum = i + 1;
            var driftAdd = (i * 4) - 12; // Progressive compromised run pacing
            var runTarget = avgRun + driftAdd;
            if (runTarget < 150) { runTarget = 150; }

            stages.add(new StagePlanItem("R" + runNum.toString(), "Run " + runNum.toString(), runSpec, CAT_RUN, runTarget));
            stages.add(new StagePlanItem("TZ" + runNum.toString(), "Roxzone", "Transition", CAT_ROXZONE, roxSec));
            stages.add(new StagePlanItem(stationCodes[stIdx], stationNames[stIdx], stationSpecs[stIdx], CAT_STATION, avgSt));
        }
    }

    private function getSledPushSpec() as String {
        if (divisionIndex == 2) { return useMetric ? "50m · 202kg" : "50m · 445lb"; }
        if (divisionIndex == 1) { return useMetric ? "50m · 102kg" : "50m · 225lb"; }
        return useMetric ? "50m · 152kg" : "50m · 335lb";
    }

    private function getSledPullSpec() as String {
        if (divisionIndex == 2) { return useMetric ? "50m · 153kg" : "50m · 337lb"; }
        if (divisionIndex == 1) { return useMetric ? "50m · 78kg" : "50m · 172lb"; }
        return useMetric ? "50m · 103kg" : "50m · 227lb";
    }

    private function getFarmersSpec() as String {
        if (divisionIndex == 2) { return useMetric ? "200m · 2x32kg" : "200m · 2x70lb"; }
        if (divisionIndex == 1) { return useMetric ? "200m · 2x16kg" : "200m · 2x35lb"; }
        return useMetric ? "200m · 2x24kg" : "200m · 2x53lb";
    }

    private function getLungesSpec() as String {
        if (divisionIndex == 2) { return useMetric ? "100m · 30kg" : "100m · 66lb"; }
        if (divisionIndex == 1) { return useMetric ? "100m · 10kg" : "100m · 22lb"; }
        return useMetric ? "100m · 20kg" : "100m · 44lb";
    }

    private function getWallBallsSpec() as String {
        if (divisionIndex == 2) { return useMetric ? "100 · 9kg" : "100 · 20lb"; }
        if (divisionIndex == 1) { return useMetric ? "75 · 4kg" : "75 · 9lb"; }
        return useMetric ? "100 · 6kg" : "100 · 13lb";
    }

    // MARK: - Live Session Lifecycle

    public function startRace() as Void {
        if (stages.size() == 0) {
            rebuildDefaultStages();
        }
        splits = [];
        currentStageIdx = 0;
        isRunning = true;
        isPaused = false;
        pausedAccStageMs = 0;
        totalBeforeStageMs = 0;
        run1PaceSecPerKm = 0;
        totalRoxzoneSeconds = 0;
        latestDriftSecPerKm = 0;
        _stageHrSum = 0;
        _stageHrCount = 0;
        _roxAlertFired = false;
        _stageOverTargetAlertFired = false;
        _stageHalfAlertFired = false;
        _stageHrRedlineFired = false;
        coachBannerUntilMs = 0;

        var now = System.getTimer();
        stageStartElapsedMs = now;
        resumeTickMs = now;

        startHardwareSensors();
        startFitSession();

        _uiTimer = new Timer.Timer();
        (_uiTimer as Timer.Timer).start(method(:onUiTick), 250, true);
        vibrateForCategory(CAT_RUN);
        var cur = getCurrentStage();
        var cue = getStageCoachCue(cur);
        showCoachBanner(getShortStageTitle(cur), cue[0], 0x38BDF8, 5000);
    }

    private function startHardwareSensors() as Void {
        Sensor.setEnabledSensors([Sensor.SENSOR_HEARTRATE]);
        Sensor.enableSensorEvents(method(:onSensorEvent));
        Position.enableLocationEvents(Position.LOCATION_CONTINUOUS, method(:onPositionEvent));
    }

    public function cleanupHardware() as Void {
        if (_uiTimer != null) {
            (_uiTimer as Timer.Timer).stop();
            _uiTimer = null;
        }
        Sensor.enableSensorEvents(null);
        Position.enableLocationEvents(Position.LOCATION_DISABLE, null);
    }

    private function startFitSession() as Void {
        if (_session != null) {
            return;
        }
        var s = ActivityRecording.createSession({
            :name => "Splitline Hybrid",
            :sport => Activity.SPORT_TRAINING,
            :subSport => Activity.SUB_SPORT_CARDIO_TRAINING
        });
        _fitSegField = s.createField("splitline_stage", 0, FitContributor.DATA_TYPE_UINT8, {
            :mesgType => FitContributor.MESG_TYPE_RECORD
        });
        _fitRoxField = s.createField("roxzone_total", 1, FitContributor.DATA_TYPE_UINT16, {
            :mesgType => FitContributor.MESG_TYPE_SESSION
        });
        _fitDriftField = s.createField("comp_drift", 2, FitContributor.DATA_TYPE_SINT16, {
            :mesgType => FitContributor.MESG_TYPE_SESSION
        });
        s.start();
        _session = s;
        if (_fitSegField != null) {
            (_fitSegField as FitContributor.Field).setData(1);
        }
    }

    public function onUiTick() as Void {
        if (!isRunning || isPaused) {
            return;
        }
        var cur = getCurrentStage();
        var curSec = getCurrentStageSeconds();
        if (cur.category == CAT_ROXZONE && !_roxAlertFired && curSec >= roxAlertSeconds) {
            _roxAlertFired = true;
            vibrateAlert();
            showCoachBanner("ROXZONE OVER", "Jog in, spot your lane", 0xF5B700, 5000);
        } else if (coachEnabled && !_stageHrRedlineFired && curSec >= 15 && (getCurrentHrZone() >= 5 || (syncedZ5Bpm > 0 && liveHeartRate >= syncedZ5Bpm)) && (cur.category == CAT_ROXZONE || (cur.category == CAT_RUN && currentStageIdx < 15))) {
            _stageHrRedlineFired = true;
            vibrateAlert();
            showCoachBanner("HR REDLINE Z5", useMetric ? "Exhale, ease 5s/km" : "Exhale, ease 8s/mi", 0xFF5722, 5000);
        } else if (coachEnabled && !_stageHalfAlertFired && cur.category != CAT_ROXZONE && cur.category != CAT_RECOVERY && cur.targetSec >= 60 && curSec >= (cur.targetSec / 2)) {
            _stageHalfAlertFired = true;
            vibrateClick();
            var delta = getCumulativeDeltaSeconds();
            if (delta > 15) {
                showCoachBanner("HALFWAY · LIFT", "Tighten turnover now", 0xF5B700, 4500);
            } else if (delta < -15) {
                showCoachBanner("HALFWAY · AHEAD", "Hold smooth form", 0x2EE59D, 4500);
            } else {
                showCoachBanner("HALFWAY · ON PACE", "Steady controlled effort", 0x38BDF8, 4500);
            }
        } else if (cur.category != CAT_ROXZONE && cur.category != CAT_RECOVERY && !_stageOverTargetAlertFired && cur.targetSec > 0 && curSec >= cur.targetSec) {
            _stageOverTargetAlertFired = true;
            vibrateClick();
            showCoachBanner("OVER TARGET", "Keep moving, no stall", 0xFF5722, 4500);
        }
        WatchUi.requestUpdate();
    }

    public function onSensorEvent(info as Sensor.Info) as Void {
        if (info.heartRate != null) {
            var hr = info.heartRate as Number;
            liveHeartRate = hr;
            if (isRunning && !isPaused) {
                _stageHrSum += hr;
                _stageHrCount += 1;
            }
        }
    }

    public function onPositionEvent(info as Position.Info) as Void {
        if (info.speed != null) {
            liveSpeedMps = info.speed as Float;
        }
        var actInfo = Activity.getActivityInfo();
        if (actInfo != null && actInfo.elapsedDistance != null) {
            totalDistanceMeters = actInfo.elapsedDistance as Float;
        }
    }

    public function getCurrentStage() as StagePlanItem {
        if (currentStageIdx < stages.size()) {
            return stages[currentStageIdx];
        }
        return stages[stages.size() - 1];
    }

    public function getNextStage() as StagePlanItem? {
        if (currentStageIdx + 1 < stages.size()) {
            return stages[currentStageIdx + 1];
        }
        return null;
    }

    public function getCurrentStageMs() as Number {
        if (isPaused) {
            return pausedAccStageMs;
        }
        var now = System.getTimer();
        var delta = now - resumeTickMs;
        if (delta < 0) { delta = 0; }
        return pausedAccStageMs + delta;
    }

    public function getCurrentStageSeconds() as Number {
        return getCurrentStageMs() / 1000;
    }

    public function getTotalElapsedSeconds() as Number {
        return (totalBeforeStageMs + getCurrentStageMs()) / 1000;
    }

    public function getCompletedTargetSeconds() as Number {
        var sum = 0;
        for (var i = 0; i < currentStageIdx && i < stages.size(); i++) {
            sum += stages[i].targetSec;
        }
        return sum;
    }

    public function getTargetUpToCurrentSeconds() as Number {
        return getCompletedTargetSeconds() + getCurrentStage().targetSec;
    }

    public function getCumulativeDeltaSeconds() as Number {
        var beforeSec = totalBeforeStageMs / 1000;
        var completedDelta = beforeSec - getCompletedTargetSeconds();
        var cur = getCurrentStage();
        var curSec = getCurrentStageSeconds();
        var overrun = curSec > cur.targetSec ? (curSec - cur.targetSec) : 0;
        return completedDelta + overrun;
    }

    public function getProjectedFinishSeconds() as Number {
        var proj = getEffectiveGoalSeconds() + getCumulativeDeltaSeconds();
        return proj < 60 ? 60 : proj;
    }

    public function getStageCoachCue(stage as StagePlanItem) as Array<String> {
        if (stage.category == CAT_RECOVERY) {
            return ["Easy walk recovery:", "breathe nasal & reset"];
        }
        if (stage.category == CAT_RUN) {
            if (stage.code.equals("R1")) {
                return useMetric ? ["Calm first 400m:", "10s slower than 5K"] : ["Calm first quarter mi:", "10s slower than 5K"];
            }
            return ["Quick light stride,", "settle breath first"];
        }
        if (stage.category == CAT_ROXZONE) {
            return ["Clock keeps rolling:", "jog in, spot your lane"];
        }
        if (stage.code.equals("SK")) {
            return ["Tall hinge at 36 spm,", "save legs for Run 2"];
        }
        if (stage.code.equals("SP")) {
            return ["Lock arms, 45 deg lean,", "never stall mid-lane"];
        }
        if (stage.code.equals("SL")) {
            return ["Stay inside box lines;", "walk low then pull"];
        }
        if (stage.code.equals("BJ")) {
            return ["Step-up each burpee,", "steady medium hops"];
        }
        if (stage.code.equals("RW")) {
            return ["Heels first 26-28 spm;", "wait for 0m to unstrap"];
        }
        if (stage.code.equals("FC")) {
            return ["Pack shoulders down;", "fast turnover steps"];
        }
        if (stage.code.equals("SB")) {
            return ["Kiss rear knee softly;", "keep chest upright"];
        }
        return ["Full depth below knee,", "5s breaks only"];
    }

    public function getLiveCoachLines() as Array<String> {
        var cur = getCurrentStage();
        var curSec = getCurrentStageSeconds();
        var delta = getCumulativeDeltaSeconds();
        var cue = getStageCoachCue(cur);

        if (cur.category == CAT_ROXZONE && curSec >= roxAlertSeconds) {
            return ["ROXZONE BURN", "Jog immediately & spot", "your station lane early"];
        }
        if (getCurrentHrZone() >= 5 && (cur.category == CAT_ROXZONE || (cur.category == CAT_RUN && currentStageIdx < 15))) {
            return ["REDLINE Z5", "Drop shoulders, exhale", useMetric ? "and ease 5s/km now" : "and ease 8s/mi now"];
        }
        if (cur.targetSec > 0 && curSec > cur.targetSec) {
            return ["OVER TARGET", "Keep moving smoothly:", "avoid dead stops"];
        }
        if (cur.category == CAT_RUN && latestDriftSecPerKm > 12) {
            return ["DRIFT " + WatchLayout.formatDrift(latestDriftSecPerKm, useMetric), "Short quick cadence", "200m then settle pace"];
        }
        if (delta > 20) {
            return ["BEHIND PLAN", "Trim transitions and", "hold crisp turnover"];
        }
        if (delta < -20) {
            return ["AHEAD · PROTECT", cue[0], cue[1]];
        }
        return ["ON PACE", cue[0], cue[1]];
    }

    public function getLiveCoachColor() as Number {
        var cur = getCurrentStage();
        var curSec = getCurrentStageSeconds();
        var delta = getCumulativeDeltaSeconds();

        if (cur.category == CAT_ROXZONE && curSec >= roxAlertSeconds) {
            return 0xF5B700;
        }
        if (getCurrentHrZone() >= 5 && (cur.category == CAT_ROXZONE || (cur.category == CAT_RUN && currentStageIdx < 15))) {
            return 0xFF5722;
        }
        if (cur.targetSec > 0 && curSec > cur.targetSec) {
            return 0xFF5722;
        }
        if (cur.category == CAT_RUN && latestDriftSecPerKm > 12) {
            return 0xF5B700;
        }
        if (delta > 20) {
            return 0xF5B700;
        }
        if (delta < -20) {
            return 0x2EE59D;
        }
        return 0x38BDF8;
    }

    public function getStageNoRepTrap(stage as StagePlanItem) as String {
        if (stage.category == CAT_RECOVERY) { return "REC: Walk easy and reset HR"; }
        if (stage.category == CAT_RUN) { return "RUN: Count laps carefully"; }
        if (stage.category == CAT_ROXZONE) { return "ROX: Clock never stops"; }
        if (stage.code.equals("SK")) { return "SK: Wait 0m before drop"; }
        if (stage.code.equals("SP")) { return "SP: Line-to-line full push"; }
        if (stage.code.equals("SL")) { return "SL: Stay inside box lines"; }
        if (stage.code.equals("BJ")) { return "BJ: No step before jump"; }
        if (stage.code.equals("RW")) { return "RW: Wait 0m to unstrap"; }
        if (stage.code.equals("FC")) { return "FC: Keep bells off floor"; }
        if (stage.code.equals("SB")) { return "SB: Back knee kisses floor"; }
        return "WB: Hip below knee + hit";
    }

    public function getShortStageTitle(stage as StagePlanItem) as String {
        if (stage.category == CAT_ROXZONE) {
            if (stage.code.find("RC") == 0) { return "RECOVER"; }
            return "ROXZONE";
        }
        if (hasSyncedPlan && !stage.title.equals("")) {
            return stage.title.toUpper();
        }
        if (stage.code.equals("BJ")) { return "BURPEE BJ"; }
        if (stage.code.equals("FC")) { return "FARMERS"; }
        if (stage.code.equals("SB")) { return "LUNGES"; }
        if (stage.code.equals("WB")) { return "WALL BALLS"; }
        return stage.title.toUpper();
    }

    public function getStationCoachCard(idx as Number) as Array<String> {
        var norm = idx % 8;
        if (norm < 0) { norm += 8; }
        var isWomenOpen = (divisionIndex == 1);
        var isProMen = (divisionIndex == 2);

        if (norm == 0) {
            return ["SKIERG", "1000m · Damper 5-6", "Tall hinge 36-40 spm", "Save 5s/500m for R2", "Wait 0m before exit"];
        }
        if (norm == 1) {
            var spWt = isProMen ? (useMetric ? "202kg" : "445lb") : (isWomenOpen ? (useMetric ? "102kg" : "225lb") : (useMetric ? "152kg" : "335lb"));
            return ["SLED PUSH", "50m (4x12.5m) · " + spWt, "Lock arms, 45 deg", "Rest at turns only", "Front must clear"];
        }
        if (norm == 2) {
            var slWt = isProMen ? (useMetric ? "153kg" : "337lb") : (isWomenOpen ? (useMetric ? "78kg" : "172lb") : (useMetric ? "103kg" : "227lb"));
            return ["SLED PULL", "50m (4x12.5m) · " + slWt, "Walk low, then pull", "Use legs, save grip", "Keep feet in box"];
        }
        if (norm == 3) {
            return ["BURPEE BJ", "80m Chest-to-Floor", "Step-up + 2-ft hop", "Rhythm over big leap", "No step before hop"];
        }
        if (norm == 4) {
            return ["ROWERG", "1000m · Damper 5-6", "Heels 26-28 spm", "Breathe for Run 6", "Wait 0m to unstrap"];
        }
        if (norm == 5) {
            var fcWt = isProMen ? (useMetric ? "2x32kg" : "2x70lb") : (isWomenOpen ? (useMetric ? "2x16kg" : "2x35lb") : (useMetric ? "2x24kg" : "2x53lb"));
            return ["FARMERS", "200m · " + fcWt, "Pack shoulders down", "Plan 1 short 5s rest", "Never toss bells"];
        }
        if (norm == 6) {
            var sbWt = isProMen ? (useMetric ? "30kg" : "66lb") : (isWomenOpen ? (useMetric ? "10kg" : "22lb") : (useMetric ? "20kg" : "44lb"));
            return ["LUNGES", "100m · " + sbWt, "Bag high, tall chest", "1 step per 2 sec", "Back knee touches"];
        }
        var wbSpec = isProMen ? (useMetric ? "100 · 9kg" : "100 · 20lb") : (isWomenOpen ? (useMetric ? "75 · 4kg" : "75 · 9lb") : (useMetric ? "100 · 6kg" : "100 · 13lb"));
        return ["WALL BALLS", wbSpec, "Squat below knee", "5s breaks early", "Depth + target hit"];
    }

    public function getRelevantStationIndex() as Number {
        for (var i = currentStageIdx; i < stages.size(); i++) {
            var st = stages[i];
            if (st.category == CAT_STATION) {
                if (st.code.equals("SK")) { return 0; }
                if (st.code.equals("SP")) { return 1; }
                if (st.code.equals("SL")) { return 2; }
                if (st.code.equals("BJ")) { return 3; }
                if (st.code.equals("RW")) { return 4; }
                if (st.code.equals("FC")) { return 5; }
                if (st.code.equals("SB")) { return 6; }
                if (st.code.equals("WB")) { return 7; }
            }
        }
        return 0;
    }

    public function getPostRaceCoachTakeaway() as String {
        if (lastFinishTotalSec > 0 && (lastFinishRoxSec * 10) > lastFinishTotalSec) {
            return "COACH: JOG ROXZONE TRANSITIONS";
        }
        if (lastFinishDriftSec > 15) {
            return "COACH: EASE RUN 1 BY 5-10S";
        }
        if (lastFinishDeltaSec <= -15) {
            return "COACH: DROP GOAL BY 2 MIN";
        }
        if (lastFinishDeltaSec > 45) {
            return "COACH: TRAIN 4x1KM BRICKS";
        }
        return "COACH: CLEAN EVEN PACING";
    }

    public function getStageDistanceMeters() as Number {
        var d = totalDistanceMeters - stageStartDistanceMeters;
        if (d < 0.0f) { return 0; }
        return d.toNumber();
    }

    public function getCurrentHrZone() as Number {
        if (syncedZ5Bpm > 0 && liveHeartRate >= syncedZ5Bpm) {
            return 5;
        }
        for (var i = 0; i < hrZones.size(); i++) {
            if (liveHeartRate < hrZones[i]) {
                return i == 0 ? 1 : i;
            }
        }
        return 5;
    }

    public function togglePause() as Void {
        var now = System.getTimer();
        if (isPaused) {
            resumeTickMs = now;
            isPaused = false;
            if (_session != null) { (_session as ActivityRecording.Session).start(); }
            vibrateClick();
        } else {
            var delta = now - resumeTickMs;
            if (delta > 0) { pausedAccStageMs += delta; }
            isPaused = true;
            if (_session != null) { (_session as ActivityRecording.Session).stop(); }
            vibrateClick();
        }
        WatchUi.requestUpdate();
    }

    public function advanceStage() as Boolean {
        if (!isRunning) {
            return false;
        }
        var now = System.getTimer();
        var stageMs = getCurrentStageMs();
        var stageSec = stageMs / 1000;
        if (stageSec < 1) { stageSec = 1; }

        var cur = getCurrentStage();
        var avgHr = _stageHrCount > 0 ? (_stageHrSum / _stageHrCount) : liveHeartRate;

        splits.add(new SplitRecord(cur.code, cur.title, stageSec, cur.targetSec, cur.category, avgHr));

        if (cur.category == CAT_ROXZONE) {
            totalRoxzoneSeconds += stageSec;
        } else if (cur.category == CAT_RUN) {
            if (run1PaceSecPerKm == 0) {
                run1PaceSecPerKm = stageSec;
            } else {
                latestDriftSecPerKm = stageSec - run1PaceSecPerKm;
            }
        }

        if (_session != null) {
            (_session as ActivityRecording.Session).addLap();
        }

        totalBeforeStageMs += stageMs;
        pausedAccStageMs = 0;
        resumeTickMs = now;
        stageStartElapsedMs = now;
        stageStartDistanceMeters = totalDistanceMeters;
        _stageHrSum = 0;
        _stageHrCount = 0;
        _roxAlertFired = false;
        _stageOverTargetAlertFired = false;
        _stageHalfAlertFired = false;
        _stageHrRedlineFired = false;
        isPaused = false;

        if (currentStageIdx + 1 < stages.size()) {
            currentStageIdx += 1;
            if (_fitSegField != null) {
                (_fitSegField as FitContributor.Field).setData(currentStageIdx + 1);
            }
            var nextCur = getCurrentStage();
            vibrateForCategory(nextCur.category);
            var nextCue = getStageCoachCue(nextCur);
            showCoachBanner(getShortStageTitle(nextCur), nextCue[0], 0x38BDF8, 5000);
            WatchUi.requestUpdate();
            return true;
        } else {
            finishAndSave();
            return false;
        }
    }

    public function undoLastSplit() as Void {
        var count = splits.size();
        if (count == 0 || currentStageIdx == 0) {
            return;
        }
        var last = splits[count - 1];
        splits = splits.slice(0, count - 1) as Array<SplitRecord>;
        currentStageIdx -= 1;
        if (last.category == CAT_ROXZONE) {
            totalRoxzoneSeconds -= last.actualSec;
            if (totalRoxzoneSeconds < 0) { totalRoxzoneSeconds = 0; }
        }
        run1PaceSecPerKm = 0;
        latestDriftSecPerKm = 0;
        for (var k = 0; k < splits.size(); k++) {
            var sRec = splits[k];
            if (sRec.category == CAT_RUN) {
                if (run1PaceSecPerKm == 0) {
                    run1PaceSecPerKm = sRec.actualSec;
                } else {
                    latestDriftSecPerKm = sRec.actualSec - run1PaceSecPerKm;
                }
            }
        }
        var restoredMs = last.actualSec * 1000;
        totalBeforeStageMs -= restoredMs;
        if (totalBeforeStageMs < 0) { totalBeforeStageMs = 0; }
        pausedAccStageMs = restoredMs + getCurrentStageMs();
        resumeTickMs = System.getTimer();
        _roxAlertFired = false;
        _stageOverTargetAlertFired = false;
        _stageHalfAlertFired = false;
        _stageHrRedlineFired = false;
        coachBannerUntilMs = 0;
        isPaused = false;
        vibrateClick();
        WatchUi.requestUpdate();
    }

    public function finishAndSave() as Void {
        if (isRunning && splits.size() == currentStageIdx && currentStageIdx < stages.size()) {
            var cur = getCurrentStage();
            var remSec = getCurrentStageSeconds();
            if (remSec >= 2 || splits.size() == 0) {
                if (remSec < 1) { remSec = 1; }
                var avgHrCur = _stageHrCount > 0 ? (_stageHrSum / _stageHrCount) : liveHeartRate;
                splits.add(new SplitRecord(cur.code, cur.title, remSec, cur.targetSec, cur.category, avgHrCur));
                if (cur.category == CAT_ROXZONE) {
                    totalRoxzoneSeconds += remSec;
                }
            }
        }

        computeFinishSummary();
        isRunning = false;
        cleanupHardware();

        if (_fitRoxField != null) {
            (_fitRoxField as FitContributor.Field).setData(totalRoxzoneSeconds);
        }
        if (_fitDriftField != null) {
            (_fitDriftField as FitContributor.Field).setData(latestDriftSecPerKm);
        }
        if (_session != null) {
            (_session as ActivityRecording.Session).stop();
            (_session as ActivityRecording.Session).save();
            _session = null;
        }
        transmitSessionToPhone();
        vibrateForCategory(CAT_RUN);
        if (_pendingSyncedRaw != null) {
            var pending = _pendingSyncedRaw as Object;
            _pendingSyncedRaw = null;
            applySyncedPlan(pending);
        }
    }

    private function computeFinishSummary() as Void {
        var tot = 0;
        var tgtTot = 0;
        var runTot = 0;
        var stTot = 0;
        var roxTot = 0;
        var hrSum = 0;
        var hrCnt = 0;

        for (var i = 0; i < splits.size(); i++) {
            var sp = splits[i];
            tot += sp.actualSec;
            tgtTot += sp.targetSec;
            if (sp.category == CAT_RUN) {
                runTot += sp.actualSec;
            } else if (sp.category == CAT_ROXZONE) {
                roxTot += sp.actualSec;
            } else {
                stTot += sp.actualSec;
            }
            if (sp.avgHr > 0) {
                hrSum += sp.avgHr;
                hrCnt += 1;
            }
        }

        lastFinishTotalSec = tot;
        lastFinishDeltaSec = tot - tgtTot;
        lastFinishRunSec = runTot;
        lastFinishStationSec = stTot;
        lastFinishRoxSec = roxTot;
        lastFinishAvgHr = hrCnt > 0 ? (hrSum / hrCnt) : liveHeartRate;
        lastFinishDriftSec = latestDriftSecPerKm;
        lastFinishStageCount = splits.size();
    }

    public function discardRace() as Void {
        isRunning = false;
        cleanupHardware();
        if (_session != null) {
            (_session as ActivityRecording.Session).stop();
            (_session as ActivityRecording.Session).discard();
            _session = null;
        }
        if (_pendingSyncedRaw != null) {
            var pending = _pendingSyncedRaw as Object;
            _pendingSyncedRaw = null;
            applySyncedPlan(pending);
        }
    }

    private function transmitSessionToPhone() as Void {
        var wireSegs = [] as Array<Communications.TransmitType>;
        for (var i = 0; i < splits.size(); i++) {
            var sp = splits[i];
            wireSegs.add({
                "c" => sp.code,
                "a" => sp.actualSec,
                "hr" => sp.avgHr
            } as Dictionary<Communications.TransmitKeyType, Communications.TransmitType>);
        }
        var fmtWire = "fullRace";
        if (formatIndex == 1) { fmtWire = "halfSim"; }
        else if (formatIndex == 2) { fmtWire = "doubles"; }
        else if (formatIndex == 3) { fmtWire = "compromisedIntervals"; }
        var nowEpoch = Time.now().value();
        var payload = {
            "id" => "ciq-" + nowEpoch.toString(),
            "title" => "Garmin · " + getFormatLabel(),
            "div" => getDivisionLabel(),
            "fmt" => fmtWire,
            "src" => "garmin",
            "goal" => getEffectiveGoalSeconds(),
            "endedAtEpoch" => nowEpoch,
            "segs" => wireSegs
        } as Dictionary<Communications.TransmitKeyType, Communications.TransmitType>;
        if (syncedCategory.length() > 0) {
            payload["cat"] = syncedCategory;
        }
        Communications.transmit(payload, null, new SplitlineTransmitListener());
    }

    private function vibrateForCategory(cat as Number) as Void {
        if (!(Attention has :vibrate)) { return; }
        if (cat == CAT_ROXZONE) {
            Attention.vibrate([new Attention.VibeProfile(80, 140), new Attention.VibeProfile(0, 70), new Attention.VibeProfile(80, 140)]);
        } else if (cat == CAT_STATION) {
            Attention.vibrate([new Attention.VibeProfile(100, 220)]);
        } else {
            Attention.vibrate([new Attention.VibeProfile(70, 150)]);
        }
    }

    private function vibrateAlert() as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(100, 120), new Attention.VibeProfile(0, 60), new Attention.VibeProfile(100, 120)]);
        }
    }

    private function vibrateClick() as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(50, 70)]);
        }
    }
}

class SplitlineTransmitListener extends Communications.ConnectionListener {
    function initialize() {
        ConnectionListener.initialize();
    }

    function onComplete() as Void {}
    function onError() as Void {}
}
